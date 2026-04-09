import { LightningElement, api, wire } from 'lwc';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import ACCELERATION_OBJECT from '@salesforce/schema/Acceleration_programs__c';
import getPicklistValues from '@salesforce/apex/ProfileDetailsController.getPicklistValues';
import createCollaboration from '@salesforce/apex/AccelerationProgramController.createCollaboration';
import updateCollaboration from '@salesforce/apex/AccelerationProgramController.updateCollaboration';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { validateForm } from 'c/utility';

export default class CollaborationForm extends LightningElement {
    @api isModelOpen = false;
    @api isEditMode = false;
    @api editingCollaborationId = null;

    programTypeOptions = [];
    eligiblePartnerOptions = [];
    collaborationTypeOptions = [];
    countryOptions = [];
    stateOptions = [];
    allStates = [];
    countryToStatesMap = {};
    isStateDisabled = true;
    _pendingOtherFieldsUpdate = false;
    _editingCollaborationData = null;
    isDataLoaded = false;

    formData = {
        programName: '',
        otherProgramType: '',
        programType: [],
        description: '',
        otherCollaborationType: '',
        objectives: '',
        scopeOfWork: '',
        eligiblePartnerTypes: '',
        expertiseNeeded: '',
        street: '',
        city: '',
        postalCode: '',
        geoCountry: '',
        geoState: '',
        prerequisites: '',
        collaborationType: [],
        contactPerson: '',
        designation: '',
        email: '',
        linkedin: '',
        phone: '',
        socialMedia: '',
        logo: { fileName: '', contentVersionId: '' },
        brochure: { fileName: '', contentVersionId: '' },
        application: { fileName: '', contentVersionId: '' }
    };

    errors = {
        programName: false,
        programType: false,
        otherProgramType: false,
        description: false,
        collaborationType: false,
        otherCollaborationType: false,
        objectives: false,
        scopeOfWork: false,
        eligiblePartnerTypes: false,
        expertiseNeeded: false,
        street: false,
        city: false,
        postalCode: false,
        geoCountry: false,
        geoState: false,
        prerequisites: false,
        contactPerson: false,
        designation: false,
        email: false,
        linkedin: false,
        phone: false,
        socialMedia: false
    };

    errorMessages = {
        programName: '',
        programType: '',
        otherProgramType: '',
        description: '',
        collaborationType: '',
        otherCollaborationType: '',
        objectives: '',
        scopeOfWork: '',
        eligiblePartnerTypes: '',
        expertiseNeeded: '',
        street: '',
        city: '',
        postalCode: '',
        geoCountry: '',
        geoState: '',
        prerequisites: '',
        contactPerson: '',
        designation: '',
        email: '',
        linkedin: '',
        phone: '',
        socialMedia: ''
    };

    // ========== PROGRAM TO EDIT SETTER/GETTER ==========

    @api
    set editingCollaborationData(value) {
        this._editingCollaborationData = value;

        if (value && this.isEditMode) {
            this.formData = {
                programName: value.programName || '',
                programType: value.programType
                    ? [...value.programType]
                    : value.Program_Type__c
                        ? value.Program_Type__c.split(';').map(v => v.trim())
                        : [],
                otherProgramType: value.otherProgramType || value.Other_Program_Type__c || '',
                description: value.description || '',
                objectives: value.objectives || '',
                scopeOfWork: value.scopeOfWork || '',
                eligiblePartnerTypes: value.eligiblePartnerTypes || '',
                expertiseNeeded: value.expertiseNeeded || '',
                street: value.street || value.geoScope?.street || '',
                city: value.city || value.geoScope?.city || '',
                postalCode: value.postalCode || value.geoScope?.postalCode || '',
                geoCountry: value.geoCountry || value.geoScope?.country || '',
                geoState: value.geoState || value.geoScope?.state || '',
                prerequisites: value.prerequisites || '',
                collaborationType: value.collaborationType
                    ? [...value.collaborationType]
                    : value.Collaboration_Type__c
                        ? value.Collaboration_Type__c.split(';').map(v => v.trim())
                        : [],
                otherCollaborationType: value.otherCollaborationType || value.Other_Collaboration_Type__c || '',
                contactPerson: value.contactPerson || '',
                designation: value.designation || '',
                email: value.email || '',
                linkedin: value.linkedin || '',
                phone: value.phone || '',
                socialMedia: value.socialMedia || '',
                logo: { fileName: '', contentVersionId: '' },
                brochure: { fileName: '', contentVersionId: '' },
                application: { fileName: '', contentVersionId: '' }
            };

            this._pendingOtherFieldsUpdate = true;

            if (this.formData.geoCountry && Object.keys(this.countryToStatesMap).length > 0) {
                this.stateOptions = this.countryToStatesMap[this.formData.geoCountry] || [];
                this.isStateDisabled = this.stateOptions.length === 0;
            }

            setTimeout(() => {
                this.updateInputValues();
            }, 200);
        }
    }

