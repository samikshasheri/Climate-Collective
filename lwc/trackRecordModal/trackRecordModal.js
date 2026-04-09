import { LightningElement, api, track } from 'lwc';

import getPicklists from '@salesforce/apex/TrackRecordController.getPicklists';
import saveTrackRecord from '@salesforce/apex/TrackRecordController.saveTrackRecord';
import { showToast, validateForm, validateInput } from 'c/utility';

export default class TrackRecordModal extends LightningElement {

    @api modalTitle = 'Add Track Record';
    @api isDialogOpen;
    @api recordId = ''
    isLoading = false;

    /* ---------------- FORM DATA ---------------- */
    @track formData = {
        trackRecordDescription: '',
        startupName: '',
        startupDescription: '',
        domain: [],
        otherDomain: '',
        website: '',
        investmentAmount: null,
        valuation: null,
        dealType: '',
        exitTake: null,
        exitValuation: null,
        cagr: '',      
        investmentYear: '',
        investmentStage: '',
        exited: false,
        exitYear: '',
        ledRound: false,
        coInvested: false,
        logo: null
    };

    @track exitYearError = '';

    /* ---------------- PICKLIST OPTIONS ---------------- */
    @track domainOptions = [];
    @track dealTypeOptions = [];
    @track stageOptions = [];
    yesNoOptions = [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' }
    ];

    @api
    set initialProduct(value) {
        if (value) {
            this.formData = {
                ...this.getEmptyForm(),
                ...value
            };
            this.modalTitle = 'Edit Track Record'
        } else {
            this.formData = this.getEmptyForm();
        }
    }

    get initialProduct() {
        return null;
    }

    get isOtherDomain() {
        return Array.isArray(this.formData.domain) && this.formData.domain.includes('Other');
    }

    get hasExited() {
        if (!this.formData.exited) {
            this.formData = { ...this.formData, exitYear: null, exitValuation: null, exitTake: null };
        }
        return !this.formData.exited === true || !this.formData.exited === 'true';
    }

    getEmptyForm() {
        return {
            trackRecordDescription: '',
            startupName: '',
            startupDescription: '',
            domain: [],
            otherDomain: '',
            website: '',
            investmentAmount: null,
            valuation: null,
            dealType: '',
            exitTake: null,
            exitValuation: null,
            cagr: '',         
            investmentYear: '',
            investmentStage: '',
            exited: false,
            exitYear: '',
            ledRound: false,
            coInvested: false
        };
    }

    /* ---------------- LOAD PICKLISTS ---------------- */
    connectedCallback() {
        this.loadPicklists();
    }

    loadPicklists() {
        getPicklists()
            .then(result => {
                if (result.success) {
                    const picklists = result.data || {};
                    this.domainOptions = this.toOptions(picklists.Domain_3__c || []);
                    this.dealTypeOptions = this.toOptions(picklists.Deal_Type__c || []);
                    this.stageOptions = this.toOptions(picklists.Investment_Stage__c || []);
                } else {
                    showToast(this, { title: 'Error', message: result.message, variant: 'error' });
                }
            })
            .catch(error => {
                showToast(this, { title: 'Error', message: 'Unexpected error', variant: 'error' });
            });
    }

    get minExitYear() {
        return this.formData.investmentYear || '';
    }

    toOptions(values) {
        return values.map(v => ({ label: v, value: v }));
    }

    /* ---------------- HANDLERS ---------------- */
    handleInputChange(event) {
        const { field, value } = event.detail;
        let updated = { ...this.formData, [field]: value };
        if (field === 'domain' && (!value || !value.includes('Other'))) {
            updated = { ...updated, otherDomain: '' };
        }

        if (field === 'exited' && !value) {
            updated = { ...updated, exitYear: null, exitValuation: null, exitTake: null };
            this.exitYearError = '';
        }

        if (field === 'investmentYear' && updated.exitYear && value > updated.exitYear) {
            updated = { ...updated, exitYear: null };
            this.exitYearError = '';
        }

        if (field === 'exitYear' && value && updated.investmentYear && value < updated.investmentYear) {
            this.exitYearError = 'Exit year cannot be before the investment year.';
        } else if (field === 'exitYear') {
            this.exitYearError = '';
        }

        this.formData = updated;
    }

