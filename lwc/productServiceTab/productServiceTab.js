import { LightningElement, wire, api, track } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

import getProduct from '@salesforce/apex/ProductController.getProduct';
import getSingleProduct from '@salesforce/apex/ProductController.getSingleProduct';

import { showToast, getRecordId, getCache, setCache, invalidateCache } from 'c/utility';

export default class ProductServiceTab extends LightningElement {
    @track products = [];
    @track isModalOpen = false;
    userId = '';
    limitSize = 4;
    offsetSize = 0;
    hasMore = false;
    selectedProduct = null;
    totalServerCount = 0;
    localAddedCount = 0;
    buffer = [];
    viewProduct = null;
    showViewAll = false;
    isLoading = false;
    initialLoading = true;

    _isSelf = false;

    /* -------------------------------------------------- */
    /* GETTERS                                             */
    /* -------------------------------------------------- */

    // pageSize = max records visible at once (3)
    get pageSize() {
        return this.limitSize - 1;
    }

    get cacheKey() {
        return `products:${this.userId}`;
    }

    @api
    set isSelf(value) {
        this._isSelf = value === true || value === 'true';
    }
    get isSelf() {
        return this._isSelf;
    }

    get hasProducts() {
        return this.products.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.hasProducts;
    }

    // Wire only for recordId resolution — no product fetching via wire
    @wire(CurrentPageReference)
    pageReference(currentPageReference) {
        if (currentPageReference) {
            this.userId = getRecordId(currentPageReference);
            if (this.userId.length > 0 && this.userId != null) {
                this._fetchProducts();
            }
        }
    }

    /* -------------------------------------------------- */
    /* DATA FETCHING                                       */
    /* -------------------------------------------------- */

    async _fetchProducts() {
        if (!this.userId) {
            this.isLoading = false;
            return;
        }
        const cached = getCache(this.cacheKey);
        if (cached) {
            this.products = cached.products;
            this.totalServerCount = cached.pagination.totalServerCount;
            this.localAddedCount = cached.pagination.localAddedCount;
            this.hasMore = cached.pagination.hasMore;
            this.offsetSize = cached.pagination.offsetSize;
            this.buffer = cached.pagination.buffer || [];
            this.isLoading = false;
            return;
        }

        this.products = [];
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
            const data = await getProduct({
                userId: this.userId,
                limitSize: this.limitSize,
                offsetSize: this.offsetSize
            });
            this._handleProductData(data, null);
        } catch (error) {
            this._handleProductData(null, error);
        } finally {
            this.isLoading = false;
        }
    }

    _handleProductData(data, error) {
        this.initialLoading = false;
        if (data != null && data) {
            if (data.success && data.data != null) {
                const batch = data.data || [];
                const serverHasMore = batch.length === this.limitSize;
                const toShow = serverHasMore ? batch.slice(0, this.pageSize) : batch;

                this.products = [...this.products, ...toShow];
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
        // Server still has records we haven't fetched yet
        const serverStillHasMore = this.totalServerCount > this.offsetSize;
        // Buffer holds records we've already fetched but are keeping hidden
        const bufferHasRecords = this.buffer.length > 0;
        return serverStillHasMore || bufferHasRecords;
    }

    _updateCache() {
        setCache(this.cacheKey, {
            products: this.products,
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
            // Pull up to pageSize (3) records from buffer into view
            const next = this.buffer.splice(0, this.pageSize);
            this.products = [...this.products, ...next];
            this.hasMore = this._computeHasMore();
            this._updateCache();
        } else {
            // Buffer is empty — offsetSize already tracks how many server records
            // have been fetched, so pass it directly to the Apex call
            this._fetchPage();
        }
    }

    /* -------------------------------------------------- */
    /* VIEW ALL                                            */
    /* -------------------------------------------------- */

    async handleViewAll(event) {
        const recordId = event.currentTarget.dataset.id;
        try {
            const cacheKey = `product-${recordId}`;
            const cached = getCache(cacheKey);
            if (cached) {
                this.viewProduct = cached;
                this.showViewAll = true;
                return;
            }

            const data = await getSingleProduct({ productId: recordId });
            if (data.success && data.data != null) {
                this.viewProduct = data.data;
                this.showViewAll = true;
                setCache(cacheKey, data.data);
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
        this.viewProduct = null;
    }

    openCreateModal() {
        this.selectedProduct = null;
        this.isModalOpen = true;
    }

    handleEdit(event) {
        const id = event.currentTarget.dataset.id;
        this.selectedProduct = this.products.find(p => p.id === id);
        this.isModalOpen = true;
    }

    handleSave(event) {
        const savedRecord = event.detail.data;
        const recordId = savedRecord.id;

        if (this.selectedProduct) {
            // EDIT: patch in place, invalidate single-record cache
            invalidateCache(`product-${recordId}`);
            this.products = this.products.map(p =>
                p.id === recordId ? { ...p, ...savedRecord } : p
            );
        } else {
            this.localAddedCount += 1;
 
            const visibleCap = Math.max(this.pageSize, this.products.length);
            const combined = [savedRecord, ...this.products];
 
            if (combined.length > visibleCap) {
                // Only the single record that no longer fits gets buffered
                const overflow = combined.splice(visibleCap);
                this.buffer = [...overflow, ...this.buffer];
            }

            this.products = combined;
            this.hasMore = this._computeHasMore();
        }

        this._updateCache();
        this.handleCloseModal();
    }

    handleCloseModal() {
        this.isModalOpen = false;
        this.selectedProduct = null;
    }
}