    get editingCollaborationData() {
        return this._editingCollaborationData;
    }

    // ========== LIFECYCLE HOOKS ==========

    renderedCallback() {
        if (this._pendingOtherFieldsUpdate) {
            const otherProgramInput = this.template.querySelector(
                'c-input-wrapper[name="otherProgramType"]'
            );
            const otherCollaborationInput = this.template.querySelector(
                'c-input-wrapper[name="otherCollaborationType"]'
            );

            if (otherProgramInput && this.formData.otherProgramType) {
                otherProgramInput.value = this.formData.otherProgramType;
                this._pendingOtherFieldsUpdate = false;
            }
            if (otherCollaborationInput && this.formData.otherCollaborationType) {
                otherCollaborationInput.value = this.formData.otherCollaborationType;
                this._pendingOtherFieldsUpdate = false;
            }
        }
    }

    // ========== GETTERS ==========

    get showOtherProgramType() {
        return this.formData.programType &&
            this.formData.programType.includes('Other');
    }

    get showOtherCollaborationType() {
        return this.formData.collaborationType &&
            this.formData.collaborationType.includes('Other');
    }

    get modalTitle() {
        return this.isEditMode ? 'Edit Collaboration' : 'Add New Collaboration';
    }

    get submitButtonLabel() {
        return this.isEditMode ? 'Update' : 'Submit';
    }

    // ========== UPDATE DOM INPUTS ==========

    updateInputValues() {
        const textInputs = this.template.querySelectorAll(
            'input[type="text"], input[type="email"], input[type="tel"], input[type="url"]'
        );
        textInputs.forEach(input => {
            const fieldName = input.dataset.id;
            if (fieldName && this.formData[fieldName] !== undefined) {
                input.value = this.formData[fieldName] || '';
            }
        });

        const textareas = this.template.querySelectorAll('textarea');
        textareas.forEach(textarea => {
            const fieldName = textarea.dataset.id;
            if (fieldName && this.formData[fieldName]) {
                textarea.value = this.formData[fieldName];
            }
        });

        const selects = this.template.querySelectorAll('select[data-id]');
        selects.forEach(select => {
            const fieldName = select.dataset.id;
            if (fieldName === 'geoCountry') {
                select.value = this.formData.geoCountry || '';
            } else if (fieldName === 'geoState') {
                const stateValue = this.formData.geoState || '';
                select.value = stateValue;
                if (select.value !== stateValue && stateValue) {
                    setTimeout(() => { select.value = stateValue; }, 50);
                }
            } else if (fieldName === 'eligiblePartnerTypes') {
                select.value = this.formData.eligiblePartnerTypes || '';
            }
        });
    }

    // ========== WIRE ADAPTERS ==========

    @wire(getObjectInfo, { objectApiName: ACCELERATION_OBJECT })
    objectInfo;

    @wire(getPicklistValuesByRecordType, {
        objectApiName: ACCELERATION_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.processCountryStatePicklists(data);
            this.isDataLoaded = true;

            if (this._editingCollaborationData && this.formData.geoCountry) {
                this.stateOptions = this.countryToStatesMap[this.formData.geoCountry] || [];
                this.isStateDisabled = this.stateOptions.length === 0;
                setTimeout(() => { this.updateInputValues(); }, 200);
            }
        } else if (error) {
        }
    }

    processCountryStatePicklists(data) {
        const countryFieldInfo = data.picklistFieldValues.Geographic_Scope__CountryCode__s;
        if (countryFieldInfo) {
            this.countryOptions = countryFieldInfo.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        }

        const stateFieldInfo = data.picklistFieldValues.Geographic_Scope__StateCode__s;
        if (stateFieldInfo) {
            this.allStates = stateFieldInfo.values;
            const countryControllerValues = stateFieldInfo.controllerValues;
            this.countryToStatesMap = {};

            this.allStates.forEach(state => {
                if (state.validFor && state.validFor.length > 0) {
                    state.validFor.forEach(countryIndex => {
                        Object.entries(countryControllerValues).forEach(([countryValue, index]) => {
                            if (index === countryIndex) {
                                if (!this.countryToStatesMap[countryValue]) {
                                    this.countryToStatesMap[countryValue] = [];
                                }
                                this.countryToStatesMap[countryValue].push({
                                    label: state.label,
                                    value: state.value
                                });
                            }
                        });
                    });
                }
            });
        }
    }

