import { LightningElement, api, track, wire } from 'lwc';

import createFundraising from '@salesforce/apex/FundraisingController.createFundraising'
import updateFundraising from '@salesforce/apex/FundraisingController.updateFundraising'
import getFundTypes from '@salesforce/apex/FundraisingController.getFundTypes'
import getRounds from '@salesforce/apex/FundraisingController.getRounds'

import { showToast, validateForm, validateInput } from 'c/utility';

export default class FundraisingModal extends LightningElement {
    @api isOpen = false;
    @api initialData;
    @api recordId = ''
    @api existingDates = [];
    // ── CHANGE 2: new prop — true when toggle is ON (looking for investment) ──
    @api isActiveFundraising = false;
    // ─────────────────────────────────────────────────────────────────────────
    roundOptions = [];
    typeOfFundOptions = [];
    @api isEdit;
    isLoading = false;
    showOtherFunds = false;

    @track currentStep = 1;
    @track selectedRecordType = '';
    // ─────────────────────────────────────────────────────────────────────────

    @track formData = {
        amountOfFunds: null,
        dataAsOn: null,
        typeOfFund: [],
        otherFunds: '',
        round: '',
        nameOfInvestorOrg: '',
        valuation: '',
        fundraisingDeck: null,
        capTable: null,
        debtTable: null,
        financialProjections: null,
        dueDiligenceDocs: null,
        founders: null,
        financials: null,
        company: null
    };

    // ── Step getters ───────────────────────────────────────────────────────────
    get isStepOne()   { return this.currentStep === 1; }
    get isStepTwo()   { return this.currentStep === 2; }
    get isStepThree() { return this.currentStep === 3; }

    get isCurrentSelected()  { return this.selectedRecordType === 'Current_Funding_RT'; }
    get isPreviousSelected() { return this.selectedRecordType === 'Previous_Funding_RT'; }
    get isNextDisabled()     { return this.selectedRecordType === ''; }

    get selectedRecordTypeLabel() {
        return this.isCurrentSelected ? 'Current Funding' : 'Previous Funding';
    }

    // ── CHANGE 2: radio disable getters based on toggle state ────────────────
    // Toggle ON  (isActiveFundraising = true)  → only Current Funding allowed
    // Toggle OFF (isActiveFundraising = false) → only Previous Funding allowed
    get isCurrentDisabled()  { return !this.isActiveFundraising; }
    get isPreviousDisabled() { return  !!this.isActiveFundraising; }
    // ─────────────────────────────────────────────────────────────────────────

    // ── CHANGE 2: updated class getters that add radio-option-disabled ────────
    get currentRadioClass() {
        if (this.isCurrentDisabled) return 'radio-option radio-option-disabled';
        return this.isCurrentSelected ? 'radio-option radio-option-selected' : 'radio-option';
    }
    get previousRadioClass() {
        if (this.isPreviousDisabled) return 'radio-option radio-option-disabled';
        return this.isPreviousSelected ? 'radio-option radio-option-selected' : 'radio-option';
    }
    // ─────────────────────────────────────────────────────────────────────────

    @api
    set initialFundraising(value) {
        if (value) {
            const data = value.record ? value.record : value;
            this.formData = {
                ...this.getEmptyForm(),
                ...data,
                // Ensure all new fields are mapped correctly
                dataAsOn : data.dataAsOn ?? null,
                nameOfInvestorOrg : data.nameOfInvestorOrg ?? '',
                valuation         : data.valuation ?? '',
            };
            // Set record type for edit mode
            if (data.recordTypeDeveloperName) {
                this.selectedRecordType = data.recordTypeDeveloperName;
            }
            if (Array.isArray(data.typeOfFund) && data.typeOfFund.includes('Other')) {
                this.showOtherFunds = true;
            } else {
                this.showOtherFunds = false;
            }
            this.currentStep = 2;
        } else {
            this.formData = this.getEmptyForm();
            this.currentStep = 1;
        }
    }

    get initialFundraising() {
        return null;
    }

