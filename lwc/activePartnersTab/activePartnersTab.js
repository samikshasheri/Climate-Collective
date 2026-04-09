import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

import getActivePartners from '@salesforce/apex/ActivePartnersController.getActivePartners';

import { showToast, getRecordId, getCache, setCache, invalidateCache } from 'c/utility';

export default class ActivePartnersTab extends LightningElement {

    @track partners = [];
    @track isModalOpen = false;

    userId = '';
    limitSize = 7;
    offsetSize = 0;
    hasMore = false;
    selectedPartner = null;
    totalServerCount = 0;
    localAddedCount = 0;
    buffer = [];
    isLoading = false;

    _isSelf = false;

    /* -------------------------------------------------- */
    /* GETTERS                                             */
    /* -------------------------------------------------- */

    get pageSize() {
        return this.limitSize - 1;
    }

    get cacheKey() {
        return `partners:${this.userId}`;
    }

    @api
    set isSelf(value) {
        this._isSelf = value === true || value === 'true';
    }
    get isSelf() {
        return this._isSelf;
    }

    get hasPartners() {
        return this.partners.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.hasPartners;
    }

    @wire(CurrentPageReference)
    pageReference(currentPageReference) {
        if (currentPageReference) {
            this.userId = getRecordId(currentPageReference);
            if (this.userId.length > 0 && this.userId != null) {
                this._fetchPartners();
            }
        }
    }

    /* -------------------------------------------------- */
    /* DATA FETCHING                                       */
    /* -------------------------------------------------- */

    async _fetchPartners() {
        if (!this.userId) {
            this.isLoading = false;
            return;
        }

        const cached = getCache(this.cacheKey);
        if (cached) {
            this.partners = cached.partners;
            this.totalServerCount = cached.pagination.totalServerCount;
            this.localAddedCount = cached.pagination.localAddedCount;
            this.hasMore = cached.pagination.hasMore;
            this.offsetSize = cached.pagination.offsetSize;
            this.buffer = cached.pagination.buffer || [];
            this.isLoading = false;
            return;
        }

        this.partners = [];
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
            const data = await getActivePartners({
                userId: this.userId,
                limitSize: this.limitSize,
                offsetSize: this.offsetSize
            });
            this._handlePartnerData(data, null);
        } catch (error) {
            this._handlePartnerData(null, error);
        } finally {
            this.isLoading = false;
        }
    }

    _handlePartnerData(data, error) {
        if (data != null && data) {
            if (data.success && data.data != null) {
                const batch = data.data || [];
                const serverHasMore = batch.length === this.limitSize;
                const toShow = serverHasMore ? batch.slice(0, this.pageSize) : batch;
                this.partners = [...this.partners, ...toShow];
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
            partners: this.partners,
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
            this.partners = [...this.partners, ...next];
            this.hasMore = this._computeHasMore();
            this._updateCache();
        } else {
            this._fetchPage();
        }
    }

    /* -------------------------------------------------- */
    /* MODAL                                               */
    /* -------------------------------------------------- */

    openCreateModal() {
        this.selectedPartner = null;
        this.isModalOpen = true;
    }

    handleEdit(event) {
        const id = event.currentTarget.dataset.id;
        this.selectedPartner = this.partners.find(p => p.id === id);
        this.isModalOpen = true;
    }

    handleSave(event) {
        const savedRecord = event.detail.data;
        const recordId = savedRecord.id;

        if (this.selectedPartner) {
            invalidateCache(`partner-${recordId}`);
            this.partners = this.partners.map(p =>
                p.id === recordId ? { ...p, ...savedRecord } : p
            );
        } else {
            this.localAddedCount += 1;
            const visibleCap = Math.max(this.pageSize, this.partners.length);
            const combined = [savedRecord, ...this.partners];
 
            if (combined.length > visibleCap) {
                // Only the single record that no longer fits gets buffered
                const overflow = combined.splice(visibleCap);
                this.buffer = [...overflow, ...this.buffer];
            }

            this.partners = combined;
            this.hasMore = this._computeHasMore();
        }

        this._updateCache();
        this.handleCloseModal();
    }

    handleCloseModal() {
        this.isModalOpen = false;
        this.selectedPartner = null;
    }
}