    @wire(getPicklistValues, { objName: 'Acceleration_programs__c', fieldName: 'Program_Type__c' })
    wiredProgramType(result) {
        if (result.data) {
            this.programTypeOptions = result.data.data;
        } else if (result.error) {
        }
    }

    @wire(getPicklistValues, { objName: 'Acceleration_programs__c', fieldName: 'Eligible_Partner_Types__c' })
    wiredEligiblePartner(result) {
        if (result.data) {
            this.eligiblePartnerOptions = result.data.data;
        } else if (result.error) {
        }
    }

    @wire(getPicklistValues, { objName: 'Acceleration_programs__c', fieldName: 'Collaboration_Type__c' })
    wiredCollaborationType(result) {
        if (result.data) {
            this.collaborationTypeOptions = result.data.data;
        } else if (result.error) {
        }
    }

    // ========== FORMATTED OPTIONS ==========

    get programTypeOptionsFormatted() {
        return this.programTypeOptions.map((domain, index) => ({
            id: `programType-${index}`,
            label: domain,
            value: domain
        }));
    }

    get CollaborationOptionsFormatted() {
        return this.collaborationTypeOptions.map((domain, index) => ({
            id: `collaborationType-${index}`,
            label: domain,
            value: domain
        }));
    }

    get eligiblePartnerOptionsFormatted() {
        return this.eligiblePartnerOptions.map((item, index) => ({
            id: `eligiblePartner-${index}`,
            label: item,
            value: item
        }));
    }

    // ========== EVENT HANDLERS ==========

    handleMultiSelectChange(event) {
        const field = event.detail.field;
        const value = event.detail.value;

        if (field === 'programType') {
            this.formData.programType = [...value];
            if (!value.includes('Other')) {
                this.formData.otherProgramType = '';
            }
        }

        if (field === 'collaborationType') {
            this.formData.collaborationType = [...value];
            if (!value.includes('Other')) {
                this.formData.otherCollaborationType = '';
            }
        }

        this.formData = { ...this.formData };
    }

    handleCountryChange(event) {
        const selectedCountry = event.detail.value;
        this.formData.geoCountry = selectedCountry;
        this.formData.geoState = '';
        this.stateOptions = this.countryToStatesMap[selectedCountry] || [];
        this.isStateDisabled = this.stateOptions.length === 0;
        this.formData = { ...this.formData };
    }

    handleStateChange(event) {
        const selectedState = event.detail ? event.detail.value : event.target.value;
        this.formData.geoState = selectedState;
        this.formData = { ...this.formData };
    }

    handleSelectChange(event) {
        const field = event.detail.field || event.detail.name;
        const value = event.detail.value;
        this.formData = { ...this.formData, [field]: value };
    }

    handleInputChange(event) {
        const field = event.detail.field;
        const value = event.detail.value;
        this.formData = { ...this.formData, [field]: value };
    }

    handleFileChange(event) {
        const files = event.detail.value;
        const elementName = event.detail.field;
        const file = Array.isArray(files) ? files[0] : files;
        if (!file) return;
        const fileName = file.name;
        const contentVersionId = file.contentVersionId;
        this.formData = {
            ...this.formData,
            [elementName]: { fileName, contentVersionId }
        };
    }

    // ========== VALIDATION ==========

    validationForm() {
        const requiredFields = [
            'programName', 'programType', 'description',
            'street', 'city', 'postalCode',
            'geoCountry', 'geoState',
            'eligiblePartnerTypes', 'collaborationType',
            'prerequisites', 'contactPerson', 'designation',
            'email', 'linkedin'
        ];

        if (this.showOtherProgramType) requiredFields.push('otherProgramType');
        if (this.showOtherCollaborationType) requiredFields.push('otherCollaborationType');

        const validation = validateForm(
            this.formData,
            {
                required: requiredFields,
                fieldValidators: {
                    programName: { type: 'TEXT' },
                    programType: { type: 'TEXT' },
                    otherProgramType: { type: 'TEXT' },
                    description: { type: 'LONG_TEXT' },
                    collaborationType: { type: 'TEXT' },
                    otherCollaborationType: { type: 'TEXT' },
                    objectives: { type: 'LONG_TEXT' },
                    scopeOfWork: { type: 'LONG_TEXT' },
                    eligiblePartnerTypes: { type: 'TEXT' },
                    expertiseNeeded: { type: 'LONG_TEXT' },
                    street: { type: 'TEXT' },
                    city: { type: 'TEXT' },
                    postalCode: { type: 'TEXT' },
                    geoCountry: { type: 'TEXT' },
                    geoState: { type: 'TEXT' },
                    prerequisites: { type: 'LONG_TEXT' },
                    contactPerson: { type: 'TEXT' },
                    designation: { type: 'TEXT' },
                    email: { type: 'EMAIL' },
                    linkedin: { type: 'URL' },
                    phone: { type: 'PHONE' },
                    socialMedia: { type: 'LONG_TEXT' }
                },
                fileValidators: [
                    { field: 'logo', allowedExtensions: ['jpg', 'jpeg', 'png'] },
                    { field: 'brochure', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] },
                    { field: 'application', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx'] }
                ]
            },
            this.template
        );

        return validation.isValid;
    }

