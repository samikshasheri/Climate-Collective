import { LightningElement, api, track, wire } from 'lwc';

import getStartupLifecycleOptions from '@salesforce/apex/InvestmentThesisController.getStartupLifecycleOptions';
import getDealType from '@salesforce/apex/ActiveFundsController.getDealType';
import getDomain from '@salesforce/apex/UserBasicController.getDomain';
import saveActiveFund from '@salesforce/apex/ActiveFundsController.saveActiveFund';
import ACCELERATION_OBJECT from '@salesforce/schema/Acceleration_programs__c';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';

import { createOptions, validateForm } from 'c/utility';
import { showToast } from 'c/utility';

export default class FundModal extends LightningElement {

    @api isDialogOpen = false;
    @api parentId = '';
    @api recordId = '';
    isLoading = false;

    @track formData = {
        aboutActiveFunds: '',
        fundDescription: '',
        fundManagers: '',
        fundManagerDescription: '',
        fundSize: '',
        averageChequeSize: '',
        requirements: '',
        startupLifecycle: '',
        fundFocus: [],
        investmentCountries: [],
        preferredDealSize: '',
        geographyFocus: '',
        invitingOtherInvestors: '',
        dealType: '',
        applyLink: '',
        id: null
    };

    lifecycleOptions = [];
    domainOptions = [];
    countryOptions = [];

    yesNoOptions = [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' }
    ];
    dealTypeOptions = [];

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
            showToast(this, {
                title: 'Error',
                message: error.body.message,
                variant: 'error'
            });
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

    @api
    set initialFund(value) {
        if (value) {
            this.formData = {
                ...this.getEmptyForm(),
                ...value,
                preferredDealSize: value.preferredDealSize != null ? String(value.preferredDealSize) : '',
                averageChequeSize: value.averageChequeSize != null ? String(value.averageChequeSize) : '',
                invitingOtherInvestors:
                    value.invitingOtherInvestors === true
                        ? 'Yes'
                        : value.invitingOtherInvestors === false
                            ? 'No'
                            : ''
            };
            this.isEdit = true;
        } else {
            this.formData = this.getEmptyForm();
            this.isEdit = false;
        }
    }

    get initialFund() {
        return null
    }

    get modalTitle() {
        return this.formData.id ? 'Edit Fund' : 'Add Fund';
    }

    getEmptyForm() {
        return {
            aboutActiveFunds: '',
            fundDescription: '',
            fundManagers: '',
            fundManagerDescription: '',
            fundSize: '',
            averageChequeSize: '',
            requirements: '',
            startupLifecycle: '',
            fundFocus: [],
            investmentCountries: [],
            preferredDealSize: '',
            geographyFocus: '',
            invitingOtherInvestors: '',
            dealType: '',
            applyLink: '',
            id: null
        };
    }

    handleInputChange(event) {
        const { field, value } = event.detail;
        this.formData = { ...this.formData, [field]: value };
    }

    handleSelect(event) {
        const { field, value } = event.detail;
        this.formData = { ...this.formData, [field]: value };
    }

    async handleSubmit(event) {
        event.preventDefault();

        const validation = validateForm(
            this.formData,
            {
                required: [
                    'aboutActiveFunds',
                    'fundDescription',
                    'requirements',
                    'startupLifecycle',
                    'fundFocus',
                    'investmentCountries',
                    'invitingOtherInvestors',
                    'preferredDealSize'
                ],
                fieldValidators: {
                    aboutActiveFunds: { type: 'LONG_TEXT' },
                    fundDescription: { type: 'LONG_TEXT' },
                    fundManagers: { type: 'TEXT' },
                    fundManagerDescription: { type: 'LONG_TEXT' },
                    fundSize: { type: 'NUMBER' },
                    averageChequeSize: { type: 'RANGE_NUMBER' },
                    requirements: { type: 'LONG_TEXT' },
                    preferredDealSize: { type: 'RANGE_NUMBER' },
                    geographyFocus: { type: 'TEXT' },
                    applyLink: { type: 'URL' }
                }
            },
            this.template,
        );

        if (!validation.isValid) return;

        const payload = {
            id: this.formData.id || null, 
            aboutActiveFunds: this.formData.aboutActiveFunds || null,

            fundDescription: this.formData.fundDescription || null,
            fundManagers: this.formData.fundManagers || null,
            fundManagerDescription: this.formData.fundManagerDescription || null,

            fundSize: this.formData.fundSize
                ? Number(this.formData.fundSize)
                : null,

            averageChequeSize: this.formData.averageChequeSize || null,

            requirements: this.formData.requirements || null,
            startupLifecycle: this.formData.startupLifecycle || null,

            fundFocus: this.formData.fundFocus?.length
                ? this.formData.fundFocus
                : [],

            investmentCountries: this.formData.investmentCountries?.length
                ? this.formData.investmentCountries
                : [],

            preferredDealSize: this.formData.preferredDealSize || null,

            geographyFocus: this.formData.geographyFocus || null,

            invitingOtherInvestors: this.formData.invitingOtherInvestors === "Yes",

            dealType: this.formData.dealType || null,
            applyLink: this.formData.applyLink || null,

            parentId: this.parentId || null 
        };

        try {
            this.isLoading = true;
            const result = await saveActiveFund({ wrapper: payload })
            this.dispatchEvent(new CustomEvent('save', { detail: result }));
            this.closeDialog();
            this.formData = this.getEmptyForm()
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' })
        } finally {
            this.isLoading = false;
        }
    }

    @api async handleOpen() {
        try {
            const lifeCycle = await getStartupLifecycleOptions();
            this.lifecycleOptions = lifeCycle.data;
            const domain = await getDomain();
            this.domainOptions = createOptions(domain.data);
            const dealType = await getDealType();
            this.dealTypeOptions = dealType.success ? createOptions(dealType.data) : [];
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' })
        }
    }

    closeDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    handleClose() {
        this.isDialogOpen = false;
        this.formData = this.getEmptyForm();
    }
}