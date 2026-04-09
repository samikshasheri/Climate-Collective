import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

import createTheoryOfChange from '@salesforce/apex/TheoryOfChangeController.createTheoryOfChange';
import updateTheoryOfChange from '@salesforce/apex/TheoryOfChangeController.updateTheoryOfChange';
import getActivityTypes from '@salesforce/apex/TheoryOfChangeController.getActivityTypes';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';

import { showToast, validateForm, handleCountryChange, processCountryStatePicklists, createOptions } from 'c/utility';
import ACCELERATION_OBJECT from '@salesforce/schema/Acceleration_programs__c';


export default class TheoryOfChangeModal extends LightningElement {

    @api isOpen;
    recordId = ''
    @track formData = {
        id: null,
        problemStatement: '',
        theoryOfChange: '',
        typeOfActivities: [],
        otherActivities: '',
        solution: '',
        shortToMediumOutcomes: '',
        targetBeneficiaries: '',
        impactMetrics: '',
        keyImpactMetrics: '',
        impactReportDoc: null,
        theoryOfChangeDoc: null,
        countriesOfOperation: [],
        officeCountry: '',
        officeState: '',
        officeCity: '',
        officePinCode: '',
        officeStreet: '',
    };

    isLoading = false;
    showOtherActivities = false;

    activityOptions = [];

    countryOptions = [];
    stateOptions = [];
    allStates = [];
    countryToStatesMap = {};

    @wire(CurrentPageReference)
    getPageRef(pageRef) {
        if (!pageRef) return;
        this.recordId =
            pageRef.state?.recordId ||
            pageRef.attributes?.recordId ||
            '';

        this.formData = { ...this.formData, userId: this.recordId || null };
    }

    @wire(getObjectInfo, { objectApiName: ACCELERATION_OBJECT })
    objectInfo;

    @wire(getPicklistValuesByRecordType, {
        objectApiName: ACCELERATION_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredPicklistValues({ data, error }) {
        if (data) {

            const { countryOptions, countryToStatesMap } = processCountryStatePicklists(data);

            this.countryOptions = countryOptions;

            this.countryToStatesMap = countryToStatesMap;
        } else if (error) {
            showToast(this, {
                title: 'Error',
                message: error.body.message,
                variant: 'error'
            })
        }
    }

    @api
    set initialRecord(value) {
        console.log('value ', JSON.stringify(value))
        if (value) {
            const labelToCode = new Map((this.countryOptions || []).map(o => [o.label, o.value]));

            const normalizedCountries = (value.countriesOfOperation || [])
                .map(c => labelToCode.get(c) || c) 
                .filter(Boolean);
            this.showOtherActivities = value.otherActivities?.length > 0 ? true : false;

            this.formData = {
                ...this.getEmptyForm(),
                ...value,
                countriesOfOperation: Array.isArray(normalizedCountries) ? normalizedCountries : [],
                userId: this.recordId
            };

            console.log('formData ', JSON.stringify(this.formData))

            this.isEdit = true;
            if (this.formData.officeCountry.length != 0) {
                this.countryChange();
            }

        } else {
            this.formData = { ...this.getEmptyForm(), userId: this.recordId };
            this.showOtherActivities = false;
        }
    }

    get initialRecord() {
        return null;
    }

    get dialogTitle() {
        return this.formData.id ? 'Edit Theory of Change' : 'Add Theory of Change';
    }

    connectedCallback() {
        this.createActivityOptions();
    }

    async createActivityOptions() {
        const activityOptions = await getActivityTypes();
        this.activityOptions = createOptions(activityOptions.data);
    }

    countryChange(event) {
        const value = event?.detail?.value ? event.detail.value : this.formData.officeCountry;
        const { selectedCountry, stateOptions } = handleCountryChange(value, this.countryToStatesMap);

        this.formData = {
            ...this.formData,
            officeCountry: selectedCountry,
            // NOTE: officeState should NOT be set to country value; keep existing state or reset as needed
            officeState: this.formData.officeState

        };

        this.stateOptions = stateOptions;
    }

    getEmptyForm() {
        return {
            id: null, 
            problemStatement: '',
            theoryOfChange: '',
            typeOfActivities: [],
            otherActivities: '',
            solution: '',
            shortToMediumOutcomes: '',
            targetBeneficiaries: '',
            impactMetrics: '',
            keyImpactMetrics: '',
            impactReportDoc: null,
            theoryOfChangeDoc: null,
            countriesOfOperation: [],
            officeCountry: '',
            officeState: '',
            officeCity: '',
            officePinCode: '',
            officeStreet: '',
        };
    }

    // FILE HANDLER (from c-input-wrapper)
    handleFileChange(event) {
        const file = event.detail.value;
        const elementName = event.detail.field;
        const fileName = file.name;
        const contentVersionId = file.contentVersionId;
        this.formData = { ...this.formData, [elementName]: { fileName: fileName, contentVersionId: contentVersionId } };
    }

    // NORMAL INPUT HANDLER
    handleInputChange(event) {
        const field = event.detail.field;
        const value = event.detail.value;

        this.formData = { ...this.formData, [field]: value };
    }

    handleSelect(event) {
        const { field, value } = event.detail;

        if (field === 'typeOfActivities') {
            if (value.includes('Other')) {
                this.showOtherActivities = true
            } else {
                this.showOtherActivities = false;
                this.formData = { ...this.formData, [field]: value, otherActivities: '' };
            }
        }
        this.formData = {
            ...this.formData,
            [field]: value
        };
    }

    async handleSubmit(event) {
        event.preventDefault();

        const validation = validateForm(
            this.formData,
            {
                required: ['problemStatement', 'theoryOfChange', 'solution'],
                conditionalRequired: [
                    {
                        field: 'otherActivities',
                        when: () => this.showOtherActivities === true,
                        message: 'This field is required when \'Other\' is selected in Type of Activities'
                    }
                ],
                fieldValidators: {
                    problemStatement: { type: 'LONG_TEXT' },
                    theoryOfChange: { type: 'LONG_TEXT' },
                    otherActivities: { type: 'LONG_TEXT' },
                    keyImpactMetrics: { type: 'LONG_TEXT' },
                    solution: { type: 'LONG_TEXT' },
                    targetBeneficiaries: { type: 'TEXT' },
                    impactMetrics: { type: 'TEXT' },
                    officeCountry: { type: 'TEXT' },
                    officeState: { type: 'TEXT' },
                    officeStreet: { type: 'TEXT' },
                    officePincode: { type: 'TEXT' },
                    officeCity: { type: 'TEXT' },
                    shortToMediumOutcomes: { type: 'LONG_TEXT' }
                },
                fileValidators: [{ theoryOfChangeDoc: ".pdf, .docx, .xlsx, .xls, .ppt, .pptx", impactReportDoc: ".pdf, .docx, .xlsx, .xls, .ppt, .pptx" }]
            },
            this.template,
        );

        if (!validation.isValid) return;
        const payload = {
            ...this.formData,
            userId: this.recordId || null
        };

        try {
            let result;
            this.isLoading = true;
            if (this.formData.id) {
                result = await updateTheoryOfChange({ w: payload });
            } else {
                result = await createTheoryOfChange({ w: payload });
            }

            showToast(this, { title: 'success', message: 'Theory of Change created', variant: 'success' })
            this.closeDialog();
            this.dispatchEvent(new CustomEvent('save', { detail: result }));

        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' })
        } finally {
            this.isLoading = false
        }
    }


    closeDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    handleDialogClose() {
        this.isOpen = false;
        this.formData = this.getEmptyForm();
        this.dispatchEvent(new CustomEvent('close'));
    }

}