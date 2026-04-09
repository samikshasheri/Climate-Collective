import { LightningElement, api, wire } from 'lwc';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import ACCELERATION_OBJECT from '@salesforce/schema/Acceleration_programs__c';
import getPicklistValues from '@salesforce/apex/ProfileDetailsController.getPicklistValues';
import createActiveProgram from '@salesforce/apex/AccelerationProgramController.createActiveProgram';
import updateActiveProgram from '@salesforce/apex/AccelerationProgramController.updateActiveProgram';
import { showToast, validateForm } from 'c/utility';

export default class Eventform extends LightningElement {
    @api isModelOpen = false;

    _programToEdit = null;
    programTypeOptions = [];
    focusAreaOptions = [];
    countryOptions = [];
    stateOptions = [];
    allStates = [];
    countryToStatesMap = {};
    isStateDisabled = true;
    isEditMode = false;
    picklistsLoaded = false;
    formPopulated = false;

    formData = {
        name: '',
        programType: [],
        otherProgramType: '',
        focusArea: [],
        otherFocusArea: '',
        street: '',
        city: '',
        postalCode: '',
        country: '',
        state: '',
        description: '',
        benefits: '',
        structure: '',
        timeline: '',
        maxBeneficiaries: '',
        partners: '',
        applicationlink: '',
        eligibility: '',
        appProcess: '',
        selectionProcess: '',
        requiredDocs: '',
        lastDate: '',
        contactName: '',
        designation: '',
        email: '',
        linkedin: '',
        phone: '',
        socialMedia: '',
        logo: { fileName: '', contentVersionId: '' },
        brochure: { fileName: '', contentVersionId: '' },
        applicationTemplate: { fileName: '', contentVersionId: '' }
    };

    errors = {
        name: false,
        programType: false,
        otherProgramType: false,
        focusArea: false,
        otherFocusArea: false,
        geoScope: false,
        country: false,
        state: false,
        description: false,
        benefits: false,
        structure: false,
        timeline: false,
        maxBeneficiaries: false,
        partners: false,
        applicationlink: false,
        eligibility: false,
        appProcess: false,
        selectionProcess: false,
        requiredDocs: false,
        lastDate: false,
        contactName: false,
        designation: false,
        email: false,
        linkedin: false,
        phone: false,
        socialMedia: false
    };

    errorMessages = {
        name: '',
        programType: '',
        otherProgramType: '',
        focusArea: '',
        otherFocusArea: '',
        geoScope: '',
        country: '',
        state: '',
        description: '',
        benefits: '',
        structure: '',
        timeline: '',
        maxBeneficiaries: '',
        partners: '',
        applicationlink: '',
        eligibility: '',
        appProcess: '',
        selectionProcess: '',
        requiredDocs: '',
        lastDate: '',
        contactName: '',
        designation: '',
        email: '',
        linkedin: '',
        phone: '',
        socialMedia: ''
    };

    @api
    get programToEdit() {
        return this._programToEdit;
    }

    set programToEdit(value) {
        this._programToEdit = value;

        if (value) {
            this.isEditMode = true;
            this.formPopulated = false;

            if (Object.keys(this.countryToStatesMap).length > 0) {
                this.populateFormWithProgramData();

                if (value.Geographic_Scope__CountryCode__s) {
                    const country = value.Geographic_Scope__CountryCode__s;
                    this.stateOptions = this.countryToStatesMap[country] || [];
                    this.isStateDisabled = this.stateOptions.length === 0;
                }

                setTimeout(() => {
                    this.updateInputValues();
                }, 300);
            }
        } else {
            this.isEditMode = false;
        }
    }

    renderedCallback() {
        if (this.isEditMode && this._programToEdit && this.picklistsLoaded && !this.formPopulated) {
            setTimeout(() => {
                this.populateFormWithProgramData();
            }, 100);
        }

        if (this._pendingOtherFieldsUpdate) {
            const otherFocusInput = this.template.querySelector(
                'c-input-wrapper[name="otherFocusArea"]'
            );
            const otherProgramInput = this.template.querySelector(
                'c-input-wrapper[name="otherProgramType"]'
            );

            if (otherFocusInput && this.formData.otherFocusArea) {
                otherFocusInput.value = this.formData.otherFocusArea;
                this._pendingOtherFieldsUpdate = false;
            }
            if (otherProgramInput && this.formData.otherProgramType) {
                otherProgramInput.value = this.formData.otherProgramType;
                this._pendingOtherFieldsUpdate = false;
            }
        }
    }

    @api
    resetForm() {
        this.isEditMode = false;
        this._programToEdit = null;
        this.formPopulated = false;
        this.clearForm();
    }

