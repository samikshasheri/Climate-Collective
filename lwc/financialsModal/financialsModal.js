import { LightningElement, api, track } from 'lwc';

import createFinancials from '@salesforce/apex/FinancialsController.createFinancials'
import updateFinancials from '@salesforce/apex/FinancialsController.updateFinancials'

import { showToast, validateForm, validateInput } from 'c/utility';

export default class FinancialsModal extends LightningElement {
    @api isOpen = false;
    @api recordid;
    @api isEdit = false;
    isLoading = false;
    _pendingFiles = {};

    @track formData = {
        arr: '',
        dateAs: null,
        balanceSheetProjections: '',
        multipleOfRevenue: '',
        burnRate: '',
        debtValue: '',
        cac: '',
        cashInHand: '',
        currentValuation: '',
        dau: '',
        ebitda: '',
        grossProfitMargin: '',
        interestCoverageRatio: '',
        ltv: '',
        marketingSpendPctRevenue: '',
        mau: '',
        mrr: '',
        netProfitMargin: '',
        numberOfPayingCustomers: '',
        pat: '',
        profitLossProjections: '',
        revenueGrowthRate: '',
        revenueLastFY: '',
        revenueYtd: '',
        yearlyInterestPayments: '',
        cashFlowProjections: '',
        cashFlowStatement: null,
        profitAndLoss: null,
        balanceSheet: null,
        cashFlowProjection: null,
        profitAndLossProjection: null,
        balanceSheetProjection: null,
        investors: []
    };

    @track hasSetInitialUsers = false;

    @api handleOpen() {
        this.isOpen = true;
    }

    @api
    set initialFinancials(value) {
        if (value) {
            let dateAs = value.dateAs;
            if (dateAs && /^\d{2}\/\d{2}\/\d{4}$/.test(dateAs)) {
                const [month, day, year] = dateAs.split('/');
                dateAs = `${year}-${month}-${day}`;
            }

            this.formData = {
                ...this.getEmptyForm(),
                ...value,
                dateAs: dateAs
            };
            this._pendingFiles = {};
            setTimeout(() => {
                const userSearch = this.template.querySelector('c-user-search');

                this.hasSetInitialUsers = false;

                if (userSearch && this.formData.investors) {
                    userSearch.setSelectedUsers(this.formData.investors);
                }
            }, 500)
        } else {
            this.formData = this.getEmptyForm();
            this._pendingFiles = {};
        }
    }

    get initialFinancials() {
        return null;
    }

    get modelTitle() {
        return this.formData.id ? 'Edit Financials' : 'Add Financials';
    }

    renderedCallback() {
        if (!this.hasSetInitialUsers && this.formData.investors?.length) {
            const userSearch = this.template.querySelector('c-user-search');
            if (userSearch) {
                userSearch.setSelectedUsers(this.formData.investors);
                this.hasSetInitialUsers = true;
            }
        }
    }

    getEmptyForm() {
        return {
            id: null,
            arr: '',
            dateAs: null,
            balanceSheetProjections: '',
            multipleOfRevenue: '',
            burnRate: '',
            debtValue: '',
            cac: '',
            cashInHand: '',
            currentValuation: '',
            dau: '',
            ebitda: '',
            grossProfitMargin: '',
            interestCoverageRatio: '',
            ltv: '',
            marketingSpendPctRevenue: '',
            mau: '',
            mrr: '',
            netProfitMargin: '',
            numberOfPayingCustomers: '',
            pat: '',
            profitLossProjections: '',
            revenueGrowthRate: '',
            revenueLastFY: '',
            revenueYtd: '',
            yearlyInterestPayments: '',
            cashFlowProjections: '',
            cashFlowStatement: null,
            profitAndLoss: null,
            balanceSheet: null,
            cashFlowProjection: null,
            profitAndLossProjection: null,
            balanceSheetProjection: null,
            investors: []
        };
    }

    handleInputChange(event) {
        const { field, value } = event.detail;
        this.formData = { ...this.formData, [field]: value };
    }

    handleFileChange(event) {
        const file = event.detail.value;
        const elementName = event.detail.field;
        const fileName = file.name;
        const contentVersionId = file.contentVersionId;
        const fileEntry = { fileName, contentVersionId };

        // Persist in the pending-files cache so it survives re-renders.
        this._pendingFiles = { ...this._pendingFiles, [elementName]: fileEntry };

        this.formData = { ...this.formData, [elementName]: fileEntry };
    }

    prepareFileWrapper(fileData) {
        if (fileData && fileData.contentVersionId) return fileData;
        if (typeof fileData === 'string' && fileData.startsWith('http')) return null;

        return null;
    }

