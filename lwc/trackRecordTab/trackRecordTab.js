import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

import getTrackRecords from '@salesforce/apex/TrackRecordController.getTrackRecords';
import getSingleTrackRecord from '@salesforce/apex/TrackRecordController.getSingleTrackRecord';

import { showToast, getRecordId, getCache, setCache, invalidateCache } from 'c/utility';

export default class TrackRecordTab extends LightningElement {
    @track trackRecords = [];
    @track isModalOpen = false;
    @track selectedTrackRecord = null;

    recordId = '';
    limitSize = 4;
    offsetSize = 0;
    hasMore = false;
    totalServerCount = 0;
    localAddedCount = 0;
    buffer = [];
    isLoading = false;
    initialLoading = true;

    // View All state
    viewTrackRecord = null;
    showViewAll = false;

    _isSelf = false;
    _userEditAccess = false;

    /* -------------------------------------------------- */
    /* GETTERS                                             */
    /* -------------------------------------------------- */

    get pageSize() {
        return this.limitSize - 1;
    }

    get cacheKey() {
        return `trackRecords:${this.recordId}`;
    }

    get hasRecords() {
        return this.trackRecords.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.hasRecords;
    }

    @api
    set isSelf(value) {
        this._isSelf = value === true || value === 'true';
    }
    get isSelf() {
        return this._isSelf;
    }

    @api
    set userEditAccess(value) {
        this._userEditAccess = value === true || value === 'true';
    }
    get userEditAccess() {
        return this._userEditAccess;
    }

    // Wire only for recordId resolution — no data fetching via wire
    @wire(CurrentPageReference)
    pageReference(currentPageReference) {
        if (currentPageReference) {
            this.recordId = getRecordId(currentPageReference);
            if (this.recordId.length > 0 && this.recordId != null) {
                this._fetchTrackRecords();
            }
        }
    }

    /* -------------------------------------------------- */
    /* DATA FETCHING                                       */
    /* -------------------------------------------------- */

    async _fetchTrackRecords() {
        if (!this.recordId) {
            this.isLoading = false;
            return;
        }
        const cached = getCache(this.cacheKey);
        if (cached) {
            this.trackRecords = cached.trackRecords;
            this.totalServerCount = cached.pagination.totalServerCount;
            this.localAddedCount = cached.pagination.localAddedCount;
            this.hasMore = cached.pagination.hasMore;
            this.offsetSize = cached.pagination.offsetSize;
            this.buffer = cached.pagination.buffer || [];
            this.isLoading = false;
            return;
        }

        this.trackRecords = [];
        this.offsetSize = 0;
        this.localAddedCount = 0;
        this.buffer = [];
        this.hasMore = false;
        this.totalServerCount = 0;
        this._fetchPage();
    }

    async _fetchPage() {
        this.isLoading = true;
        try {
            const data = await getTrackRecords({
                userId: this.recordId,
                limitSize: this.limitSize,
                offsetSize: this.offsetSize
            });
            this._handleTrackRecordData(data, null);
        } catch (error) {
            this._handleTrackRecordData(null, error);
        } finally {
            this.isLoading = false;
        }
    }

