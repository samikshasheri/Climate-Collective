import { LightningElement, track, wire } from 'lwc';
import createAccountAndContact from '@salesforce/apex/ClimateRegistrationForm.createAccountAndContact';
import getDependentPicklistOptions from '@salesforce/apex/DependentPicklistController.getDependentPicklistOptions';
import getAllTimeZones from '@salesforce/apex/ClimateRegistrationForm.getAllTimeZones';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getMemberType from '@salesforce/apex/LinkOrganizationController.getMemberType';
import {
    getObjectInfo,
    getPicklistValuesByRecordType
} from 'lightning/uiObjectInfoApi';


import USER_OBJECT from '@salesforce/schema/User';

import TIMEZONE_FIELD from '@salesforce/schema/User.TimeZoneSidKey';
import CONTACT_OBJECT from '@salesforce/schema/Contact';
import { createOptions } from "c/utility";


export default class RegisterSelector extends LightningElement {
    // ---- option lists
    @track communityIdentity = [];
    @track associatedContact = [];
    @track domain3Options = [];

    @track timeZone = '';
    @track timeZoneOptions = [];
    @track associatedContactError = '';
    @track stateError = '';

    @track timeZoneError = '';
    @track communityIdentityError = '';
    @track associatedContactErrorMsg = '';
    @track countryError = '';
    @track stateErrorMsg = '';
    // ---- selection state
    @track selectedRole = 'individual';
    get individualClass() { return this.selectedRole === 'individual' ? 'role-btn selected' : 'role-btn'; }
    get businessClass() { return this.selectedRole === 'business' ? 'role-btn selected' : 'role-btn'; }
    handleIndividual() { this.selectedRole = 'individual'; }
    handleBusiness() {
        this.selectedRole = 'business';

        // If "Individual" was selected before, clear it
        if (this.form.communityIdentity === 'Individual') {
            this.form = { ...this.form, communityIdentity: '', associatedContact: '' };
            this.associatedContact = [];
        }
    }
    get isBusiness() { return this.selectedRole === 'business'; }
    get modalHeading() { return this.isBusiness ? 'Business' : 'Individual Contributor'; }

    // ---- modal + toast state
    @track showModal = false;
    @track showSuccess = false;
    handleRegister() { this.showModal = true; }
    closeModal = () => {
        this.resetForm();
        this.showModal = false;
    };
    closeIfBackdrop = (evt) => { if (evt.target.classList.contains('backdrop')) this.closeModal(); };

    // ---- form model (added address fields)
    @track countryOptions = [];
    @track stateOptions = [];
    @track countryToStatesMap = {};
    @track isStateDisabled = true;

    @track form = {
        firstName: '',
        lastName: '',
        orgName: '',
        email: '',
        otherDomain: '',
        phone: '',
        communityIdentity: '',
        associatedContact: '',
        domain3: [],
        mailingCountry: '',
        mailingState: '',
        mailingStreet: '',
        mailingCity: '',
        mailingPostalCode: '',
        linkedIn: '',
        socialMedia: '',
        desgination: ''
    };

    // Computed property to show/hide "Other" domain input
    get showOtherDomainInput() {
        return this.form.domain3 && this.form.domain3.includes('Other');
    }
    get communityIdentityFiltered() {
        const opts = this.communityIdentity || [];
        if (!this.isBusiness) return opts;

        return opts.filter(o => {
            const v = (o.value || '').trim().toLowerCase();
            const l = (o.label || '').trim().toLowerCase();
            return !(v === 'individual' || v === 'individuals' || l === 'individual' || l === 'individuals');
        });
    }
    handleComboFocus(event) {
        this.activeCombobox = event.target;
    }

    handleComboBlur() {
        this.activeCombobox = null;
    }