    async handleSubmit(event) {

        const validation = validateForm(
            this.formData,
            {
                required: ['currentValuation', 'dateAs'],
                fieldValidators: {
                    currentValuation: { type: 'NUMBER' },
                    dateAs: { type: 'DATE' },
                    multipleOfRevenue: { type: 'NUMBER' },
                    cashInHand: { type: 'NUMBER' },
                    revenueYtd: { type: 'NUMBER' },
                    revenueLastFY: { type: 'NUMBER' },
                    revenueGrowthRate: { type: 'NUMBER' },
                    burnRate: { type: 'NUMBER' },
                    ebitda: { type: 'NUMBER' },
                    debtValue: { type: 'NUMBER' },
                    yearlyInterestPayments: { type: 'NUMBER' },
                    interestCoverageRatio: { type: 'NUMBER' },
                    grossProfitMargin: { type: 'NUMBER' },
                    netProfitMargin: { type: 'NUMBER' },
                    pat: { type: 'NUMBER' },
                    arr: { type: 'NUMBER' },
                    mrr: { type: 'NUMBER' },
                    cac: { type: 'NUMBER' },
                    ltv: { type: 'NUMBER' },
                    marketingSpendPctRevenue: { type: 'NUMBER' },
                    dau: { type: 'NUMBER' },
                    mau: { type: 'NUMBER' },
                    numberOfPayingCustomers: { type: 'NUMBER' },
                },
                fileValidators: [{ cashFlowStatement: ['pdf', 'application/pdf, application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'] },
                { profitAndLoss: ['pdf', 'application/pdf, application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'] },
                { profitAndLossProjection: ['pdf', 'application/pdf, application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'] },
                { cashFlowProjection: ['pdf', 'application/pdf, application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'] },
                { balanceSheetProjection: ['pdf', 'application/pdf, application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'] },
                { balanceSheet: ['pdf', 'application/pdf, application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'] }],
                startDateValidation: [{
                    field: 'dateAs',
                    message: 'Date As cannot be in the future'
                }],
            },
            this.template,
        );

        if (!validation.isValid) return;

        const wrapper = {
            ...this.formData,
            arr: this.formData.arr ? Number(this.formData.arr) : null,
            dateAs: this.formData.dateAs ? this.formData.dateAs : null,
            balanceSheetProjections: this.formData.balanceSheetProjections ? Number(this.formData.balanceSheetProjections) : null,
            multipleOfRevenue: this.formData.multipleOfRevenue ? Number(this.formData.multipleOfRevenue) : null,
            burnRate: this.formData.burnRate ? Number(this.formData.burnRate) : null,
            debtValue: this.formData.debtValue ? Number(this.formData.debtValue) : null,
            cac: this.formData.cac ? Number(this.formData.cac) : null,
            cashFlowProjections: this.formData.cashFlowProjections ? Number(this.formData.cashFlowProjections) : null,
            cashInHand: this.formData.cashInHand ? Number(this.formData.cashInHand) : null,
            currentValuation: this.formData.currentValuation ? Number(this.formData.currentValuation) : null,
            dau: this.formData.dau ? Number(this.formData.dau) : null,
            ebitda: this.formData.ebitda ? Number(this.formData.ebitda) : null,
            grossProfitMargin: this.formData.grossProfitMargin ? Number(this.formData.grossProfitMargin) : null,
            interestCoverageRatio: this.formData.interestCoverageRatio ? Number(this.formData.interestCoverageRatio) : null,
            ltv: this.formData.ltv ? Number(this.formData.ltv) : null,
            marketingSpendPctRevenue: this.formData.marketingSpendPctRevenue ? Number(this.formData.marketingSpendPctRevenue) : null,
            mau: this.formData.mau ? Number(this.formData.mau) : null,
            mrr: this.formData.mrr ? Number(this.formData.mrr) : null,
            netProfitMargin: this.formData.netProfitMargin ? Number(this.formData.netProfitMargin) : null,
            numberOfPayingCustomers: this.formData.numberOfPayingCustomers ? Number(this.formData.numberOfPayingCustomers) : null,
            pat: this.formData.pat ? Number(this.formData.pat) : null,
            profitLossProjections: this.formData.profitLossProjections ? Number(this.formData.profitLossProjections) : null,
            revenueGrowthRate: this.formData.revenueGrowthRate ? Number(this.formData.revenueGrowthRate) : null,
            revenueLastFY: this.formData.revenueLastFY ? Number(this.formData.revenueLastFY) : null,
            revenueYtd: this.formData.revenueYtd ? Number(this.formData.revenueYtd) : null,
            yearlyInterestPayments: this.formData.yearlyInterestPayments ? Number(this.formData.yearlyInterestPayments) : null,

            // Make sure file wrappers are properly structured
            cashFlowStatement: this.prepareFileWrapper(this.formData.cashFlowStatement),
            profitAndLoss: this.prepareFileWrapper(this.formData.profitAndLoss),
            balanceSheet: this.prepareFileWrapper(this.formData.balanceSheet),
            cashFlowProjection: this.prepareFileWrapper(this.formData.cashFlowProjection),
            profitAndLossProjection: this.prepareFileWrapper(this.formData.profitAndLossProjection),
            balanceSheetProjection: this.prepareFileWrapper(this.formData.balanceSheetProjection),

            userId: this.recordid,
        };

        this.isLoading = true;

        try {
            let result;

            if (!this.isEdit) {
                result = await createFinancials({ wrapper: wrapper });
            } else {
                result = await updateFinancials({ financialsId: this.formData.id, wrapper: wrapper });
            }

            if (result.success) {
                showToast(this, { title: 'Success', message: 'Financial Saved Successfully', variant: 'success' });
                this._pendingFiles = {};

                this.dispatchEvent(new CustomEvent('save', { detail: result }));
                this.closeDialog();
                this.formData = this.getEmptyForm();
            } else {
                showToast(this, { title: 'Error', message: result.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        } finally {
            this.isLoading = false;
        }
    }

    closeDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    handleClose() {
        this._pendingFiles = {};
        this.dispatchEvent(new CustomEvent('close'));
        this.isOpen = false;
        this.formData = { ...this.getEmptyForm() };
    }
}