    getEmptyForm() {
        return {
            id: null,
            amountOfFunds: null,
            dataAsOn: null,
            typeOfFund: [],
            otherFunds: '',
            round: '',
            nameOfInvestorOrg: '',
            valuation: '',
            fundraisingDeck: null,
            capTable: null,
            debtTable: null,
            financialProjections: null,
            dueDiligenceDocs: null,
            founders: null,
            financials: null,
            company: null
        };
    }

    @wire(getFundTypes)
    wiredFunds({ data, error }) {
        if (data) {
            const typeOfFundOptionsData = data.data
            this.typeOfFundOptions = typeOfFundOptionsData.map(item => ({ label: item, value: item }));
        } else if (error) {
        }
    }

    @wire(getRounds)
    wiredRounds({ data, error }) {
        if (data) {
            const roundOptionsData = data.data
            this.roundOptions = roundOptionsData.map(item => ({ label: item, value: item }));
        } else if (error) {
        }
    }

    connectedCallback() {
        if (this.initialData) {
            this.formData = { ...this.formData, ...this.initialData };
        }
    }

    // ── Navigation handlers ────────────────────────────────────────────────────
    // ── CHANGE 2: guard selectCurrent/selectPrevious against disabled state ──
    selectCurrent()  { if (!this.isCurrentDisabled)  this.selectedRecordType = 'Current_Funding_RT'; }
    selectPrevious() { if (!this.isPreviousDisabled) this.selectedRecordType = 'Previous_Funding_RT'; }
    // ─────────────────────────────────────────────────────────────────────────

    goToStepTwo() {
        if (this.selectedRecordType) this.currentStep = 2;
    }

    goBackToStepOne() {
        this.currentStep = 1;
        this.formData = this.getEmptyForm();
        this.showOtherFunds = false;
    }
    // ─────────────────────────────────────────────────────────────────────────

    handleInputChange(event) {
        const { field, value } = event.detail;
        this.formData = { ...this.formData, [field]: value };
    }

    handleSelectChange(event) {
        const { field, value } = event.detail;

        if (field === 'typeOfFund') {
            if (value.includes('Other')) {
                this.showOtherFunds = true;
                this.formData = { ...this.formData, [field]: value };
            } else {
                this.showOtherFunds = false;
                // clear both typeOfFund and otherFunds in one spread
                this.formData = { ...this.formData, [field]: value, otherFunds: '' };
            }
        } else {
            this.formData = { ...this.formData, [field]: value };
        }
    }

    handleFileChange(event) {
        const file = event.detail.value;
        const elementName = event.detail.field;
        const fileName = file.name;
        const contentVersionId = file.contentVersionId;
        this.formData = { ...this.formData, [elementName]: { fileName: fileName, contentVersionId: contentVersionId } };
    }

    prepareFileWrapper(fileData) {
        // If it's already a FileWrapper object, keep it
        if (fileData && fileData.contentVersionId) return fileData;

        // If it's a URL string from existing record, return null (no upload)
        if (typeof fileData === 'string' && fileData.startsWith('http')) return null;

        return null;
    }

