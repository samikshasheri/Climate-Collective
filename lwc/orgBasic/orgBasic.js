import { LightningElement, wire, track, api } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { refreshApex } from "@salesforce/apex";

import getOrgBasic from '@salesforce/apex/OrganizationController.getOrgBasic';
import getOrganizationDetail from '@salesforce/apex/OrganizationController.getOrganizationDetail';
import updateOrgBasic from '@salesforce/apex/OrganizationController.updateOrgBasic';
import getOrgPicklists from '@salesforce/apex/OrganizationController.getOrgPicklists';
import getSDGAlignment from "@salesforce/apex/LinkOrganizationController.getSDGAlignment"
import getTypeOfActiivty from "@salesforce/apex/LinkOrganizationController.getTypeOfActiivty"
import getIndustryFocus from "@salesforce/apex/LinkOrganizationController.getIndustryFocus"
import getTeamSize from "@salesforce/apex/LinkOrganizationController.getTeamSize"
import getFeeStructure from "@salesforce/apex/LinkOrganizationController.getFeeStructure"
import getModeOfCommunication from "@salesforce/apex/LinkOrganizationController.getModeOfCommunication"
import { getObjectInfo, getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import ACCELERATION_OBJECT from '@salesforce/schema/Acceleration_programs__c';
import { processCountryStatePicklists } from 'c/utility';

import { showToast, createOptions, handleCountryChange, validateForm } from 'c/utility';

export default class OrgBasic extends LightningElement {
    recordId;
    @api isDialogOpen = false;
    recordTypeName = '';
    isLoading = false;

    @api isOpen;

    @track data = {};
    @track formData = {};
    officeLocation = ''

    domains = [];
    startupStages = [];
    productStages = [];
    customerTypes = [];
    countryOptions = [];
    stateOptions = [];
    countryToStatesMap = {};
    sdgOptions = [];
    activitiesList = [];
    industryOptions = [];
    teamSizeOptions = [];
    feeTypeOptions = [];
    communitcationModeOptions = [];

    _isStartup = false;
    _isInvestor = false;
    _isCorporate = false;
    _isGovernmentAgency = false;
    _isServiceProvider = false;
    _isFoundation = false;
    _isESO = false;
    _isSelf = false;

    wiredOrgResults;
    showOtherActivities = false;
    showOtherIndustryFocus = false;
    showOtherDomain = false;

    // -----------------------------
    // Get Account Id from URL
    // -----------------------------
    @wire(CurrentPageReference)
    pageRef(ref) {
        if (ref?.attributes?.recordId) {
            this.recordId = ref.attributes.recordId;
        }
    }

    // -----------------------------
    // Load Organization Details (includes Record Type)
    // -----------------------------
    @wire(getOrganizationDetail, { Id: '$recordId' })
    wiredOrgDetail({ data, error }) {
        if (data) {
            if (data.data != null && data.success) {
                this.recordTypeName = data.data || '';
            } else if (!data.success) {
                showToast(this, { title: 'error', message: data.message, variant: 'error' });
            }
        } else if (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' });
        }
    }

    // -----------------------------
    // Load Account data
    // -----------------------------
    @wire(getOrgBasic, { Id: '$recordId' })
    wiredOrg(result) {
        this.wiredOrgResults = result;
        const { data, error } = result;
        if (data) {
            if (data.data != null && data.success) {
                this.data = data.data;
            } else if (!data.success) {
                showToast(this, { title: 'error', message: data.message, variant: 'error' });
            }
        } else if (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' });
        }
    }

    // -----------------------------
    // Load picklists
    // -----------------------------
    @wire(getOrgPicklists)
    wiredPicklists({ data, error }) {
        if (data) {
            if (data.success) {
                this.domains = this.mapOptions(data.data.domain);
                this.startupStages = this.mapOptions(data.data.stageOfStartup);
                this.productStages = this.mapOptions(data.data.stageOfProduct);
                this.customerTypes = this.mapOptions(data.data.customerType);
            } else if (!data.success) {
                showToast(this, { title: 'error', message: data.message, variant: 'error' });
            }
        } else if (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' });
        }
    }

    @wire(getObjectInfo, { objectApiName: ACCELERATION_OBJECT })
    objectInfo;

    @wire(getPicklistValuesByRecordType, {
        objectApiName: ACCELERATION_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredCountryState({ data, error }) {
        if (data) {
            const { countryOptions, countryToStatesMap } = processCountryStatePicklists(data);

            this.countryOptions = (countryOptions || []).map(o => ({
                label: o.label,
                value: o.label
            }));

            const codeToLabel = new Map((countryOptions || []).map(o => [o.value, o.label]));
            const labelKeyedMap = {};

            Object.keys(countryToStatesMap || {}).forEach(code => {
                const label = codeToLabel.get(code) || code;
                labelKeyedMap[label] = (countryToStatesMap[code] || []).map(s => ({
                    label: s.label,
                    value: s.label
                }));
            });

            this.countryToStatesMap = labelKeyedMap;

        } else if (error) {
        }
    }

    countryChange(event) {
        const { selectedCountry, stateOptions } = handleCountryChange(event.detail.value, this.countryToStatesMap)
        this.formData = { ...this.formData, countries: selectedCountry, state: '' };
        this.stateOptions = stateOptions;
    }

    mapOptions(values = []) {
        return values.map(v => ({ label: v, value: v }));
    }

    get userEditAccess() {
        return this.isSelf && this.data.isApproved;
    }

    @api
    set isStartup(value) {
        this._isStartup = value === true || value === 'true';
    }
    get isStartup() {
        return this._isStartup;
    }

    @api
    set isInvestor(value) {
        this._isInvestor = value === true || value === 'true';
    }
    get isInvestor() {
        return this._isInvestor;
    }

    @api
    set isCorporate(value) {
        this._isCorporate = value === true || value === 'true';
    }
    get isCorporate() {
        return this._isCorporate;
    }

    @api
    set isGovernmentAgency(value) {
        this._isGovernmentAgency = value === true || value === 'true';
    }
    get isGovernmentAgency() {
        return this._isGovernmentAgency;
    }

    @api
    set isServiceProvider(value) {
        this._isServiceProvider = value === true || value === 'true';
    }
    get isServiceProvider() {
        return this._isServiceProvider;
    }

    @api
    set isFoundation(value) {
        this._isFoundation = value === true || value === 'true';
    }
    get isFoundation() {
        return this._isFoundation;
    }

    @api
    set isEso(value) {
        this._isESO = value === true || value === 'true';
    }
    get isEso() {
        return this._isESO;
    }

    @api
    set isSelf(value) {
        return this._isSelf = value === true || value === 'true';
    }
    get isSelf() {
        return this._isSelf
    }

    get showVisionMission() {
        return !this.isServiceProvider && !this.isInvestor;
    }

    get showStartupFields() {
        return this.isStartup;
    }

    get revenueGeneratingLabel() {
        return this.data.revenueGenerating ? 'Yes' : 'No';
    }

    get hasIPLabel() {
        return this.data.hasIP ? 'Yes' : 'No';
    }

    get isDomain() {
        return !this.isFoundation && !this.isServiceProvider
    }

    get isCaseStudies() {
        return this.isInvestor;
    }

    get isLocation() {
        return !this.isStartup && !this.isInvestor;
    }

    get isActivities() {
        return !this.isStartup && !this.isInvestor && !this.isServiceProvider
    }

    get isCustomerType() {
        return !this.isInvestor && !this.isServiceProvider
    }

    get isSdg() {
        return !this.isStartup && !this.isInvestor && !this.isServiceProvider;
    }

    get isTargetBeneficiaries() {
        return !this.isStartup && !this.isInvestor && !this.isServiceProvider;
    }

    get isSocialMedia() {
        return this.isCorporate || this.isEso || this.isFoundation;
    }

    get disableIP() {
        return !this.formData.hasIP;
    }

    get isYearOfIncorporation() {
        return (this.isGovernmentAgency || this.isCorporate || this.isInvestor || this.isEso || this.isFoundation)
    }

    getCountryLabel(valueOrLabel) {
        if (!valueOrLabel) return valueOrLabel;

        const opts = this.countryOptions || [];

        const isAlreadyLabel = opts.some(o => o.label === valueOrLabel);
        if (isAlreadyLabel) return valueOrLabel;

        const match = opts.find(o => o.value === valueOrLabel);
        return match ? match.label : valueOrLabel;
    }

    // -----------------------------
    // Dialog actions
    // -----------------------------
    async openDialog() {
        const cloned = JSON.parse(JSON.stringify(this.data));
        const otherActivitiesArray = (cloned.otherActivities || '')
            .split(',').map(s => s.trim()).filter(s => s.length > 0);

        const picklistOnlyActivities = (cloned.activities || [])
            .filter(s => !otherActivitiesArray.includes(s.trim()));
        const hasOtherActivities = otherActivitiesArray.length > 0;
        this.showOtherActivities = hasOtherActivities;

        const finalActivities = hasOtherActivities && !picklistOnlyActivities.includes('Other')
            ? [...picklistOnlyActivities, 'Other']
            : picklistOnlyActivities;

        // -------------------------------------------------------
        // INDUSTRY FOCUS
        // Same pattern as activities above.
        // -------------------------------------------------------
        const otherIndustryFocusArray = (cloned.otherIndustryFocus || '')
            .split(',').map(s => s.trim()).filter(s => s.length > 0);

        const picklistOnlyIndustryFocus = (cloned.industryFocus || [])
            .filter(s => !otherIndustryFocusArray.includes(s.trim()));
        const hasOtherIndustryFocus = otherIndustryFocusArray.length > 0;
        this.showOtherIndustryFocus = hasOtherIndustryFocus;

        const finalIndustryFocus = hasOtherIndustryFocus && !picklistOnlyIndustryFocus.includes('Other')
            ? [...picklistOnlyIndustryFocus, 'Other']
            : picklistOnlyIndustryFocus;

        const otherDomainArray = (cloned.otherDomain || '')
            .split(',').map(s => s.trim()).filter(s => s.length > 0);
        const picklistOnlyDomain = (cloned.domain || [])
            .filter(s => !otherDomainArray.includes(s.trim()));
        const hasOtherDomain = otherDomainArray.length > 0;
        this.showOtherDomain = hasOtherDomain;
        const finalDomain = hasOtherDomain && !picklistOnlyDomain.includes('Other')
            ? [...picklistOnlyDomain, 'Other']
            : picklistOnlyDomain;

        // -------------------------------------------------------
        // Set formData
        // -------------------------------------------------------
        this.formData = {
            ...cloned,
            revenueGenerating: Boolean(cloned.revenueGenerating),
            hasIP: Boolean(cloned.hasIP),
            countries: Array.isArray(cloned.countries) ? [...cloned.countries] : [],
            activities: finalActivities,
            industryFocus: finalIndustryFocus,
            domain: finalDomain
        };

        if (Array.isArray(this.formData.countries) && this.formData.countries.length && this.countryOptions?.length) {
            this.formData = {
                ...this.formData,
                countries: this.formData.countries
                    .map(c => this.getCountryLabel(c))
                    .filter(Boolean)
            };
        }

        this.isDialogOpen = true;
        document.body.style.overflow = 'hidden';
        const [sdg, typeOfActivities, industries, teamSize, feeStructure, modeOfComm] = await Promise.all([
            getSDGAlignment(),
            getTypeOfActiivty(),
            getIndustryFocus(),
            getTeamSize(),
            getFeeStructure(),
            getModeOfCommunication()
        ]);

        this.sdgOptions = createOptions(sdg.data);
        this.activitiesList = createOptions(typeOfActivities.data);
        this.industryOptions = createOptions(industries.data);
        this.teamSizeOptions = createOptions(teamSize.data);
        this.feeTypeOptions = createOptions(feeStructure.data);
        this.communitcationModeOptions = createOptions(modeOfComm.data);
    }

    closeDialog() {
        this.isDialogOpen = false;
        this.showOtherActivities = false;
        this.showOtherDomain = false;
        this.showOtherIndustryFocus = false;
        document.body.style.overflow = '';
    }

    cancelDialog() {
        this.closeDialog();
    }

    // -----------------------------
    // Input handlers
    // -----------------------------
    handleInputChange(event) {
        event.stopPropagation();
        const field = event.detail.field;
        const value = event.detail.value;

        if (event.detail.type === 'file') {
            const file = event.detail.value;
            const elementName = event.detail.field;
            const fileName = file.name;
            const contentVersionId = file.contentVersionId;
            this.formData = { ...this.formData, [elementName]: { fileName: fileName, contentVersionId: contentVersionId } };
        } else {
            this.formData = { ...this.formData, [field]: value };
        }
    }

    handleSelect(event) {
        event.stopPropagation();
        const { field, value } = event.detail;

        let cleanValue = Array.isArray(value) ? [...value] : value;

        if (Array.isArray(cleanValue)) {
            cleanValue = [...new Set(cleanValue.map(v => (v || '').trim()).filter(Boolean))];
        }
        if (field === 'domain') {
            if (cleanValue.includes('Other')) {
                this.showOtherDomain = true;
                this.formData = { ...this.formData, [field]: cleanValue };
            } else {
                this.showOtherDomain = false;
                this.formData = { ...this.formData, [field]: cleanValue, otherDomain: '' };
            }
            return;
        }

        if (field === 'activities') {
            if (cleanValue.includes('Other')) {
                this.showOtherActivities = true;
                this.formData = { ...this.formData, [field]: cleanValue };
            } else {
                this.showOtherActivities = false;
                this.formData = { ...this.formData, [field]: cleanValue, otherActivities: '' };
            }
            return;
        }

        if (field === 'industryFocus') {
            if (cleanValue.includes('Other')) {
                this.showOtherIndustryFocus = true;
                this.formData = { ...this.formData, [field]: cleanValue };
            } else {
                this.showOtherIndustryFocus = false;
                this.formData = { ...this.formData, [field]: cleanValue, otherIndustryFocus: '' };
            }
            return;
        }

        this.formData = { ...this.formData, [field]: cleanValue };
    }

    close() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    prepareFileWrapper(fileData) {
        if (fileData && fileData.contentVersionId) return fileData;
        if (typeof fileData === 'string' && fileData.startsWith('http')) return null;
        return null;
    }

    normalizeFormData() {
        const countriesAsLabels = (this.formData.countries || [])
            .map(c => this.getCountryLabel(c))
            .filter(Boolean);
        return {
            id: this.formData.id || null,
            description: this.formData.description || '',
            problemStatement: this.formData.problemStatement || '',
            proposedSolution: this.formData.proposedSolution || '',
            mission: this.formData.mission || '',
            vision: this.formData.vision || '',
            uvp: this.formData.uvp || '',
            stageOfStartup: this.formData.stageOfStartup || null,
            stageOfProduct: this.formData.stageOfProduct || null,
            primaryUsers: this.formData.primaryUsers || '',
            revenueGenerating: Boolean(this.formData.revenueGenerating),
            hasIP: Boolean(this.formData.hasIP),
            oneLinerPitch: this.formData.oneLinerPitch || null,
            socialMedia: this.formData.socialMedia || null,
            referral: this.formData.referral || null,
            licenseToOperate: this.formData.licenseToOperate || null,
            companyStructure: this.formData.companyStructure || null,
            gstNumber: this.formData.gstNumber || null,
            ipCertificate: this.prepareFileWrapper(this.formData.ipCertificate),
            pitchDeck: this.prepareFileWrapper(this.formData.pitchDeck),
            businessPlan: this.prepareFileWrapper(this.formData.businessPlan),
            executiveSummary: this.prepareFileWrapper(this.formData.executiveSummary),
            poicyDocuments: this.prepareFileWrapper(this.formData.poicyDocuments),
            caseStudies: this.prepareFileWrapper(this.formData.caseStudies),
            licenses: this.prepareFileWrapper(this.formData.licenses),
            brochure: this.prepareFileWrapper(this.formData.brochure),
            confidentialityAgreement: this.prepareFileWrapper(this.formData.confidentialityAgreement),

            yearOfIncorporation: this.formData.yearOfIncorporation || null,

            // Multi-select fields
            domain: this.formData.domain ? this.formData.domain : [],
            otherDomain: this.formData.otherDomain ? this.formData.otherDomain.trim() : null,
            customerType: this.formData.customerType || [],
            sdg: this.formData.sdg ? this.formData.sdg : [],
            activities: this.formData.activities || [],
            otherActivities: this.formData.otherActivities ? this.formData.otherActivities.trim() : null,
            industryFocus: this.formData.industryFocus || [],
            otherIndustryFocus: this.formData.otherIndustryFocus ? this.formData.otherIndustryFocus.trim() : null,
            countries: countriesAsLabels,

            projectPeriod: this.formData.projectPeriod || null,
            responseTime: this.formData.responseTime || null,

            // Other fields
            ministry: this.formData.ministry || null,
            teamSize: this.formData.teamSize || null,
            feeStructure: this.formData.feeStructure || null,
            fee: this.formData.fee || 0,
            serviceOffering: this.formData.serviceOffering || null,
            communicationMode: this.formData.communicationMode || null,
            targetBeneficiaries: this.formData.targetBeneficiaries || null,

            accreditedStatus: this.formData.accreditedStatus || '',
            tangibleNetWork: this.formData.tangibleNetWork || false,
            investingEarlyStage: this.formData.investingEarlyStage || false,
            serialEntrepreneur: this.formData.serialEntrepreneur || false,
            seniorManagementRoles: this.formData.seniorManagementRoles || false,
        };
    }

    get formattedYearOfIncorporation() {
        if (!this.data.yearOfIncorporation) return '';
        const date = new Date(this.data.yearOfIncorporation);
        return new Intl.DateTimeFormat('en-US', {
            month: '2-digit',
            day: '2-digit',
            year: 'numeric'
        }).format(date);
    }

    get isSdgRequired() {
        return this.isFoundation || this.isEso || this.isCorporate;
    }
    get showDomainValues() {
        return (this.data.domain || []).filter(d => d !== 'Other');
    }

    get showActivitiesValues() {
        return (this.data.activities || []).filter(a => a !== 'Other');
    }

    get showIndustryFocusValues() {
        return (this.data.industryFocus || []).filter(i => i !== 'Other');
    }

    // -----------------------------
    // Save
    // -----------------------------
    async saveStartupInfo() {

        const validation = validateForm(
            this.formData,
            {
                required: ['description'],

                conditionalRequired: [
                    {
                        field: 'domain',
                        when: () => this.isDomain,
                        message: 'This field is required'
                    },
                    {
                        field: 'ipCertificate',
                        when: () => !this.disableIP,
                        message: 'This field is required if applied for IP'
                    },
                    {
                        field: 'problemStatement',
                        when: () => this.isStartup,
                        message: 'This field is required'
                    },
                    {
                        field: 'proposedSolution',
                        when: () => this.isStartup,
                        message: 'This field is required'
                    },
                    {
                        field: 'stageOfStartup',
                        when: () => this.isStartup,
                        message: 'This field is required'
                    },
                    {
                        field: 'stageOfProduct',
                        when: () => this.isStartup,
                        message: 'This field is required'
                    },
                    {
                        field: 'uvp',
                        when: () => this.isStartup,
                        message: 'This field is required'
                    },
                    {
                        field: 'activities',
                        when: () => this.isActivities,
                        message: 'This field is required'
                    },
                    {
                        field: 'sdg',
                        when: () => this.isSdgRequired,
                        message: 'This field is required'
                    },
                    {
                        field: 'countries',
                        when: () => this.isFoundation,
                        message: 'This field is required'
                    },
                    {
                        field: 'licenseToOperate',
                        when: () => this.isServiceProvider,
                        message: 'This field is required'
                    },
                    {
                        field: 'companyStructure',
                        when: () => this.isServiceProvider,
                        message: 'This field is required'
                    },
                    {
                        field: 'otherActivities',
                        when: () => this.showOtherActivities === true,
                        message: "This field is required when 'Other' is selected in Type of Activities"
                    },
                    {
                        field: 'otherDomain',
                        when: () => this.showOtherDomain === true,
                        message: "This field is required when 'Other' is selected in Domain"
                    },
                    {
                        field: 'otherIndustryFocus',
                        when: () => this.showOtherIndustryFocus === true,
                        message: "This field is required when 'Other' is selected in Industry Focus"
                    }
                ],

                fieldValidators: {
                    description: { type: 'LONG_TEXT' },
                    problemStatement: { type: 'LONG_TEXT' },
                    proposedSolution: { type: 'LONG_TEXT' },
                    mission: { type: 'LONG_TEXT' },
                    vision: { type: 'LONG_TEXT' },
                    uvp: { type: 'LONG_TEXT' },
                    oneLinerPitch: { type: 'LONG_TEXT' },
                    socialMedia: { type: 'URL' },
                    primaryUsers: { type: 'TEXT' },
                    otherDomain: { type: 'LONG_TEXT' },
                    referral: { type: 'TEXT' },
                    targetBeneficiaries: { type: 'TEXT' },
                    ministry: { type: 'TEXT' },
                    serviceOffering: { type: 'TEXT' },
                    officeCity: { type: 'TEXT' },
                    officeStreet: { type: 'TEXT' },
                    officePincode: { type: 'TEXT' },
                    yearOfIncorporation: { type: 'DATE' },
                    fee: { type: 'NUMBER' },
                    feeStructure: { type: 'TEXT' },
                    projectPeriod: { type: 'TEXT' },
                    responseTime: { type: 'TEXT' },
                    gstNumber: { type: 'GST' },
                    otherActivities: { type: 'LONG_TEXT' },
                    otherIndustryFocus: { type: 'LONG_TEXT' },
                },

                fileValidators: [
                    { field: 'ipCertificate', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { field: 'pitchDeck', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { field: 'businessPlan', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { field: 'executiveSummary', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { field: 'caseStudies', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { field: 'brochure', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { field: 'licenses', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { field: 'poicyDocuments', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] }
                ],
                startDateValidation: [{
                    field: 'yearOfIncorporation',
                    message: 'Year of incorporation cannot be in the future'
                }]
            },
            this.template
        );

        if (!validation.isValid) return;

        try {
            const payload = this.normalizeFormData();
            this.isLoading = true;

            const result = await updateOrgBasic({
                accountId: this.recordId,
                wrapper: payload
            });

            if (result.success) {

                await refreshApex(this.wiredOrgResults);
                this.closeDialog();
                showToast(this, { title: 'Success', message: 'Organization updated successfully', variant: 'success' });
            } else if (!result.success) {
                showToast(this, { title: 'error', message: result.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' });
        } finally {
            this.isLoading = false;
        }
    }
}