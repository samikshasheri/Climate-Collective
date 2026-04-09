import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

import getFundraisingData from '@salesforce/apex/FundraisingController.getFundraisingData';
import getSingleFundraising from '@salesforce/apex/FundraisingController.getSingleFundraising';
import syncFundraisingStatus from '@salesforce/apex/FundraisingController.syncFundraisingStatus';

import { showToast, getRecordId, getCache, setCache, invalidateCache, invalidateAllByPrefix } from 'c/utility';

// ---------------------------------------------------------------------------
// File-related fields (URL + display-name pairs).
// ---------------------------------------------------------------------------
const FILE_FIELD_PAIRS = [
    ['fundraisingDeck', 'fundraisingDeckName'],
    ['debtTable', 'debtTableName'],
    ['capTable', 'capTableName'],
    ['dueDiligenceDocs', 'dueDiligenceDocsName'],
    ['founders', 'foundersName'],
    ['company', 'companyName'],
    ['financials', 'financialsName'],
    ['financialProjections', 'financialProjectionsName'],
];
const FILE_FIELDS = FILE_FIELD_PAIRS.flat();

// ---------------------------------------------------------------------------
// Date helpers
// ---------------------------------------------------------------------------

/** 'yyyy-mm-dd'  →  'mm/dd/yyyy'  (avoids timezone shift) */
function formatDate(dateValue) {
    if (!dateValue) return '—';
    const parts = String(dateValue).split('-');
    if (parts.length === 3) return `${parts[1]}/${parts[2]}/${parts[0]}`;
    return dateValue;
}

/** 'mm/dd/yyyy'  →  'yyyy-mm-dd' */
function parseDisplayDate(dateStr) {
    if (!dateStr) return null;
    if (/^\d{4}-\d{2}-\d{2}$/.test(dateStr)) return dateStr;
    const [month, day, year] = dateStr.split('/');
    if (month && day && year) return `${year}-${month}-${day}`;
    return dateStr;
}

// ---------------------------------------------------------------------------
// Record-shape helper
//
// KEY FIX: isPreviousFunding is now a TRUE fallback — if a record is not
// explicitly Current_Funding_RT it is treated as Previous Funding.
// This means a null / missing / unexpected recordTypeDeveloperName will always
// fall into the Previous Funding branch and the card body will always render.
// ---------------------------------------------------------------------------
function applyRecordShape(rec) {
    const isCurrentFunding = rec.recordTypeDeveloperName === 'Current_Funding_RT';
    const isPreviousFunding = !isCurrentFunding; // fallback: everything else is Previous

    return {
        ...rec,
        recordTypeLabel: isCurrentFunding ? 'Current Funding' : 'Previous Funding',
        isCurrentFunding,
        isPreviousFunding,
        typeOfFundLabel: Array.isArray(rec.typeOfFund) ? rec.typeOfFund.join(', ') : (rec.typeOfFund || '—'),
        dataAsOnFormatted: formatDate(rec.dataAsOn),
        // Keep raw ISO date for the edit-modal date-picker
        dateAsRaw: rec.dataAsOn ?? rec.dateAsRaw ?? null,
    };
}

// ---------------------------------------------------------------------------

export default class FundraisingTab extends LightningElement {

    @track fundraising = [];
    @track isModalOpen = false;
    @track isChecked = false;
    @track isLoading = false;   // @track so spinner reacts
    @track hasMore = false;   // @track so "View More" btn reacts
    @track showViewAll = false;   // @track so dialog reacts
    @track viewFundraising = null;    // @track so dialog content reacts

    recordId = null;
    limitSize = 4;
    offsetSize = 0;
    selectedFundraising = null;
    isEdit = false;
    totalServerCount = 0;
    localAddedCount = 0;
    buffer = [];

    _isSelf = false;

    /* ------------------------------------------------------------------ */
    /* GETTERS                                                              */
    /* ------------------------------------------------------------------ */

    get pageSize() {
        return this.limitSize - 1;
    }

    get cacheKey() {
        return `fundraising:${this.recordId}`;
    }

    get hasFundraising() {
        return Array.isArray(this.fundraising) && this.fundraising.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.hasFundraising;
    }

    /** Existing dataAsOn dates for unique-per-user validation in modal. */
    get existingFundraisingDates() {
        return this.fundraising
            .filter(f => f.dataAsOn)
            .map(f => ({ id: f.id, dataAsOn: f.dataAsOn }));
    }

    @api
    set isSelf(value) {
        this._isSelf = value === true || value === 'true';
    }
    get isSelf() {
        return this._isSelf;
    }

