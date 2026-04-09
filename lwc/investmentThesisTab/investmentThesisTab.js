import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getInvestmentThesis from '@salesforce/apex/InvestmentThesisController.getInvestmentThesis'
import { showToast, getRecordId, getCache, setCache, invalidateCache } from 'c/utility';

export default class InvestmentThesisTab extends LightningElement {

    @track thesis  = null;
    funds = []
    @track isThesisModalOpen = false;
    @track isFundModalOpen = false;
    @track selectedThesis = null;
    @track selectedThesisForFund = null;
    @track editingFund = null;
    isEdit = false;
    isLoading = false;
    initialLoading = true;
    recordId = '';
     // ── View All Fund state ─────────────────────────────────────────────────
    viewFund = null;
    showFundViewAll = false;
    _fundCache = new Map();

    _isSelf = false;
    _userEditAccess = false;

    @wire(CurrentPageReference)
    pageReference(currentPageReference) {
        if (currentPageReference) {
        this.recordId = getRecordId(currentPageReference);
        if (this.recordId.length > 0 && this.recordId != null) {
            this._fetchThesis();
        }
    }
    }

    async _fetchThesis() {
        if (!this.recordId) {
            this.isLoading = false;
              this.initialLoading = false; 
            return;
        }

        const cached = getCache(this.cacheKey);
        if (cached) {
            this.thesis = cached;
            this.isLoading = false;
            this.initialLoading = false;
            return;
        }

        this.isLoading = true;
        try {
            const data = await getInvestmentThesis({ userId: this.recordId });
            if (data.data != null && data.success) {
                this.thesis = data.data[0];
                setCache(this.cacheKey, this.thesis);
            } else if (!data.success) {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, {
                title: 'Error',
                message: error?.body?.message || 'Server error',
                variant: 'error'
            });
        } finally {
            this.isLoading = false;
             this.initialLoading = false; 
        }
    }

    get modalTitle() {
        return this.selectedThesis ? 'Edit Investment Thesis' : 'Create Investment Thesis';
    }

    get hasThesis() {
        //return this.theses.length > 0;
        return this.thesis != null
    }

    @api
    set isSelf(value) {
        return this._isSelf = value === true || value === 'true';
    }
    get isSelf() {
        return this._isSelf
    }
    @api
    set userEditAccess(value) {
        return this._userEditAccess = value === true || value === 'true';
    }
    get userEditAccess() {
        return this._userEditAccess
    }
    get cacheKey() {
    return `thesis:${this.recordId}`;
}

    // Thesis Handlers
    openAddThesisModal() {
        if (this.thesis != null) {
            showToast(this, { title: 'Info', message: 'Only one Investment Thesis is allowed per Investor.', variant: 'info' });
            return;
        }
        this.selectedThesis = null;
        this.isThesisModalOpen = true;
    }

    editThesis(event) {
        const id = event.target.dataset.id;
        this.selectedThesis = this.thesis
        this.isThesisModalOpen = true;
        this.isEdit = true;
    }

    async handleSaveThesis(event) {
        const savedThesis = event.detail.data;
        invalidateCache(this.cacheKey);      
        this.thesis = savedThesis;
        setCache(this.cacheKey, this.thesis);
        this.selectedThesis = null;
        this.isEdit = false;
        this.isThesisModalOpen = false;
    }

    closeThesisModal() {
        this.isThesisModalOpen = false;
        this.selectedThesis = null;
    }

    // Fund Handlers
    openAddFundModal(event) {
        const thesisId = event.currentTarget.dataset.id;
        this.selectedThesisForFund = this.thesis
        this.editingFund = null;
        this.isFundModalOpen = true;
        const dialog = this.template.querySelector('c-fund-modal');
        dialog.parentId = thesisId;
        dialog.handleOpen();
    }

    editFund(event) {
        const thesisId = event.currentTarget.dataset.thesisId;
        const fundId = event.currentTarget.dataset.fundId;
        this.selectedThesisForFund = this.thesis
        this.editingFund = this.selectedThesisForFund.funds.find(f => f.id === fundId);
        const dialog = this.template.querySelector('c-fund-modal');
        dialog.parentId = thesisId;
        dialog.handleOpen();
        this.isFundModalOpen = true;
    }

    async handleSaveFund(event) {
        const savedFund = event.detail.data;
        if (this.editingFund) {
            this.invalidateFundCacheEntry(savedFund.id);
 
            this.thesis = {
                ...this.thesis,
                funds: this.thesis.funds.map(fund =>
                    fund.id === savedFund.id ? savedFund : fund
                )
            };
        } else {
            this.thesis = { ...this.thesis, 
            funds: [...(this.thesis.funds || []), savedFund] };
        }
        setCache(this.cacheKey, this.thesis);
        this.isFundModalOpen = false;
        this.editingFund = null;
        this.selectedThesisForFund = null;
    }

    closeFundModal() {
        this.isFundModalOpen = false;
        this.editingFund = null;
        this.selectedThesisForFund = null;
    }


    // ── View All Fund ───────────────────────────────────────────────────────

    handleViewAllFund(event) {
        const fundId = event.currentTarget.dataset.id;

        if (this._fundCache.has(fundId)) {
            this.viewFund = this._fundCache.get(fundId);
        } else {
            const found = this.thesis.funds.find(f => f.id === fundId);
            if (found) {
                this._fundCache.set(fundId, found);
                this.viewFund = found;
            } else {
                return;
            }
        }
        this.showFundViewAll = true;
    }

    invalidateFundCacheEntry(fundId) {
        this._fundCache.delete(fundId);
    }

    handleCloseFundViewAll() {
        this.showFundViewAll = false;
        this.viewFund = null;
    }

    get canCreateThesis() {
        return this._userEditAccess && !this.thesis;
    }
}