    handleFile(event) {
        const file = event.detail.value;
        const elementName = event.detail.field;
        const fileName = file.name;
        const contentVersionId = file.contentVersionId;
        this.formData = { ...this.formData, [elementName]: { fileName: fileName, contentVersionId: contentVersionId } };
    }

    prepareFileWrapper(fileData) {
        if (fileData && fileData.contentVersionId) return fileData;
        if (typeof fileData === 'string' && fileData.startsWith('http')) return null;
        return null;
    }

    async handleSubmit(e) {
        e.preventDefault();

        if (this.exitYearError) return;

        const validation = validateForm(
            this.formData,
            {
                required: ['startupName', 'domain', 'startupDescription', 'website', 'dealType', 'investmentYear', 'cagr'],
                fieldValidators: {
                    startupName: { type: 'TEXT' },
                    trackRecordDescription: { type: 'LONG_TEXT' },
                    startupDescription: { type: 'LONG_TEXT' },
                    otherDomain: { type: 'TEXT' },
                    website: { type: 'URL' },
                    investmentAmount: { type: 'NUMBER' },
                    valuation: { type: 'NUMBER' },
                    exitTake: { type: 'NUMBER' },
                    exitValuation: { type: 'NUMBER' },
                    investmentYear: { type: 'MONTH' },
                    exitYear: { type: 'MONTH' },
                    cagr: { type: 'NUMBER' }
                },
                conditionalRequired: [
                    { field: 'exitYear', when: (data) => data.exited, message: 'Exit Year is required if Exited is checked' },
                    { field: 'otherDomain', when: (data) => Array.isArray(data.domain) && data.domain.includes('Other'), message: 'This field is required' }
                ],
                fileValidators: [{ logo: ['jpg', 'png'] }],
                startDateValidation: [
                    { field: 'investmentYear', message: 'Investment Year cannot be in the future. Please select a valid month.' },
                    { field: 'exitYear', message: 'Exit Year cannot be in the future. Please select a valid month.' }
                ],
                dateFields: {
                    start: 'investmentYear',
                    end: 'exitYear',
                    message: 'Exit Year cannot be before Investment Year. Please select a valid month.'
                }
            },
            this.template,
        );

        if (!validation.isValid) return;

        const trackRecordPayload = {
            id: this.formData.id || null,
            userId: this.recordId || null,
            trackRecordDescription: this.formData.trackRecordDescription || '',
            startupName: this.formData.startupName || '',
            startupDescription: this.formData.startupDescription || '',
            domain: Array.isArray(this.formData.domain) ? this.formData.domain : [],
            otherDomain: this.isOtherDomain ? (this.formData.otherDomain || '') : '',
            website: this.formData.website || '',
            investmentAmount: this.formData.investmentAmount != null ? Number(this.formData.investmentAmount) : null,
            valuation: this.formData.valuation || null,
            dealType: this.formData.dealType || '',
            exitTake: this.formData.exitTake != null ? Number(this.formData.exitTake) : null,
            exitValuation: this.formData.exitValuation || null,
            cagr: this.formData.cagr || '',
            investmentYear: this.formData.investmentYear || null,
            investmentStage: this.formData.investmentStage || '',
            exited: this.formData.exited,
            exitYear: this.formData.exitYear != null ? this.formData.exitYear : null,
            ledRound: this.formData.ledRound === true || this.formData.ledRound === 'true' ? true : false,
            coInvested: this.formData.coInvested === true || this.formData.coInvested === 'true' ? true : false,
            logo: this.prepareFileWrapper(this.formData.logo)
        };

        try {
            let result;
            this.isLoading = true;
            result = await saveTrackRecord({ wrapper: trackRecordPayload });
            this.dispatchEvent(new CustomEvent('save', { detail: result }));
            this.closeDialog();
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
        this.dispatchEvent(new CustomEvent('close'));
        this.formData = this.getEmptyForm();
    }
}