    _handleTrackRecordData(data, error) {
        this.initialLoading = false;
        if (data != null && data) {
            if (data.success && data.data != null) {
                const batch = data.data;
                const serverHasMore = batch.length === this.limitSize;
                const formatted = batch.map(record => ({
                    ...record,
                    investmentYearDisplay: this.formatInvestmentYear(record.investmentYear)
                }));
                const toShow = serverHasMore ? formatted.slice(0, this.pageSize) : formatted;
                this.trackRecords = [...this.trackRecords, ...toShow];
                this.offsetSize += toShow.length;
                const serverFetchedSoFar = this.offsetSize;
                this.totalServerCount = serverHasMore
                    ? serverFetchedSoFar + 1   // at minimum 1 more exists
                    : serverFetchedSoFar;       // we got everything
                this.hasMore = this._computeHasMore();
                this._updateCache();
            } else if (!data.success) {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } else if (error != null) {
            showToast(this, {
                title: 'Error',
                message: error?.body?.message || 'Server error',
                variant: 'error'
            });
        }
    }

    _computeHasMore() {
        const serverStillHasMore = this.totalServerCount > this.offsetSize;
        const bufferHasRecords = this.buffer.length > 0;
        return serverStillHasMore || bufferHasRecords;
    }

    _updateCache() {
        setCache(this.cacheKey, {
            trackRecords: this.trackRecords,
            pagination: {
                totalServerCount: this.totalServerCount,
                localAddedCount: this.localAddedCount,
                hasMore: this.hasMore,
                offsetSize: this.offsetSize,
                buffer: this.buffer
            }
        });
    }

    /* -------------------------------------------------- */
    /* HELPERS                                             */
    /* -------------------------------------------------- */

    formatInvestmentYear(value) {
        if (!value) return '—';
        const parts = value.split('-');
        if (parts.length === 2) {
            return parts[1] + '-' + parts[0];
        }
        return value;
    }

    /* -------------------------------------------------- */
    /* PAGINATION                                          */
    /* -------------------------------------------------- */

    loadMore() {
        if (this.buffer.length > 0) {
            const next = this.buffer.splice(0, this.pageSize);
            this.trackRecords = [...this.trackRecords, ...next];
            this.hasMore = this._computeHasMore();
            this._updateCache();
        } else {
            this._fetchPage();
        }
    }

    /* -------------------------------------------------- */
    /* VIEW ALL                                            */
    /* -------------------------------------------------- */

    async handleViewAll(event) {
        const recordId = event.currentTarget.dataset.id;
        try {
            const cacheKey = `trackRecord-${recordId}`;
            const cached = getCache(cacheKey);
            if (cached) {
                this.viewTrackRecord = cached;
                this.showViewAll = true;
                return;
            }

            const data = await getSingleTrackRecord({ trackRecordId: recordId });
            if (data.success && data.data != null) {
                this.viewTrackRecord = {
                    ...data.data,
                    investmentYearDisplay: this.formatInvestmentYear(data.data.investmentYear)
                };
                this.showViewAll = true;
                setCache(cacheKey, this.viewTrackRecord);
            } else {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, {
                title: 'Error',
                message: error?.body?.message || 'Server error',
                variant: 'error'
            });
        }
    }

    handleCloseViewAll() {
        this.showViewAll = false;
        this.viewTrackRecord = null;
    }

    /* -------------------------------------------------- */
    /* MODAL                                               */
    /* -------------------------------------------------- */

    openCreateModal() {
        this.selectedTrackRecord = null;
        this.isModalOpen = true;
    }

    handleEdit(event) {
        const id = event.currentTarget.dataset.id;
        this.selectedTrackRecord = this.trackRecords.find(r => r.id === id);
        this.isModalOpen = true;
    }

    handleDelete(event) {
        const id = event.currentTarget.dataset.id;
        this.trackRecords = this.trackRecords.filter(r => r.id !== id);
        this._updateCache();
    }

    handleSave(event) {
        const savedRecord = event.detail.data;
        const recordId = savedRecord.id;
        const formatted = {
            ...savedRecord,
            investmentYearDisplay: this.formatInvestmentYear(savedRecord.investmentYear)
        };

        if (this.selectedTrackRecord) {
            invalidateCache(`trackRecord-${recordId}`);
            this.trackRecords = this.trackRecords.map(r =>
                r.id === recordId ? { ...r, ...formatted } : r
            );
        } else {
            this.localAddedCount += 1;
            const visibleCap = Math.max(this.pageSize, this.trackRecords.length);
            const combined = [savedRecord, ...this.trackRecords];

            if (combined.length > visibleCap) {
                // Only the single record that no longer fits gets buffered
                const overflow = combined.splice(visibleCap);
                this.buffer = [...overflow, ...this.buffer];
            }

            this.trackRecords = combined;
            this.hasMore = this._computeHasMore();
        }
        this._updateCache();
        this.handleCloseModal();
    }

    handleCloseModal() {
        this.isModalOpen = false;
        this.selectedTrackRecord = null;
    }
}