    async handleSubmit() {

        // ── DATE VALIDATION ──────────────────────────────────────────
        const dataAsOnValue = this.formData.dataAsOn;

        // 1. Required check
        if (!dataAsOnValue) {
            showToast(this, { title: 'Error', message: 'Data As On is required.', variant: 'error' });
            return;
        }

        // 2. Future dates NOT allowed (today and past are allowed)
        const [year, month, day] = dataAsOnValue.split('-').map(Number);
        const selectedDate = new Date(year, month - 1, day);
        const today = new Date();
        today.setHours(0, 0, 0, 0);

        if (selectedDate > today) {
            showToast(this, { title: 'Error', message: 'Data As On cannot be a future date.', variant: 'error' });
            return;
        }

        // 3. Unique per user — same user cannot select the same date twice
        const existingDatesList = Array.isArray(this.existingDates) ? this.existingDates : [];
        const isDuplicate = existingDatesList.some(existing => {
            if (this.isEdit && this.formData.id) {
                return existing.id !== this.formData.id && existing.dataAsOn === dataAsOnValue;
            }
            return existing.dataAsOn === dataAsOnValue;
        });

        if (isDuplicate) {
            showToast(this, { title: 'Error', message: 'This data As On has already been used. Please select a different date.', variant: 'error' });
            return;
        }
        // ── END DATE VALIDATION ──────────────────────────────────────────────

        const requiredFields = this.isPreviousSelected
            ? ['amountOfFunds', 'typeOfFund', 'dataAsOn', 'nameOfInvestorOrg']
            : ['amountOfFunds', 'typeOfFund', 'dataAsOn', 'nameOfInvestorOrg'];
        // ─────────────────────────────────────────────────────────────────────

        const validation = validateForm(
            this.formData,
            {
                required: requiredFields,
                conditionalRequired: [
                    {
                        field: 'otherFunds',
                        when: () => this.showOtherFunds === true,
                        message: 'This field is required when \'Other\' is selected in Type of Fund'
                    }
                ],
                fieldValidators: {
                    amountOfFunds: { type: 'NUMBER' },
                    valuation: { type: 'NUMBER' },
                },
                fileValidators: [
                    { fundraisingDeck: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { capTable: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { debtTable: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { financialProjections: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { dueDiligenceDocs: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { founders: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { financials: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { company: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] }
                ],
            },
            this.template,
        );
        if (!validation.isValid) return;

        const payload = {
            id: this.formData.id,
            userId: this.recordId,
            recordTypeDeveloperName: this.selectedRecordType,
            amountOfFunds: this.formData.amountOfFunds ? this.formData.amountOfFunds : null,
            dataAsOn: this.formData.dataAsOn ? this.formData.dataAsOn : null,
            round: this.formData.round,
            typeOfFund: this.formData.typeOfFund,
            otherFunds: this.formData.otherFunds ? this.formData.otherFunds.trim() : null,
            nameOfInvestorOrg: this.formData.nameOfInvestorOrg ? this.formData.nameOfInvestorOrg : null,
            valuation: this.formData.valuation ? this.formData.valuation : null,
            fundraisingDeck: this.prepareFileWrapper(this.formData.fundraisingDeck),
            capTable: this.prepareFileWrapper(this.formData.capTable),
            debtTable: this.prepareFileWrapper(this.formData.debtTable),
            financialProjections: this.prepareFileWrapper(this.formData.financialProjections),
            dueDiligenceDocs: this.prepareFileWrapper(this.formData.dueDiligenceDocs),
            founders: this.prepareFileWrapper(this.formData.founders),
            financials: this.prepareFileWrapper(this.formData.financials),
            company: this.prepareFileWrapper(this.formData.company)
        };


        let response;
        try {
            this.isLoading = true;
            if (!this.isEdit) {
                response = await createFundraising({ wrapper: payload });
            } else {
                response = await updateFundraising({ fundraisingId: this.formData.id, wrapper: payload });
            }

            if (response.success) {
                this.currentStep = 3; // show success screen
                this.dispatchEvent(new CustomEvent('save', { detail: response }));
                this.resetForm();
            } else {
                showToast(this, { title: 'error', message: response.message, variant: 'error' })
            }
        } catch (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' })
        } finally {
            this.isLoading = false;
        }
    }

    closeDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
        this.resetForm();
    }

    resetForm() {
        this.showOtherFunds = false;
        this.selectedRecordType = '';
        this.currentStep = 1;
        this.formData = {
            amountOfFunds: null,
            dataAsOn: null,
            typeOfFund: [],
            otherFunds: '',
            round: '',
            nameOfInvestorOrg: '',
            valuation: '',
            fundraisingDeck: null,
            capTable: null,
            debtTable: null,
            financialProjections: null,
            dueDiligenceDocs: null,
            founders: null,
            financials: null,
            company: null
        };
    }
}