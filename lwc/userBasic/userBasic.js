import { LightningElement, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import ACCELERATION_OBJECT from '@salesforce/schema/Acceleration_programs__c';

import getUserBasic from '@salesforce/apex/UserBasicController.getUserBasic';
import getSkills from '@salesforce/apex/UserBasicController.getSkills';
import getDomain from '@salesforce/apex/UserBasicController.getDomain';
import getWorkType from '@salesforce/apex/UserBasicController.getWorkType';
import getCountryPick from '@salesforce/apex/UserBasicController.getCountryPick';
import getMemberType from '@salesforce/apex/LinkOrganizationController.getMemberType';
import saveOrUpdateUserBasic from '@salesforce/apex/UserBasicController.saveOrUpdateUserBasic';

import { showToast, validateDate, validateForm, createOptions } from 'c/utility';

export default class UserBasic extends LightningElement {
    userId = '';
    data = {
        contactName: "",
        domains: [],
        emailId: "",
        currentRole: "",
        description: "",
        currentCompany: "",
        designation: "",
        startDate: "",
        endDate: "",
        currentlyWorking: true,
        accountName: "",
        workplaceCity: "",
        workplaceState: "",
        workplaceCountry: "",
        workplaceStreet: "",
        workplacePostalCode: "",
        workingType: "",
        jobDescription: "",
        educationDetails: "",
        skills: [],
        otherSkills: "",
        hasSocial: false,
        socialMedia: "",
        howToReach: "",
        stakeholderContact: true,
        preferredContactMode: "",
        preferredContactLink: "",
        responseTime: "",
        investmentAppLink: "",
        pitchDeckFormat: "",
        businessModelPitch: "",
        oneLinePitch: "",
        referral: "",
        orgUrl: "",
        isInvestor: false,
        isStartup: false,
        isServiceProvider: false,
        isGovernmentAgency: false,
        isESO: false,
        isFoundation: false,
        isCorporate: false,
    };
    showOtherSkills = false;
    isSelf = false;
    formData = { ...this.data }

    skills = []
    workType = []
    domains = []
    country = []
    designation = []

    isLoading = false;
    isDialogLoading = false;

    isDialogOpen = false

    @wire(CurrentPageReference)
    pageReference(currentPageReference) {
        if (currentPageReference) {
            this.userId = currentPageReference.attributes.recordId;
        }
    }

    countryOptions = [];
    stateOptions = [];
    allStates = [];
    countryToStatesMap = {};
    isStateDisabled = true;

    @wire(getObjectInfo, { objectApiName: ACCELERATION_OBJECT })
    objectInfo;

    @wire(getPicklistValuesByRecordType, {
        objectApiName: ACCELERATION_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.processCountryStatePicklists(data);
        } else if (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    dataTemplate() {
        return {
            contactName: "",
            domains: [],
            emailId: "",
            currentRole: "",
            description: "",
            currentCompany: "",
            designation: "",
            startDate: "",
            endDate: "",
            currentlyWorking: true,
            accountName: "",
            workplaceCity: "",
            workplaceState: "",
            workplaceCountry: "",
            workplaceStreet: "",
            workplacePostalCode: "",
            workingType: "",
            jobDescription: "",
            educationDetails: "",
            skills: [],
            otherSkills: "",
            hasSocial: false,
            socialMedia: "",
            howToReach: "",
            stakeholderContact: true,
            preferredContactMode: "",
            preferredContactLink: "",
            responseTime: "",
            investmentAppLink: "",
            pitchDeckFormat: "",
            businessModelPitch: "",
            oneLinePitch: "",
            referral: "",
            orgUrl: "",
            isInvestor: false,
            isStartup: false,
            isServiceProvider: false,
            isGovernmentAgency: false,
            isESO: false,
            isFoundation: false,
            isCorporate: false
        };
    }

    processCountryStatePicklists(data) {
        const countryFieldInfo = data.picklistFieldValues.Geographic_Scope__CountryCode__s;

        this.countryOptions = countryFieldInfo.values.map(v => ({
            label: v.label,
            value: v.value
        }));

        const stateFieldInfo = data.picklistFieldValues.Geographic_Scope__StateCode__s;
        const controllerValues = stateFieldInfo.controllerValues;
        this.countryToStatesMap = {};

        stateFieldInfo.values.forEach(state => {
            if (state.validFor && Array.isArray(state.validFor)) {
                state.validFor.forEach(controllerIndex => {
                    const countryValue = Object.keys(controllerValues).find(
                        key => controllerValues[key] === controllerIndex
                    );

                    if (countryValue) {
                        if (!this.countryToStatesMap[countryValue]) {
                            this.countryToStatesMap[countryValue] = [];
                        }

                        this.countryToStatesMap[countryValue].push({
                            label: state.label,
                            value: state.value
                        });
                    }
                });
            }
        });
    }

    handleCountryChange(event) {
        const selectedCountry = event?.detail.value ? event.detail.value : this.formData.workplaceCountry;

        this.formData.workplaceCountry = selectedCountry;
        this.formData.workplaceState = event?.detail.value ? '' : this.formData.workplaceState;

        if (selectedCountry && this.countryToStatesMap[selectedCountry]) {
            this.stateOptions = this.countryToStatesMap[selectedCountry];
            this.isStateDisabled = false;
        } else {
            this.stateOptions = [];
            this.isStateDisabled = true;
        }

        this.formData = { ...this.formData };
    }

    wiredUserBasicResult;

    @wire(getUserBasic, { userId: '$userId' })
    wiredUserBasic(result) {
        this.wiredUserBasicResult = result;
        const { data, error } = result;
        if (data) {
            if (data.data != null && data.success) {
                this.data = data.data;
                this.isSelf = this.data.isSelf;
                if (data.otherSkills != null) {
                    this.showOtherSkills = true;
                }
            } else if (!data.success) {
                showToast(this, {title: 'Error', message: data.message, variant: 'error'});
            }
        } else if (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' })
        }
    }

    get isEndDateDisabled() {
        return this.formData.currentlyWorking === true;
    }

    setFieldError(fieldName, message) {
        const el = this.getInputElement(fieldName);
        if (el && el.setError) el.setError(message);
    }

    clearFieldError(fieldName) {
        const el = this.getInputElement(fieldName);
        if (el && el.clearError) el.clearError();
    }

    isFutureDate(dateStr) {
        if (!dateStr) return false;
        const selected = new Date(`${dateStr}T00:00:00`);
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        return selected.getTime() > today.getTime();
    }

    validateStartDateNotFuture() {
        const elements = this.template.querySelectorAll('c-input-wrapper');
        elements.forEach(el => {
            if (el.name === 'startDate' && el.clearError) {
                el.clearError();
            }
        });

        const start = this.formData.startDate;
        if (!start) return true;

        const selected = new Date(`${start}T00:00:00`);
        if (isNaN(selected.getTime())) return true;

        const today = new Date();
        today.setHours(0, 0, 0, 0);
        selected.setHours(0, 0, 0, 0);

        if (selected.getTime() > today.getTime()) {
            elements.forEach(el => {
                if (el.name === 'startDate' && el.setError) {
                    el.setError('Start Date cannot be in the future');
                }
            });
            return false;
        }

        return true;
    }

    get showSkillValues() {
        const otherSkillsArray = (this.data.otherSkills || '')
            .split(',')
            .map(s => s.trim())
            .filter(s => s.length > 0);

        const picklistSkills = (this.data.skills || []).filter(s => s !== 'Other');
        const combined = [...new Set([...picklistSkills, ...otherSkillsArray])];
        return combined;
    }

    get self() {
        return this.isSelf;
    }

    get domainRole() {
        return this.data.isInvestor || this.data.isStartup || this.data.isServiceProvider || this.data.isIndividual;
    }

    get socialMedia() {
        return this.data.isInvestor || this.data.isStartup || this.data.isServiceProvider || this.data.isGovernmentAgency || this.data.isESO || this.data.isFoundation || this.data.isIndividual;
    }

    get howToReach() {
        return this.data.isInvestor || this.data.isCorporate || this.data.isGovernmentAgency || this.data.isESO || this.data.isFoundation;
    }

    get preferredContactMode() {
        return this.data.isInvestor || this.data.isGovernmentAgency || this.data.isESO || this.data.isFoundation || this.data.isCorporate;
    }

    get expectedResponseTime() {
        return this.data.isInvestor || this.data.isGovernmentAgency || this.data.isESO || this.data.isFoundation || this.data.isCorporate;
    }

    get publicContactMode() {
        return this.data.isInvestor || this.data.isGovernmentAgency || this.data.isESO || this.data.isFoundation || this.data.isCorporate;
    }

    get applicationOfInvestment() {
        return this.data.isInvestor;
    }

    get pitchDeckFormat() {
        return this.data.isInvestor;
    }

    get businessModelPitch() {
        return this.data.isInvestor;
    }

    get oneLinePitch() {
        return this.data.isInvestor;
    }

    get isOrganization() {
        return this.data.orgUrl && this.data.orgUrl.length > 0;
    }

    get hasDomainExpertise() {
        return Array.isArray(this.data.domainExpertise) && this.data.domainExpertise.length > 0;
    }

    get hasSkills() {
        return Array.isArray(this.data.skills) && this.data.skills.length > 0;
    }

    get showActions() {
        return this.isSelf && this.data?.isApproved === true;
    }

    get editButtonLabel() {
        return this.isDialogLoading ? 'Loading...' : 'Edit User Basic';
    }

    shorten(url) {
        try {
            const u = new URL(url);
            return u.hostname + u.pathname.replace(/\/$/, '');
        } catch (e) {
            return url;
        }
    }

    closeDialog() {
        this.isDialogOpen = false;
        this.formData = this.dataTemplate();
    }
    async openDialog() {
        try {
            this.isLoading = true;

            const [skills, workType, domain, country, designation] = await Promise.all([
                getSkills(),
                getWorkType(),
                getDomain(),
                getCountryPick(),
                getMemberType()
            ]);
            this.skills = createOptions(skills.data);
            this.workType = createOptions(workType.data);
            this.domains = createOptions(domain.data);
            this.country = createOptions(country.data);
            this.designation = createOptions(designation.data);

            // Build formData after all options are ready
            console.log('this data otherskills ', JSON.stringify(this.data.otherSkills))
            const otherSkillsArray = (this.data.otherSkills || '')
                .split(',')
                .map(s => s.trim())
                .filter(s => s.length > 0);

            const picklistOnlySkills = (this.data.skills || [])
                .filter(s => !otherSkillsArray.includes(s));


            this.formData = {
                ...this.dataTemplate(),
                ...this.data,
                skills: picklistOnlySkills,
                investmentAppLink: { fileName: this.data.investmentAppLinkFileName || '', contentVersionId: '' },
                pitchDeckFormat: { fileName: this.data.pitchDeckFormatFileName || '', contentVersionId: '' }
            };

            if (this.formData.workplaceCountry.length != 0) {
                this.handleCountryChange();
            }

            this.isDialogOpen = true;

        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        } finally {
            this.isLoading = false;
        }
    }

    handleSelect(event) {
        const { field, value } = event.detail;
        if (field == 'skills' && value.includes('Other')) {
            this.showOtherSkills = true;
        } else if (field == 'skills' && !value.includes('Other')) {
            this.showOtherSkills = false;
            this.formData = { ...this.formData, otherSkills: "" }
        }
        this.formData = {
            ...this.formData,
            [field]: value
        };
    }

    async handleUnlockNewRoleFields(event) {
        await refreshApex(this.wiredUserBasicResult);
    }

    getInputElement(fieldName) {
        let element = this.template.querySelector(`c-input-wrapper[name=${fieldName}]`);
        if (!element) {
            element = this.template.querySelector(`c-textarea-wrapper[name="${fieldName}"]`);
        }
        return element;
    }

    handleInputChange(event) {
        const field = event.detail.field;

        if (event.detail.type != 'file') {
            const value = event.detail.value;
            this.formData = { ...this.formData, [field]: value };
            if (field === 'currentlyWorking' && value === true) {
                this.formData = { ...this.formData, endDate: '' };

                const elements = this.template.querySelectorAll('c-input-wrapper');
                elements.forEach(element => {
                    if (element.name === 'endDate' && element.clearError) {
                        element.clearError();
                    }
                });
            }

            if (field === 'startDate') {
                const ok = this.validateStartDateNotFuture();
                if (!ok) return;
            }

            if (field === 'startDate' || field === 'endDate') {
                const dateValidation = validateDate(
                    this.formData.startDate,
                    this.formData.endDate
                );

                if (dateValidation && !dateValidation.isValid) {
                    const elements = this.template.querySelectorAll('c-input-wrapper');
                    elements.forEach(element => {
                        if (element.name === 'endDate') {
                            element.setError(dateValidation.errorMessage);
                        }
                    });
                    return;
                } else {
                    const elements = this.template.querySelectorAll('c-input-wrapper');
                    elements.forEach(element => {
                        if (element.name === 'endDate' && element.clearError) {
                            element.clearError();
                        }
                    });
                }
            }

        } else {
            const file = event.detail.value;
            const elementName = event.detail.field;
            const fileName = file.name;
            const contentVersionId = file.contentVersionId;
            this.formData = { ...this.formData, [elementName]: { fileName: fileName, contentVersionId: contentVersionId } };
        }
    }

    cancleDialog() {
        const allInputs = this.template.querySelectorAll('c-input-wrapper, c-textarea-wrapper');
        allInputs.forEach(input => {
            if (input.clearError) {
                input.clearError();
            }
        });

        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    async saveUserBasic() {
        const validation = validateForm(
            this.formData,
            {
                required: [
                    'skills'
                ],

                conditionalRequired: [
                    {
                        field: 'currentCompany',
                        when: (data) => this.isOrganization === true,
                        message: 'Current Company is required'
                    },
                    {
                        field: 'designation',
                        when: (data) => this.isOrganization === true,
                        message: 'Designation is required'
                    },
                    {
                        field: 'jobDescription',
                        when: (data) => this.isOrganization === true,
                        message: 'Description About The Job is required'
                    },
                    {
                        field: 'preferredContactLink',
                        when: (data) =>
                            this.preferredContactMode === true &&
                            !!data.preferredContactMode,
                        message: 'Preferred contact link is required'
                    },
                    {
                        field: 'investmentAppLink',
                        type: 'file',
                        when: () => this.applicationOfInvestment === true,
                        message: 'Application of Investment file is required'
                    },
                    {
                        field: 'pitchDeckFormat',
                        type: 'file',
                        when: () => this.pitchDeckFormat === true,
                        message: 'Pitch Deck file is required'
                    },
                    {
                        field: 'businessModelPitch',
                        when: () => this.businessModelPitch === true,
                        message: 'Business Model Pitch is required'
                    },
                    {
                        field: 'oneLinePitch',
                        when: () => this.oneLinePitch === true,
                        message: 'One Line Pitch is required'
                    },
                    {
                        field: 'domains',
                        when: () => this.domainRole === true,
                        message: 'Domain selection is required'
                    },
                    {
                        field: 'otherSkills',
                        when: () => this.showOtherSkills === true,
                        message: 'This field is required when \'Other\' is selected in Skills'
                    }
                ],

                dateFields: [
                    {
                        errorField: 'endDate',
                        start: 'startDate',
                        end: 'endDate'
                    },
                ],
                startDateValidation: [
                    {
                        field: 'startDate',
                        message: 'StartDate cannot be in future'
                    },
                    {
                        field: 'endDate',
                        message: 'EndDate cannot be in future'
                    }
                ],

                fieldValidators: {
                    currentCompany: { type: 'TEXT' },
                    designation: { type: 'TEXT' },
                    workingType: { type: 'TEXT' },
                    startDate: { type: 'DATE' },
                    endDate: { type: 'DATE' },
                    educationDetails: { type: 'LONG_TEXT' },
                    jobDescription: { type: 'LONG_TEXT' },
                    howToReach: { type: 'TEXT' },
                    responseTime: { type: 'TEXT' },
                    workplaceCountry: { type: 'TEXT' },
                    workplaceState: { type: 'TEXT' },
                    workplaceCity: { type: 'TEXT' },
                    workplaceStreet: { type: 'TEXT' },
                    workplacePostalCode: { type: 'TEXT' },
                    preferredContactMode: { type: 'TEXT' },
                    preferredContactLink: { type: 'TEXT' },
                    businessModelPitch: { type: 'LONG_TEXT' },
                    oneLinePitch: { type: 'LONG_TEXT' },
                    socialMedia: { type: 'URL' },
                    referral: { type: 'TEXT' },
                    otherSkills: { type: 'LONG_TEXT' }
                },

                fileValidators: [
                    { investmentAppLink: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { pitchDeckFormat: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] }
                ]
            },
            this.template
        );

        if (!validation.isValid) {
            return;
        }

        const payload = {
            domains: this.formData.domains,
            jobDescription: this.formData.jobDescription,
            designation: this.formData.designation,
            currentlyWorking: this.formData.currentlyWorking,
            skills: this.formData.skills,
            otherSkills: this.formData.otherSkills ? this.formData.otherSkills.trim() : null,
            workplaceCity: this.formData.workplaceCity,
            workplaceState: this.formData.workplaceState,
            workplaceCountry: this.formData.workplaceCountry,
            workplaceStreet: this.formData.workplaceStreet,
            workplacePostalCode: this.formData.workplacePostalCode,
            workingType: this.formData.workingType,
            currentCompany: this.formData.currentCompany,
            startDate: this.formData.startDate,
            endDate: this.formData.endDate,
            educationDetails: this.formData.educationDetails,
            socialMedia: this.formData.socialMedia,
            stakeholderContact: this.formData.stakeholderContact,
            preferredContactMode: this.formData.preferredContactMode,
            responseTime: this.formData.responseTime,
            howToReach: this.formData.howToReach,
            referral: this.formData.referral,
            preferredContactLink: this.formData.preferredContactLink,
            pitchDeckFormat: this.formData.pitchDeckFormat || null,
            investmentAppLink: this.formData.investmentAppLink || null,
            oneLinePitch: this.formData.oneLinePitch || null,
            businessModelPitch: this.formData.businessModelPitch || null
        };

        try {
            this.isLoading = true;
            const userBasicId = await saveOrUpdateUserBasic({
                userId: this.userId,
                formData: payload
            });

            if (userBasicId.data) {
                this.cancleDialog();
                await refreshApex(this.wiredUserBasicResult);
                showToast(this, {
                    title: 'Success',
                    message: 'User Basic information saved successfully!',
                    variant: 'success'
                });
                this.formData = { ...this.data }
            }
        } catch (error) {
            showToast(this, {
                title: 'Error',
                message: error.body.message || 'Failed to save user basic information',
                variant: 'error'
            });
        } finally {
            this.isLoading = false;
        }
    }

    handleRegister() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: '/login/SelfRegister' }
        });
    }

    handleLogin() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: '/login' }
        });
    }
}