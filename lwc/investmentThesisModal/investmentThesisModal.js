import { LightningElement, api, track, wire } from 'lwc';
import saveInvestmentThesis from '@salesforce/apex/InvestmentThesisController.saveInvestmentThesis';
 
import getStartupLifecycleOptions from '@salesforce/apex/InvestmentThesisController.getStartupLifecycleOptions';
import getFounderTypeOptions from '@salesforce/apex/InvestmentThesisController.getFounderTypeOptions';
import getClimateTechOptions from '@salesforce/apex/InvestmentThesisController.getClimateTechOptions';
import getCountryOptions from '@salesforce/apex/InvestmentThesisController.getCountryOptions';
import getSupportOptions from '@salesforce/apex/InvestmentThesisController.getSupportOptions';
 import ACCELERATION_OBJECT from '@salesforce/schema/Acceleration_programs__c';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
 import { showToast, createOptions, validateForm, validateInput } from 'c/utility';
 
export default class InvestmentThesisModal extends LightningElement {
    @api isDialogOpen;
    @api recordId;
    @api modalTitle = 'Investment Thesis';
    isLoading = false;
 
    isEdit = false;
 
    countryOptions = [];
 
    /* ---------------- FORM STATE ---------------- */
    @track formData = this.getEmptyForm();
 
    getEmptyForm() {
        return {
            id: null,
            description: '',
            startupLifecycle: '',
            climateTechSectors: [],
            investmentCountries: [],
            preferredDealSize: '',
            interestedInSyndicates: false,
            preferLeadRounds: false,
            openToFollowOnFunding: false,
            founderType: '',
            otherFounderType: '',       
            supportBeyondCapital: [],
             otherSupportBeyondCapital: '' 
        };
    }
 
    /* ---------------- INITIAL DATA ---------------- */
    @api
    set initialThesis(value) {
        if (value) {
            this.formData = {
                ...this.getEmptyForm(),
                ...value,
                preferredDealSize: value.preferredDealSize != null ? String(value.preferredDealSize) : ''
            };
            this.isEdit = true;
        } else {
            this.formData = this.getEmptyForm();
            this.isEdit = false;
        }
    }
 
    get initialThesis() {
        return null
    }
 get isOtherFounderType() {
    return this.formData.founderType === 'Other';
}
get isOtherSupportBeyondCapital() {
    return Array.isArray(this.formData.supportBeyondCapital) && 
           this.formData.supportBeyondCapital.includes('Other');
}
    get disableRounds() {
        if(!this.formData.interestedInSyndicates) {
            this.formData.preferLeadRounds = false;
        }
        return !this.formData.interestedInSyndicates;
    }
 
    /* ---------------- PICKLIST OPTIONS ---------------- */
    @track startupLifecycleOptions = [];
    @track founderTypeOptions = [];
    @track climateTechOptions = [];
    @track supportOptions = [];
 
    connectedCallback() {
        this.loadPicklists();
    }
 
    async loadPicklists() {
        try {
            const [
                lifecycle,
                founder,
                climate,
                support
            ] = await Promise.all([
                getStartupLifecycleOptions(),
                getFounderTypeOptions(),
                getClimateTechOptions(),
                getSupportOptions()
            ]);
 
            this.startupLifecycleOptions = lifecycle.data;
            this.founderTypeOptions = founder.data;
            this.climateTechOptions = climate.data;
            this.supportOptions = support.data;
 
        } catch (e) {
            showToast(this, {
                title: 'Error',
                message: 'Failed to load picklists',
                variant: 'error'
            });
        }
    }
 
    // Get Object Info first (required for getPicklistValuesByRecordType)
    @wire(getObjectInfo, { objectApiName: ACCELERATION_OBJECT })
    objectInfo;
 
    // Get dependent picklist values for Country/State
    @wire(getPicklistValuesByRecordType, {
        objectApiName: ACCELERATION_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.processCountryStatePicklists(data);
        } else if (error) {
        }
    }
 
    processCountryStatePicklists(data) {
        // Country
        const countryFieldInfo = data.picklistFieldValues.Geographic_Scope__CountryCode__s;
 
        this.countryOptions = countryFieldInfo.values.map(v => ({
            label: v.label,
            value: v.value
        }));
    }
 
    /* ---------------- HANDLERS ---------------- */
    handleInputChange(event) {
        const { field, value } = event.detail;
        this.formData = { ...this.formData, [field]: value };
 
        const validationResult = validateInput(field, value);
 
        if (!validationResult.isValid) {
            this.setError(validationResult.errorMessage);
            return;
        } else {
            this.clearError();
        }
    }
 handleSelect(event) {
    const { field, value } = event.detail;
    const updated = { ...this.formData, [field]: value };

    if (field === 'founderType' && value !== 'Other') {
        updated.otherFounderType = '';
    }

    // Clear other support field if Other is deselected from multiselect
    if (field === 'supportBeyondCapital' && !value.includes('Other')) {
        updated.otherSupportBeyondCapital = '';
    }

    this.formData = updated;
}
    /* ---------------- SAVE ---------------- */
    async handleSubmit(event) {
    event.preventDefault();

    const requiredFields = [
        'startupLifecycle',
        'climateTechSectors',
        'preferredDealSize',
        'description'
    ];

    if (this.isOtherFounderType) {
        requiredFields.push('otherFounderType');
    }
    if (this.isOtherSupportBeyondCapital) {
    requiredFields.push('otherSupportBeyondCapital');
}

    const validation = validateForm(
        this.formData,
        {
            required: requiredFields,
            fieldValidators: {
                preferredDealSize: { type: 'RANGE_NUMBER' },
                description: { type: 'LONG_TEXT' }
            }
        },
        this.template,
    );

    if (!validation.isValid) return;

    const request = {
        id: this.formData.id,
        userId: this.recordId,
        description: this.formData.description,
        startupLifecycle: this.formData.startupLifecycle,
        climateTechSectors: this.formData.climateTechSectors,
        investmentCountries: this.formData.investmentCountries,
        preferredDealSize: this.formData.preferredDealSize || null,
        interestedInSyndicates: this.formData.interestedInSyndicates,
        preferLeadRounds: this.formData.preferLeadRounds,
        openToFollowOnFunding: this.formData.openToFollowOnFunding,
        founderType: this.formData.founderType,
        otherFounderType: this.isOtherFounderType ? this.formData.otherFounderType : null, 
        supportBeyondCapital: this.formData.supportBeyondCapital,
            otherSupportBeyondCapital: this.isOtherSupportBeyondCapital ? this.formData.otherSupportBeyondCapital : null  

    };
    try {
            this.isLoading = true
            const result = await saveInvestmentThesis({ req: request });
 
            showToast(this, {
                title: 'Success',
                message: this.isEdit
                    ? 'Investment Thesis updated successfully'
                    : 'Investment Thesis created successfully',
                variant: 'success'
            });
 
            this.dispatchEvent(new CustomEvent('save', { detail: { data: result.data } }));
                console.log('Save event dispatched with result:', result);
            this.handleClose();
 
        } catch (e) {
            showToast(this, {
                title: 'Error',
                message: e.body.message,
                variant: 'error'
            });
        } finally {
            this.isLoading = false;
        }
    }
 
    dialogClose() {
        this.isDialogOpen = false;
    }
 
    handleClose() {
        const dialog = this.template.querySelector('c-dialog');
        if(dialog) dialog.close();
        this.dispatchEvent(new CustomEvent('close'));
    }
}