    /* ------------------------------------------------------------------ */
    /* NAVIGATION                                                           */
    /* ------------------------------------------------------------------ */

    @wire(CurrentPageReference)
    pageReference(currentPageReference) {
        if (currentPageReference) {
            const newId = getRecordId(currentPageReference);
            if (newId && newId !== this.recordId) {
                this.recordId = newId;
                this._fetchFundraising();
            }
        }
    }

    /* ------------------------------------------------------------------ */
    /* DATA FETCHING                                                        */
    /* ------------------------------------------------------------------ */

    async _fetchFundraising() {
        if (!this.recordId) {
            this.isLoading = false;
            return;
        }

        // Try shared cache first
        const cached = getCache(this.cacheKey);
        if (cached) {
            this.fundraising = cached.fundraising;
            this.isChecked = cached.isChecked;
            this.totalServerCount = cached.pagination.totalServerCount;
            this.localAddedCount = cached.pagination.localAddedCount;
            this.hasMore = cached.pagination.hasMore;
            this.offsetSize = cached.pagination.offsetSize;
            this.buffer = cached.pagination.buffer || [];
            this.isLoading = false;
            return;
        }

        // Fresh load — reset all state
        this.fundraising = [];
        this.offsetSize = 0;
        this.localAddedCount = 0;
        this.buffer = [];
        this.hasMore = false;
        this.totalServerCount = 0;
        await this._fetchPage();
    }

    async _fetchPage() {
        this.isLoading = true;
        try {
            const data = await getFundraisingData({
                userId: this.recordId,
                limitSize: this.limitSize,
                offsetSize: this.offsetSize,
            });
            this._handleFundraisingData(data, null);
        } catch (error) {
            this._handleFundraisingData(null, error);
        } finally {
            this.isLoading = false;
        }
    }