    connectedCallback() {
        this._outsideClickHandler = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this._outsideClickHandler);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this._outsideClickHandler);
    }

    handleOutsideClick(event) {
        if (event.target.closest('lightning-combobox')) {
            return;
        }
        const combos = this.template.querySelectorAll('lightning-combobox');
        combos.forEach(cb => cb.blur());
    }


    scrollToFirstError() {
        setTimeout(() => {
            const modalBody = this.template.querySelector('.modal__body');
            if (!modalBody) return;

            let targetEl = null;

            // 1. Check native inputs first (in DOM order)
            const invalidNative = [...this.template.querySelectorAll(
                'lightning-input, lightning-combobox, lightning-dual-listbox'
            )].find(el => !el.checkValidity());

            if (invalidNative) {
                targetEl = invalidNative;
            } else {
                // 2. Check picklists using data-field attribute
                const picklistOrder = [
                    { field: 'communityIdentity', value: this.form.communityIdentity },
                    { field: 'associatedContact', value: this.form.associatedContact },
                    { field: 'mailingCountry', value: this.form.mailingCountry },
                    { field: 'mailingState', value: this.form.mailingState },
                    { field: 'timeZone', value: this.timeZone }
                ];

                for (const item of picklistOrder) {
                    if (!item.value) {
                        //  data-field is NOT transformed by LWC — always works
                        targetEl = this.template.querySelector(
                            `[data-field="${item.field}"]`
                        );
                        if (targetEl) break;
                    }
                }
            }

            // 3. Scroll modal body to the target element
            if (targetEl) {
                const modalRect = modalBody.getBoundingClientRect();
                const elRect = targetEl.getBoundingClientRect();
                const scrollOffset = elRect.top - modalRect.top + modalBody.scrollTop - 80;
                modalBody.scrollTo({ top: scrollOffset, behavior: 'smooth' });
            }
        }, 50);
    }

    handleCommunityChange(event) {
        this.form.communityIdentity = event.detail.value;
    }

    handlePicklistChange(event) {
        const { name, value } = event.detail;

        // update form
        this.form = { ...this.form, [name]: value };

        //  Community → Associated Contact
        if (name === 'communityIdentity') {
            this.communityIdentityError = '';
            this.form.associatedContact = '';
            this.associatedContact = [];

            if (value) {
                this.loadassociatedContactOptions(value);
            }
        }
        if (name === 'associatedContact') this.associatedContactErrorMsg = '';  
        if (name === 'mailingCountry') this.countryError = '';             
        if (name === 'mailingState') this.stateErrorMsg = '';              
        if (name === 'timeZone') {
            this.timeZone = value;
            this.timeZoneError = '';
        }


        //  Country → State
        if (name === 'mailingCountry') {
            this.form.mailingState = '';

            if (this.countryToStatesMap[value]) {
                this.stateOptions = this.countryToStatesMap[value];
                this.isStateDisabled = false;
            } else {
                this.stateOptions = [];
                this.isStateDisabled = true;
            }
        }

        // Time Zone
        if (name === 'timeZone') {
            this.timeZone = value;
            this.timeZoneError = '';
        }
    }



    // ONLY ONE onMultiSelectChange handler - with "Other" logic
    onMultiSelectChange(event) {
        const { name, value } = event.target;
        this.form = { ...this.form, [name]: value };

        // Clear otherDomain if "Other" is deselected
        if (name === 'domain3' && !value.includes('Other')) {
            this.form = { ...this.form, otherDomain: '' };
        }
    }


    @wire(getAllTimeZones)
    wiredTimeZones({ data, error }) {
        if (data) {
            this.timeZoneOptions = data.map(tz => ({
                label: tz.label,
                value: tz.value
            }));
            this.timeZone = '';
        } else if (error) {

        }
    }
    @wire(getObjectInfo, { objectApiName: CONTACT_OBJECT })
    objectInfo;
    @wire(getPicklistValuesByRecordType, {
        objectApiName: CONTACT_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredAddressPicklists({ data, error }) {
        if (data) {
            this.processCountryStatePicklists(data);
        } else if (error) {
            this.showErrorToast(error);
        }
    }

    memberTypeOptions = [];
    @wire(getMemberType)
    wiredMemberType(result) {
        const { data, error } = result;

        try {
            if (data) {
                if(!data.data.success) {
                    showToast(this, { title: 'error', message: data.data.message, variant: 'error' })
                }
                this.memberTypeOptions = createOptions(data.data);
            } else if (error) {
                showToast(this, { title: 'error', message: error.body.message, variant: 'error' })
            }
        } catch (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' })
        }
    }

    processCountryStatePicklists(data) {

        // COUNTRY
        const countryField = data.picklistFieldValues.MailingCountryCode;
        this.countryOptions = countryField.values.map(c => ({
            label: c.label,
            value: c.value
        }));

        // STATE
        const stateField = data.picklistFieldValues.MailingStateCode;
        const controllerValues = stateField.controllerValues;

        this.countryToStatesMap = {};

        stateField.values.forEach(state => {
            state.validFor.forEach(countryIndex => {
                Object.entries(controllerValues).forEach(
                    ([countryCode, index]) => {
                        if (index === countryIndex) {
                            if (!this.countryToStatesMap[countryCode]) {
                                this.countryToStatesMap[countryCode] = [];
                            }
                            this.countryToStatesMap[countryCode].push({
                                label: state.label,
                                value: state.value
                            });
                        }
                    }
                );
            });
        });
    }
    // ========= CONTROLLING PICKLIST (Community_Identity__c) =========
    @wire(getDependentPicklistOptions, {
        objName: 'Contact',
        dependentFieldApi: 'Community_Identity__c',
        selectedControlling: ''
    })
    wiredCommunity({ data, error }) {
        try {
            if (data) {
                this.communityIdentity = data.map(v => ({ label: v, value: v }));
            } else if (error) {
                this.showErrorToast(error);
            }
        } catch (e) {
            this.showErrorToast(e);
        }
    }

    // ========= ROLE.Domain_3__c (multi picklist) =========
    @wire(getDependentPicklistOptions, {
        objName: 'Role__c',
        dependentFieldApi: 'Domain_3__c',
        selectedControlling: ''
    })
    wiredDomain3({ data, error }) {
        try {
            if (data) {
                this.domain3Options = data.map(v => ({ label: v, value: v }));
            } else if (error) {
                this.showErrorToast(error);
            }
        } catch (e) {
            this.showErrorToast(e);
        }
    }

    // ========= DEPENDENT PICKLIST (Associated_Contact__c) =========
    async loadassociatedContactOptions(controllerLabelOrValue) {
        try {
            this.form = { ...this.form, associatedContact: '' };
            this.associatedContact = [];

            if (!controllerLabelOrValue) return;

            const dep = await getDependentPicklistOptions({
                objName: 'Contact',
                dependentFieldApi: 'Associated_Contact__c',
                selectedControlling: controllerLabelOrValue
            });

            this.associatedContact = (dep || []).map(v => ({ label: v, value: v }));
        } catch (e) {
            this.showErrorToast(e);
        }
    }

    setDefaultTimeZone() {
        const browserTz = Intl.DateTimeFormat().resolvedOptions().timeZone;

        const aliasMap = {
            'Asia/Calcutta': 'Asia/Kolkata'
        };

        const normalized = aliasMap[browserTz] || browserTz;

        const match = this.timeZoneOptions.find(
            opt => opt.value === normalized
        );

        if (match) {
            this.timeZone = match.value;
        }
    }

    //  Handle timezone change
    handleTimeZoneChange(event) {
        this.timeZone = event.detail.value;
    }
    // ========= INPUT HANDLERS =========
    onInput(event) {
        const { name, value } = event.target;
        this.form = { ...this.form, [name]: value };
        if (name === 'mailingCountry') {
            this.form.mailingState = '';

            if (this.countryToStatesMap[value]) {
                this.stateOptions = this.countryToStatesMap[value];
                this.isStateDisabled = false;
            } else {
                this.stateOptions = [];
                this.isStateDisabled = true;
            }
        }

        if (name === 'communityIdentity') {
            this.loadassociatedContactOptions(value);
        }
    }
    handleFocus(event) { event.target.classList.add('focus'); }
    handleBlur(event) { event.target.classList.remove('focus'); }

    // ========= TOAST/ERROR HELPERS =========
    extractErrorMessage(error) {
        if (!error) return 'Unknown error';
        if (Array.isArray(error.body)) return error.body.map(e => e.message).join(', ');
        if (error.body && error.body.message) return error.body.message;
        if (error.message) return error.message;
        if (typeof error === 'string') return error;
        return 'Unknown error';
    }
    showSuccessToast() {
        this.dispatchEvent(new ShowToastEvent({
            title: 'Success',
            message: 'Successfully Registered',
            variant: 'success',
            mode: 'dismissable'
        }));
    }
    showInfoToast1() {
        this.dispatchEvent(new ShowToastEvent({
            title: 'Submitted',
            message: 'Your registration is under review. You currently have limited access. Once approved, you will receive full access and be notified by email',
            variant: 'info',
            mode: 'dismissable'
        }));
    }
    showInfoToast2() {
        this.dispatchEvent(new ShowToastEvent({
            title: 'Info',
            message: 'This email is already registered. Please Log in to proceed',
            variant: 'info',
            mode: 'dismissable'
        }));
    }
    showErrorToast(error) {
        const message = this.extractErrorMessage(error) || 'Registration failed. Try again.';
        this.dispatchEvent(new ShowToastEvent({
            title: 'Error',
            message,
            variant: 'error',
            mode: 'dismissable'
        }));
    }
    showOrgExistsToast() {
        this.dispatchEvent(new ShowToastEvent({
            title: 'Already Registered',
            message: 'An organization with this name already exists. Please use a different name or log in.',
            variant: 'warning',
            mode: 'dismissable'
        }));
    }
    // ========= RESET & SUBMIT =========
    resetForm() {
        this.form = {
            firstName: '',
            lastName: '',
            orgName: '',
            email: '',
            phone: '',
            communityIdentity: '',
            associatedContact: '',
            domain3: [],
            otherDomain: '',
            mailingCountry: '',
            mailingState: '',
            mailingStreet: '',
            mailingCity: '',
            mailingPostalCode: ''
        };

        this.stateOptions = [];
        this.isStateDisabled = true;
        this.associatedContact = [];
        this.timeZone = '';
        this.communityIdentityError = '';
        this.associatedContactErrorMsg = '';
        this.associatedContactError = '';
        this.countryError = '';
        this.stateErrorMsg = '';
        this.stateError = '';
        this.timeZoneError = '';

        [...this.template.querySelectorAll('lightning-input')].forEach(i => {
            i.value = '';
            i.setCustomValidity('');
            i.reportValidity();
        });
        [...this.template.querySelectorAll('lightning-textarea')].forEach(t => { t.value = ''; });
        [...this.template.querySelectorAll('lightning-combobox')].forEach(c => { c.value = ''; });
        [...this.template.querySelectorAll('lightning-dual-listbox')].forEach(d => { d.value = []; });
    }

    handlePhoneChange(event) {
        let value = (event.target.value || '').trim();
        let error = '';

        //  Block SQL / XSS explicitly
        const forbiddenPattern =
            /(<|>|javascript:|onload|onerror|select\s|insert\s|update\s|delete\s|drop\s|union\s|--|\/\*|\*\/|'|";)/i;

        if (forbiddenPattern.test(value)) {
            error = 'Invalid characters detected in phone number';
        }

        //  Allow only + and digits
        value = value.replace(/[^+\d]/g, '');


        if (!error && value && !value.startsWith('+')) {
            error = 'Please include your country code';
        }

        // Allow only one leading +
        if (value.indexOf('+') > 0) {
            value = value.replace(/\+/g, '');
        }

        //  Global E.164 validation
        // + followed by 7–15 digits
        if (!error && value && !/^\+\d{7,15}$/.test(value)) {
            error = 'Enter a valid international phone number (e.g. +14155552671)';
        }

        event.target.value = value;
        event.target.setCustomValidity(error);
        event.target.reportValidity();

        this.form = { ...this.form, phone: value };
    }

    handlePicklistToggle(event) {
        const picklistName = event.target.name;

        // Reset errors
        this.associatedContactError = '';
        this.stateError = '';

        if (
            picklistName === 'associatedContact' &&
            !this.form.communityIdentity
        ) {
            this.associatedContactError =
                'Please select Community Identity first.';
            event.target.close();
            return;
        }

        if (
            picklistName === 'mailingState' &&
            !this.form.mailingCountry
        ) {
            this.stateError =
                'Please select Country first.';
            event.target.close();
            return;
        }

        // Close others
        this.template
            .querySelectorAll('c-universal-picklist')
            .forEach(p => {
                if (p !== event.target) {
                    p.close();
                }
            });
    }

    get showAssociatedContactError() {
        return !!this.associatedContactError;
    }

    get showStateError() {
        return !!this.stateError;
    }


    hasSqlOrXss(value) {
        if (!value) return false;

        const pattern =
            /(<|>|script|javascript:|onload|onerror|select\s|insert\s|update\s|delete\s|drop\s|union\s|--|\/\*|\*\/|'|";)/i;

        return pattern.test(value);
    }


    validateSafeText(event) {
        const { name, value } = event.target;
        let error = '';

        if (this.hasSqlOrXss(value)) {
            error = 'Invalid characters detected. SQL or scripts are not allowed.';
        }

        event.target.setCustomValidity(error);
        event.target.reportValidity();

        this.form = { ...this.form, [name]: value };
    }

    handleEmailChange(event) {
        const value = (event.target.value || '').trim();
        let error = '';

        // Explicit SQL / XSS block
        const forbiddenPattern =
            /(<|>|javascript:|onload|onerror|select\s|insert\s|update\s|delete\s|drop\s|union\s|--|\/\*|\*\/|'|";)/i;

        if (forbiddenPattern.test(value)) {
            error = 'Invalid characters detected in email address';
        }

        event.target.setCustomValidity(error);
        event.target.reportValidity();

        this.form = { ...this.form, email: value };
    }
    handleZipChange(event) {
        let value = event.target.value || '';

        //  Allow only letters, numbers and hyphen
        value = value.replace(/[^A-Za-z0-9-]/g, '');

        let error = '';

        // Prevent starting or ending with hyphen
        if (value.startsWith('-') || value.endsWith('-')) {
            error = 'Hyphen (-) is allowed only in the middle of the postal code';
        }

        // Prevent multiple hyphens
        if ((value.match(/-/g) || []).length > 1) {
            error = 'Only one hyphen (-) is allowed in the postal code';
        }

        // Minimum length check
        if (!error && value.length > 0 && value.length < 3) {
            error = 'Postal code must be at least 3 characters';
        }

        event.target.value = value;
        event.target.setCustomValidity(error);
        event.target.reportValidity();

        this.form = { ...this.form, mailingPostalCode: value };
    }
    submitForm() {
        // Validate inputs
        const inputs = this.template.querySelectorAll(
            'lightning-input, lightning-combobox, lightning-dual-listbox, lightning-textarea,c-universal-picklist'
        );
        let allValid = true;

        inputs.forEach(cmp => {
            allValid = cmp.reportValidity() && allValid;
        });

        const requiredPicklistFields = [
            { key: 'communityIdentity', label: 'Community Identity' },
            { key: 'associatedContact', label: 'Associated Contact' },
            { key: 'mailingCountry', label: 'Country' },
            { key: 'mailingState', label: 'State / Province' },
        ];

        if (!allValid) {
            this.scrollToFirstError();
            return;
        }

        const fn = (this.form.firstName || '').trim();
        const ln = (this.form.lastName || '').trim();
        const org = (this.form.orgName || '').trim();
        const email = (this.form.email || '').trim();
        const phone = (this.form.phone || '').trim();

        // address fields
        const mailingCountry = this.form.mailingCountry;
        const mailingState = this.form.mailingState;
        const mailingStreet = this.form.mailingStreet;
        const mailingCity = this.form.mailingCity;
        const mailingPostalCode = this.form.mailingPostalCode;

        const ci = (this.form.communityIdentity || '').trim();
        const mt = (this.form.associatedContact || '').trim();
        const d3 = this.form.domain3 || [];
        const otherDomain = (this.form.otherDomain || '').trim();

        let accountName = '';
        if (this.isBusiness) {
            accountName = org || `${fn} ${ln}`.trim() || 'Business Account';
        } else {
            accountName = 'Individual Account';
        }

        createAccountAndContact({
            accountName,
            firstName: fn ? fn : null,
            lastName: this.isBusiness ? accountName : ln,
            email,
            phone,
            communityIdentity: ci,
            associatedContact: mt,
            domain3Values: d3,
            otherDomainValue: otherDomain,
            mailingCountry,
            mailingState,
            mailingStreet,
            mailingCity,
            mailingPostalCode,
            timeZoneSidKey: this.timeZone
        })
            .then(result => {
                if (result === 'ALREADY_REGISTERED') {
                    this.showInfoToast2();
                    this.showModal = true;
                    return;
                } else if (result === 'ORG_ALREADY_EXISTS') {
                    this.showOrgExistsToast();
                    this.showModal = true;
                    return;
                } else if (result === 'NEED_TO_BE_APPROVED') {
                    this.showInfoToast1();
                    this.showModal = false;
                    this.resetForm();
                    return;
                } else {
                    this.showSuccessToast();
                    this.showModal = false;
                    this.resetForm();
                    return;
                }
            })
            .catch(error => {
                this.showErrorToast(error);
            });
    }
}