    // ========== FORM ACTIONS ==========

    clearForm() {
        this.formData = {
            programName: '',
            programType: [],
            otherProgramType: '',
            description: '',
            otherCollaborationType: '',
            objectives: '',
            scopeOfWork: '',
            eligiblePartnerTypes: '',
            expertiseNeeded: '',
            street: '',
            city: '',
            postalCode: '',
            geoCountry: '',
            geoState: '',
            prerequisites: '',
            collaborationType: [],
            contactPerson: '',
            designation: '',
            email: '',
            linkedin: '',
            phone: '',
            socialMedia: '',
            logo: { fileName: '', contentVersionId: '' },
            brochure: { fileName: '', contentVersionId: '' },
            application: { fileName: '', contentVersionId: '' }
        };

        Object.keys(this.errors).forEach(key => {
            this.errors[key] = false;
            this.errorMessages[key] = '';
        });

        this.stateOptions = [];
        this.isStateDisabled = true;
        this._pendingOtherFieldsUpdate = false;

        const inputs = this.template.querySelectorAll('input, textarea, select');
        inputs.forEach(input => { input.value = ''; });
    }

    async createCollaboration() {
        try {
            const isValid = this.validationForm();

            if (!isValid) {
                setTimeout(() => {
                    const firstError = this.template.querySelector('.error-input');
                    if (firstError) {
                        firstError.scrollIntoView({ behavior: 'smooth', block: 'center' });
                    }
                }, 100);
                return;
            }

            const sharedParams = {
                programName: this.formData.programName,
                programType: this.formData.programType.join(';'),
                otherProgramType: this.formData.otherProgramType || '',
                otherCollaborationType: this.formData.otherCollaborationType || '',
                description: this.formData.description,
                objectives: this.formData.objectives || '',
                scopeOfWork: this.formData.scopeOfWork || '',
                eligiblePartnerTypes: this.formData.eligiblePartnerTypes,
                expertiseNeeded: this.formData.expertiseNeeded || '',
                geoStreet: this.formData.street || '',
                geoCity: this.formData.city || '',
                geoState: this.formData.geoState || '',
                geoPostalCode: this.formData.postalCode || '',
                geoCountry: this.formData.geoCountry || '',
                prerequisites: this.formData.prerequisites,
                collaborationType: this.formData.collaborationType.join(';'),
                contactPerson: this.formData.contactPerson,
                designation: this.formData.designation,
                email: this.formData.email,
                linkedin: this.formData.linkedin,
                phone: this.formData.phone || '',
                socialMedia: this.formData.socialMedia || '',
                logocontentversionId: this.formData.logo?.contentVersionId || '',
                logoFileName: this.formData.logo?.fileName || '',
                brochureContentVersionId: this.formData.brochure?.contentVersionId || '',
                brochureFileName: this.formData.brochure?.fileName || '',
                applicationContentVersionId: this.formData.application?.contentVersionId || '',
                applicationFileName: this.formData.application?.fileName || ''
            };

            let collaborationId;

            if (this.isEditMode && this.editingCollaborationId) {
                collaborationId = await updateCollaboration({
                    collaborationId: this.editingCollaborationId,
                    ...sharedParams
                });
                this.showToast('Success', 'Collaboration has been updated successfully!', 'success');
                this.dispatchEvent(new CustomEvent('collaborationupdated', { detail: { collaborationId } }));
            } else {
                collaborationId = await createCollaboration(sharedParams);
                this.showToast('Success', 'Collaboration has been created successfully!', 'success');
                this.dispatchEvent(new CustomEvent('collaborationcreated', { detail: { collaborationId } }));
            }

            this.clearForm();

            const modal = this.template.querySelector('c-dialog');
            if (modal) modal.handleCloseClick();

        } catch (error) {
            this.showToast('Error', error.body ? error.body.message : error.message, 'error');
        }
    }

    cancel() {
        this.clearForm();
        const modal = this.template.querySelector('c-dialog');
        if (modal) modal.handleCloseClick();
    }

    closeDialog() {
        this.clearForm();
        this.dispatchEvent(new CustomEvent('closecollaboration', { bubbles: true, composed: true }));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}