    _handleFundraisingData(data, error) {
        if (data != null) {
            if (data.success && data.data != null) {
                const batch = data.data || [];
                const serverHasMore = batch.length === this.limitSize;
                const toShow = serverHasMore ? batch.slice(0, this.pageSize) : batch;

                const formatted = toShow.map(applyRecordShape);

                this.fundraising = [...this.fundraising, ...formatted];
                this.isChecked = data.lookingForInvestment;
                this.offsetSize += toShow.length;
                const serverFetchedSoFar = this.offsetSize;
                this.totalServerCount = serverHasMore
                    ? serverFetchedSoFar + 1   // at minimum 1 more exists
                    : serverFetchedSoFar;
                this.hasMore = this._computeHasMore();

                this._updateCache();
            } else if (!data.success) {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } else if (error != null) {
            showToast(this, {
                title: 'Error',
                message: error?.body?.message || 'Server error',
                variant: 'error',
            });
        }
    }

    _computeHasMore() {
        const serverStillHasMore = this.totalServerCount > this.offsetSize;
        return serverStillHasMore || this.buffer.length > 0;
    }

    _updateCache() {
        setCache(this.cacheKey, {
            fundraising: this.fundraising,
            isChecked: this.isChecked,
            pagination: {
                totalServerCount: this.totalServerCount,
                localAddedCount: this.localAddedCount,
                hasMore: this.hasMore,
                offsetSize: this.offsetSize,
                buffer: this.buffer
            },
        });
    }

    /* ------------------------------------------------------------------ */
    /* PAGINATION                                                           */
    /* ------------------------------------------------------------------ */

    loadMore() {
        if (this.buffer.length > 0) {
            const next = this.buffer.splice(0, this.pageSize);
            this.fundraising = [...this.fundraising, ...next];
            this.hasMore = this._computeHasMore();
            this._updateCache();
        } else {
            this._fetchPage();
        }
    }

    /* ------------------------------------------------------------------ */
    /* TOGGLE                                                               */
    /* ------------------------------------------------------------------ */

    async handleToggle() {
        const newValue = !this.isChecked;
        this.isChecked = newValue;

        // Optimistically re-tag Current → Previous when toggling OFF
        if (!newValue) {
            this.fundraising = this.fundraising.map(f =>
                f.isCurrentFunding
                    ? applyRecordShape({ ...f, recordTypeDeveloperName: 'Previous_Funding_RT' })
                    : f
            );
        }

        try {
            this.isLoading = true;
            const response = await syncFundraisingStatus({
                userId: this.recordId,
                lookingForInvestment: newValue,
            });

            if (response.success) {
                this._updateCache();
                invalidateAllByPrefix('fundraising-');
                showToast(this, {
                    title: newValue ? 'Fundraising Active' : 'Fundraising Inactive',
                    message: newValue
                        ? 'ON indicates that new fundraising entries are active funds being raised.'
                        : 'Fundraising entries have been deactivated.',
                    variant: newValue ? 'success' : 'warning',
                });
                // Refresh from server so record-type changes are accurate
                invalidateCache(this.cacheKey);
                await this._fetchFundraising();
            } else {
                this.isChecked = !newValue;
                invalidateCache(this.cacheKey);
                await this._fetchFundraising();
                showToast(this, { title: 'Error', message: response.message, variant: 'error' });
            }
        } catch (error) {
            this.isChecked = !newValue;
            invalidateCache(this.cacheKey);
            await this._fetchFundraising();
            showToast(this, {
                title: 'Error',
                message: error?.body?.message || 'Server error',
                variant: 'error',
            });
        } finally {
            this.isLoading = false;
        }
    }

    /* ------------------------------------------------------------------ */
    /* VIEW ALL                                                             */
    /* ------------------------------------------------------------------ */

    async handleViewAll(event) {
        const recordId = event.currentTarget.dataset.id;
        try {
            const cacheKey = `fundraising-${recordId}`;
            const cached = getCache(cacheKey);
            if (cached) {
                this.viewFundraising = cached;
                this.showViewAll = true;
                return;
            }

            const data = await getSingleFundraising({ fundraisingId: recordId });
            if (data.success && data.data != null) {
                this.viewFundraising = applyRecordShape(data.data);
                this.showViewAll = true;
                setCache(cacheKey, this.viewFundraising);
            } else {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, {
                title: 'Error',
                message: error?.body?.message || 'Server error',
                variant: 'error',
            });
        }
    }

    handleCloseViewAll() {
        this.showViewAll = false;
        this.viewFundraising = null;
    }

    /* ------------------------------------------------------------------ */
    /* MODAL                                                               */
    /* ------------------------------------------------------------------ */

    openModal() {
        this.selectedFundraising = null;
        this.isEdit = false;
        this.isModalOpen = true;
    }

    openEditModal(event) {
        const recordId = event.currentTarget.dataset.id;
        const found = this.fundraising.find(f => f.id === recordId) || null;
        if (found) {
            this.selectedFundraising = {
                ...found,
                // Restore raw ISO date for the date-picker
                dataAsOn: found.dateAsRaw || parseDisplayDate(found.dataAsOnFormatted),
                nameOfInvestorOrg: found.nameOfInvestorOrg ?? '',
                valuation: found.valuation ?? '',
                recordTypeDeveloperName: found.isCurrentFunding
                    ? 'Current_Funding_RT'
                    : 'Previous_Funding_RT',
            };
        } else {
            this.selectedFundraising = null;
        }
        this.isEdit = true;
        this.isModalOpen = true;
    }

    /* ------------------------------------------------------------------ */
    /* SAVE                                                                 */
    /* ------------------------------------------------------------------ */

    handleSave(event) {
        const incoming = event.detail.data;

        if (this.isEdit) {
            const existing = this.fundraising.find(f => f.id === incoming.id);

            // Preserve file fields the modal didn't re-upload
            const merged = {
                ...incoming,
                recordTypeDeveloperName: incoming.recordTypeDeveloperName
                    || (existing ? existing.recordTypeDeveloperName : ''),
            };
            if (existing) {
                FILE_FIELDS.forEach(field => {
                    if (merged[field] == null || merged[field] === '') {
                        merged[field] = existing[field] ?? null;
                    }
                });
            }

            const shaped = applyRecordShape(merged);

            invalidateCache(`fundraising-${shaped.id}`);
            this.fundraising = this.fundraising.map(f => f.id === shaped.id ? shaped : f);

            const editLabel = shaped.recordTypeLabel || 'Fundraising';
            showToast(this, { title: 'Success', message: `${editLabel} updated successfully!`, variant: 'success' });

        } else {
            const shaped = applyRecordShape(incoming);

            this.localAddedCount += 1;
            const visibleCap = Math.max(this.pageSize, this.fundraising.length);
            const combined = [shaped, ...this.fundraising];

            if (combined.length > visibleCap) {
                // Only the single record that no longer fits gets buffered
                const overflow = combined.splice(visibleCap);
                this.buffer = [...overflow, ...this.buffer];
            }

            this.fundraising = combined;
            this.hasMore = this._computeHasMore();

            const label = shaped.recordTypeLabel || 'Fundraising';
            showToast(this, { title: 'Success', message: `${label} added successfully!`, variant: 'success' });
        }

        this._updateCache();
        this.closeModal();
    }

    closeModal() {
        this.isModalOpen = false;
        this.isEdit = false;
        this.selectedFundraising = null;
    }
}