    populateFormWithProgramData() {
        if (!this._programToEdit || this.formPopulated) {
            return;
        }
        const program = this._programToEdit;

        this.formData.name = program.Name || '';
        this.formData.programType = program.Program_Type__c ? program.Program_Type__c.split(';').map(v => v.trim()) : [];
        this.formData.otherProgramType = program.Other_Program_Type__c || '';
        this.formData.otherFocusArea = program.Other_Industry_Focus_Area__c || '';
        this.formData.focusArea = program.Industry_Focus_Area__c ? program.Industry_Focus_Area__c.split(';').map(v => v.trim()) : [];

        const countryCode = program.Geographic_Scope__CountryCode__s || '';
        const stateCode = program.Geographic_Scope__StateCode__s || '';
        this.formData.street = program.Geographic_Scope__Street__s || '';
        this.formData.city = program.Geographic_Scope__City__s || '';
        this.formData.postalCode = program.Geographic_Scope__PostalCode__s || '';
        this.formData.country = countryCode;

        if (countryCode && Object.keys(this.countryToStatesMap).length > 0) {
            this.stateOptions = this.countryToStatesMap[countryCode] || [];
            this.isStateDisabled = this.stateOptions.length === 0;
            this.formData.state = stateCode;
        } else {
            this.stateOptions = [];
            this.isStateDisabled = true;
            this.formData.state = '';
        }

        this.formData.description = program.Description_of_Program__c || '';
        this.formData.benefits = program.Program_benefits__c || '';
        this.formData.structure = program.Structure_of_Program__c || '';
        this.formData.timeline = program.Timeline_of_Program__c || '';
        this.formData.partners = program.Key_Partners__c || '';
        this.formData.eligibility = program.Eligibility_Criteria__c || '';
        this.formData.appProcess = program.Application_Process__c || '';
        this.formData.selectionProcess = program.Selection_Process__c || '';
        this.formData.requiredDocs = program.Required_Documents__c || '';
        this.formData.socialMedia = program.Social_Media_Links__c || '';
        this.formData.maxBeneficiaries = program.Max_no_of_Beneficiaries__c ? String(program.Max_no_of_Beneficiaries__c) : '';
        this.formData.applicationlink = program.Application_Link__c || '';
        this.formData.lastDate = program.Last_Date_To_Apply__c || '';
        this.formData.contactName = program.Primary_Contact_Person__c || '';
        this.formData.designation = program.Designation__c || '';
        this.formData.email = program.Email_ID__c || '';
        this.formData.linkedin = program.Linkedin_profile__c || '';
        this.formData.phone = program.Phone_no__c || '';

        this.formData.logo = { fileName: '', contentVersionId: '' };
        this.formData.brochure = { fileName: '', contentVersionId: '' };
        this.formData.applicationTemplate = { fileName: '', contentVersionId: '' };

        this.formPopulated = true;
        this.formData = { ...this.formData };

        setTimeout(() => {
            this.updateInputValues();
        }, 100);
    }

