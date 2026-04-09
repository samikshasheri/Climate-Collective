import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

import getFinancialsForStartup from '@salesforce/apex/FinancialsController.getFinancialsForStartup';
import getSingleFinancial from '@salesforce/apex/FinancialsController.getSingleFinancial';

import { showToast, getRecordId, getCache, setCache, invalidateCache } from 'c/utility';

export default class FinancialsTab extends LightningElement {

    @track financials = [];
    @track isModalOpen = false;

    userId = '';
    limitSize = 4;
    offsetSize = 0;
    hasMore = false;
    selectedFinancial = null;
    totalServerCount = 0;
    localAddedCount = 0;
    buffer = [];
    viewFinancial = null;
    showViewAll = false;
    isLoading = false;
    initialLoading = true;

    _isSelf = false;

    /* -------------------------------------------------- */
    /* GETTERS                                             */
    /* -------------------------------------------------- */

    get pageSize() {
        return this.limitSize - 1;
    }

    get cacheKey() {
        return `financials:${this.userId}`;
    }

    get isEdit() {
        return this.selectedFinancial !== null;
    }

    @api
    set isSelf(value) {
        this._isSelf = value === true || value === 'true';
    }
    get isSelf() {
        return this._isSelf;
    }

    get hasFinancials() {
        return this.financials.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.hasFinancials;
    }

    // Wire only for recordId resolution — no financials fetching via wire
    @wire(CurrentPageReference)
    pageReference(currentPageReference) {
        if (currentPageReference) {
            this.userId = getRecordId(currentPageReference);
            if (this.userId.length > 0 && this.userId != null) {
                this._fetchFinancials();
            }
        }
    }

    /* -------------------------------------------------- */
    /* DATE HELPERS                                        */
    /* -------------------------------------------------- */

    // Convert YYYY-MM-DD to MM/DD/YYYY for display
    formatDate(dateStr) {
        if (!dateStr) return null;
        if (/^\d{2}\/\d{2}\/\d{4}$/.test(dateStr)) return dateStr;
        const [year, month, day] = dateStr.split('-');
        if (year && month && day) return `${month}/${day}/${year}`;
        return dateStr;
    }

    // Convert MM/DD/YYYY to YYYY-MM-DD for date input
    parseDisplayDate(dateStr) {
        if (!dateStr) return null;
        if (/^\d{4}-\d{2}-\d{2}$/.test(dateStr)) return dateStr;
        const [month, day, year] = dateStr.split('/');
        if (month && day && year) return `${year}-${month}-${day}`;
        return dateStr;
    }

    /* -------------------------------------------------- */
    /* DATA FETCHING                                       */
    /* -------------------------------------------------- */

    async _fetchFinancials() {
        if (!this.userId) {
            this.isLoading = false;
            return;
        }
        // Serve from cache if available — no network call
        const cached = getCache(this.cacheKey);
        if (cached) {
            this.financials = cached.financials;
            this.totalServerCount = cached.pagination.totalServerCount;
            this.localAddedCount = cached.pagination.localAddedCount;
            this.hasMore = cached.pagination.hasMore;
            this.offsetSize = cached.pagination.offsetSize;
            this.buffer = cached.pagination.buffer || [];
            this.isLoading = false;
            return;
        }

        this.financials = [];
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
            const data = await getFinancialsForStartup({
                userId: this.userId,
                limitSize: this.limitSize,
                offsetSize: this.offsetSize
            });
            this._handleFinancialsData(data, null);
        } catch (error) {
            this._handleFinancialsData(null, error);
        } finally {
            this.isLoading = false;
        }
    }

    _handleFinancialsData(data, error) {
        this.initialLoading = false;
        if (data != null && data) {
            if (data.success && data.data != null) {
                const batch = data.data || [];
                const serverHasMore = batch.length === this.limitSize;
                const toShow = serverHasMore ? batch.slice(0, this.pageSize) : batch;

                // Store raw date for edit form, format for display
                const formatted = toShow.map(f => ({
                    ...f,
                    dateAsRaw: f.dateAs,
                    dateAs: this.formatDate(f.dateAs)
                }));

                this.financials = [...this.financials, ...formatted];
                this.offsetSize += toShow.length;
                const serverFetchedSoFar = this.offsetSize;
                this.totalServerCount = serverHasMore
                    ? serverFetchedSoFar + 1   // at minimum 1 more exists
                    : serverFetchedSoFar;       // we got everything
                this.hasMore = this._computeHasMore();

                // Update cache with latest state
                this._updateCache();
            } else if (!data.success) {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } else if (error != null) {
            showToast(this, {
                title: 'Error',
                message: error.body.message || 'Server error',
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
            financials: this.financials,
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
    /* PAGINATION                                          */
    /* -------------------------------------------------- */

    loadMore() {
        if (this.buffer.length > 0) {
            const next = this.buffer.splice(0, this.pageSize);
            this.financials = [...this.financials, ...next];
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
            const cacheKey = `financial-${recordId}`;
            const cached = getCache(cacheKey);
            if (cached) {
                this.viewFinancial = cached;
                this.showViewAll = true;
                return;
            }

            const data = await getSingleFinancial({ financialId: recordId });
            if (data.success && data.data != null) {
                // Format dateAs to MM/DD/YYYY for display
                this.viewFinancial = {
                    ...data.data,
                    dateAs: this.formatDate(data.data.dateAs)
                };
                this.showViewAll = true;
                setCache(cacheKey, this.viewFinancial);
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
        this.viewFinancial = null;
    }

    /* -------------------------------------------------- */
    /* MODAL                                               */
    /* -------------------------------------------------- */

    openCreateModal() {
        this.selectedFinancial = null;
        this.isModalOpen = true;
    }

    handleEdit(event) {
        const id = event.currentTarget.dataset.id;
        const found = this.financials.find(f => f.id === id);
        if (found) {
            // Pass raw YYYY-MM-DD date back so the modal date input works correctly
            this.selectedFinancial = {
                ...found,
                dateAs: found.dateAsRaw || this.parseDisplayDate(found.dateAs)
            };
        } else {
            this.selectedFinancial = null;
        }
        this.isModalOpen = true;
    }

    handleSave(event) {
        const savedRecord = event.detail.data;
        const recordId = savedRecord.id;

        // Format dateAs for display, preserve raw for future edits
        const formattedRecord = {
            ...savedRecord,
            dateAsRaw: savedRecord.dateAs,
            dateAs: this.formatDate(savedRecord.dateAs)
        };

        if (this.selectedFinancial) {
            // Edit — invalidate single financial cache and patch in place
            invalidateCache(`financial-${recordId}`);
            this.financials = this.financials.map(f =>
                f.id === recordId ? { ...f, ...formattedRecord } : f
            );
        } else {
            // Create — prepend to list
            this.localAddedCount += 1;
             const visibleCap = Math.max(this.pageSize, this.financials.length);
            const combined = [savedRecord, ...this.financials];

            if (combined.length > visibleCap) {
                // Only the single record that no longer fits gets buffered
                const overflow = combined.splice(visibleCap);
                this.buffer = [...overflow, ...this.buffer];
            }

            this.financials = combined;
            this.hasMore = this._computeHasMore();
        }

        // Update shared cache with latest state
        this._updateCache();
        this.handleCloseModal();
    }

    handleCloseModal() {
        this.isModalOpen = false;
        this.selectedFinancial = null;
    }
}