    updateInputValues() {
        const textInputs = this.template.querySelectorAll(
            'input[type="text"], input[type="email"], input[type="tel"], input[type="url"], input[type="number"], input[type="date"]'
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

            if (fieldName === 'country') {
                select.value = this.formData.country || '';
            } else if (fieldName === 'state') {
                const stateValue = this.formData.state || '';
                select.value = stateValue;
                if (select.value !== stateValue && stateValue) {
                    setTimeout(() => {
                        select.value = stateValue;
                    }, 50);
                }
            }
        });
    }

    @wire(getObjectInfo, { objectApiName: ACCELERATION_OBJECT })
    objectInfo;

    @wire(getPicklistValuesByRecordType, {
        objectApiName: ACCELERATION_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.processCountryStatePicklists(data);
            this.picklistsLoaded = true;
            if (this._programToEdit && this._programToEdit.Geographic_Scope__CountryCode__s) {
                const country = this._programToEdit.Geographic_Scope__CountryCode__s;

                this.stateOptions = this.countryToStatesMap[country] || [];
                this.isStateDisabled = this.stateOptions.length === 0;

                if (!this.formPopulated) {
                    this.populateFormWithProgramData();
                }

                setTimeout(() => {
                    this.updateInputValues();
                }, 300);
            }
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
        }
    }

    @wire(getPicklistValues, { objName: 'Acceleration_programs__c', fieldName: 'Industry_Focus_Area__c' })
    wiredFocusArea(result) {
        if (result.data) {
            this.focusAreaOptions = result.data.data;
        }
    }

    get programTypeOptionsFormatted() {
        return this.programTypeOptions.map((domain, index) => ({
            id: `programType-${index}`,
            label: domain,
            value: domain
        }));
    }

    get showOtherProgramType() {
        return this.formData.programType &&
            this.formData.programType.includes('Other');
    }

    get showOtherFocusArea() {
        return this.formData.focusArea &&
            this.formData.focusArea.some(v => v.toLowerCase() === 'other');
    }

    get FocusAreaOptionsFormatted() {
        return this.focusAreaOptions.map((domain, index) => ({
            id: `focusArea-${index}`,
            label: domain,
            value: domain
        }));
    }

    handleMultiSelectChange(event) {
        const field = event.detail.field;
        const value = event.detail.value;

        if (field === 'programType') {
            this.formData.programType = [...value];
            if (!value.some(v => v.toLowerCase() === 'others')) {
                this.formData.otherProgramType = '';
            }
        }

        if (field === 'focusArea') {
            this.formData.focusArea = [...value];
            if (!value.some(v => v.toLowerCase() === 'other')) {
                this.formData.otherFocusArea = '';
            }
        }

        this.formData = { ...this.formData };
    }

    handleCountryChange(event) {
        const selectedCountry = event.detail.value;
        this.formData.country = selectedCountry;
        this.formData.state = '';

        if (selectedCountry && this.countryToStatesMap[selectedCountry]) {
            this.stateOptions = this.countryToStatesMap[selectedCountry];
            this.isStateDisabled = false;
        } else {
            this.stateOptions = [];
            this.isStateDisabled = true;
        }

        this.formData = { ...this.formData };
    }

    handleStateChange(event) {
        const selectedState = event.detail ? event.detail.value : event.target.value;
        this.formData.state = selectedState;

        if (selectedState) {
            this.errors.state = false;
            this.errorMessages.state = '';
        }

        this.formData = { ...this.formData };
        this.errors = { ...this.errors };
        this.errorMessages = { ...this.errorMessages };
    }

    handleInputChange(event) {
        const field = event.detail.field;
        const value = event.target ? event.target.value : event.detail.value;
        this.formData = { ...this.formData, [field]: value };
    }

    handleFileChange(event) {
        const file = event.detail.value;
        const elementName = event.detail.field;
        const fileName = file.name;
        const contentVersionId = file.contentVersionId;
        this.formData = {
            ...this.formData,
            [elementName]: { fileName: fileName, contentVersionId: contentVersionId }
        };
    }

    validationForm() {
        const requiredFields = [
            'name', 'country', 'street', 'city', 'postalCode',
            'linkedin', 'description', 'applicationlink',
            'contactName', 'designation', 'email', 'state',
            'lastDate', 'focusArea', 'programType'
        ];

        if (this.showOtherProgramType) requiredFields.push('otherProgramType');
        if (this.showOtherFocusArea) requiredFields.push('otherFocusArea');

        const validation = validateForm(
            this.formData,
            {
                required: requiredFields,
                fieldValidators: {
                    city: { type: 'TEXT' },
                    postalCode: { type: 'TEXT' },
                    street: { type: 'TEXT' },
                    name: { type: 'TEXT' },
                    programType: { type: 'TEXT' },
                    focusArea: { type: 'TEXT' },
                    otherProgramType: { type: 'TEXT' },
                    otherFocusArea: { type: 'TEXT' },
                    lastDate: { type: 'DATE' },
                    benefits: { type: 'LONG_TEXT' },
                    structure: { type: 'LONG_TEXT' },
                    timeline: { type: 'LONG_TEXT' },
                    partners: { type: 'LONG_TEXT' },
                    eligibility: { type: 'LONG_TEXT' },
                    appProcess: { type: 'LONG_TEXT' },
                    selectionProcess: { type: 'LONG_TEXT' },
                    requiredDocs: { type: 'LONG_TEXT' },
                    maxBeneficiaries: { type: 'NUMBER' },
                    applicationlink: { type: 'URL' },
                    linkedin: { type: 'URL' },
                    socialMedia: { type: 'LONG_TEXT' },
                    email: { type: 'EMAIL' },
                    phone: { type: 'PHONE' },
                    contactName: { type: 'TEXT' },
                    designation: { type: 'TEXT' }
                },
                fileValidators: [
                    { field: 'logo', allowedExtensions: ['jpg', 'jpeg', 'png'] }
                ],
                lastDateValidation: [
                    {field: 'lastDate', lastDate: 'lastDate', message: 'Last Date to Apply cannot be in the past'}
                ]
            },
            this.template
        );

        return validation.isValid;
    }
                // dateFields: [
                //     {
                //         errorField: 'lastDate',
                //         start: new Date(),
                //         end: 'lastDate',
                //         message: 'Last Date to Apply cannot be in the past'
                //     }
                // ]

    get todayDate() { return new Date().toISOString().split('T')[0]; }
    get modalTitle() { return this.isEditMode ? 'Edit Program' : 'Add New Program'; }
    get submitButtonLabel() { return this.isEditMode ? 'Update' : 'Submit'; }

    clearForm() {
        this.formData = {
            name: '',
            programType: [],
            otherProgramType: '',
            otherFocusArea: '',
            focusArea: [],
            street: '',
            city: '',
            postalCode: '',
            country: '',
            state: '',
            description: '',
            logo: { fileName: '', contentVersionId: '' },
            brochure: { fileName: '', contentVersionId: '' },
            applicationTemplate: { fileName: '', contentVersionId: '' },
            benefits: '',
            structure: '',
            timeline: '',
            maxBeneficiaries: '',
            partners: '',
            applicationlink: '',
            eligibility: '',
            appProcess: '',
            selectionProcess: '',
            requiredDocs: '',
            lastDate: '',
            contactName: '',
            designation: '',
            email: '',
            linkedin: '',
            phone: '',
            socialMedia: ''
        };

        Object.keys(this.errors).forEach(key => {
            this.errors[key] = false;
            this.errorMessages[key] = '';
        });

        this.stateOptions = [];
        this.isStateDisabled = true;
        this.isEditMode = false;
        this._programToEdit = null;
        this.formPopulated = false;

        const inputs = this.template.querySelectorAll('input, textarea, select');
        inputs.forEach(input => { input.value = ''; });
    }

    async createActiveProgramhandle() {
        try {
            const isValid = this.validationForm();

            if (!isValid) {
                this.errors = { ...this.errors };
                this.errorMessages = { ...this.errorMessages };
                return;
            }

            const cleanedPhone = this.formData.phone
                ? this.formData.phone.replace(/[^0-9+\-\s()]/g, '')
                : '';

            const programData = {
                name: this.formData.name,
                programType: this.formData.programType.join(';'),
                focusArea: this.formData.focusArea.join(';'),
                otherFocusArea: this.formData.otherFocusArea || '',
                otherProgramType: this.formData.otherProgramType || '',
                geoStreet: this.formData.street || '',
                geoCity: this.formData.city || '',
                geoState: this.formData.state || '',
                geoPostalCode: this.formData.postalCode || '',
                geoCountry: this.formData.country || '',
                description: this.formData.description || '',
                benefits: this.formData.benefits || '',
                structure: this.formData.structure || '',
                timeline: this.formData.timeline || '',
                maxBeneficiaries: this.formData.maxBeneficiaries
                    ? Number(this.formData.maxBeneficiaries)
                    : null,
                partners: this.formData.partners || '',
                applicationlink: this.formData.applicationlink || '',
                eligibility: this.formData.eligibility || '',
                appProcess: this.formData.appProcess || '',
                selectionProcess: this.formData.selectionProcess || '',
                requiredDocs: this.formData.requiredDocs || '',
                lastDate: this.formData.lastDate || '',
                contactName: this.formData.contactName || '',
                designation: this.formData.designation || '',
                email: this.formData.email || '',
                linkedin: this.formData.linkedin || '',
                phone: cleanedPhone,
                socialMedia: this.formData.socialMedia || '',
                logocontentVersionId: this.formData.logo?.contentVersionId || '',
                logoFileName: this.formData.logo?.fileName || '',
                brochureContentVersionId: this.formData.brochure?.contentVersionId || '',
                brochureFileName: this.formData.brochure?.fileName || '',
                applicationContentVersionId: this.formData.applicationTemplate?.contentVersionId || '',
                applicationFileName: this.formData.applicationTemplate?.fileName || ''
            };

            if (this.isEditMode && this._programToEdit) {
                programData.programId = this._programToEdit.Id;
                await updateActiveProgram({ data: programData });
                this.displayToast('Success', 'Active Program has been updated successfully!', 'success');
                this.clearForm();

                const modal = this.template.querySelector('c-dialog');
                if (modal) modal.handleCloseClick();

                this.dispatchEvent(new CustomEvent('programupdated'));
            } else {
                const programId = await createActiveProgram({ data: programData });
                this.displayToast('Success', 'Active Program has been created successfully!', 'success');
                this.clearForm();

                const modal = this.template.querySelector('c-dialog');
                if (modal) modal.handleCloseClick();

                this.dispatchEvent(new CustomEvent('eventcreated', { detail: { programId } }));
            }
        } catch (error) {
            this.displayToast('Error', error.body ? error.body.message : error.message, 'error');
        }
    }

    cancel() {
        this.clearForm();
        const modal = this.template.querySelector('c-dialog');
        if (modal) modal.handleCloseClick();
    }

    closedialog() {
        this.clearForm();
        this.dispatchEvent(new CustomEvent('closeevent', { bubbles: true, composed: true }));
    }

    displayToast(title, message, variant) {
        showToast(this, {title: title, message: message, variant: variant});
    }
}