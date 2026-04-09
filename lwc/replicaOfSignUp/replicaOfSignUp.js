import { LightningElement, track, wire } from 'lwc';
import createAccountAndContact from '@salesforce/apex/ClimateRegistrationForm.createAccountAndContact';
import getDependentPicklistOptions from '@salesforce/apex/DependentPicklistController.getDependentPicklistOptions';
import getAllTimeZones from '@salesforce/apex/ClimateRegistrationForm.getAllTimeZones';
import getMemberType from '@salesforce/apex/LinkOrganizationController.getMemberType';
import {
    getObjectInfo,
    getPicklistValuesByRecordType
} from 'lightning/uiObjectInfoApi';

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
    get isBusiness() { return this.selectedRole === 'business'; }
    get modalHeading() { return this.isBusiness ? 'Business' : 'Individual Contributor'; }

    // ---- modal state
    @track showModal = false;
    @track showSuccess = false;
    handleRegister() { this.showModal = true; }

    closeModal = () => {
        // Force close any open Lightning combobox dropdowns
        const comboboxes = this.template.querySelectorAll('lightning-combobox');
        comboboxes.forEach(combo => {
            if (combo.shadowRoot) {
                const input = combo.shadowRoot.querySelector('input');
                if (input) input.blur();
            }
        });

        // Blur any active element
        const activeElement = this.template.activeElement;
        if (activeElement && typeof activeElement.blur === 'function') {
            activeElement.blur();
        }

        this.resetForm();
        this.showModal = false;
    };

    closeIfBackdrop = (evt) => {
        if (evt.target.classList.contains('backdrop')) {
            evt.stopPropagation();
            evt.preventDefault();
            this.closeModal();
        }
    };

    // CUSTOM TOAST STATE
    @track toast = {
        visible: false,
        title: '',
        message: '',
        variant: 'success',
        className: '',
        isSuccess: false,
        isError: false,
        isWarning: false,
        isInfo: false
    };
    _toastTimer;

    // ---- form model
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

    get showOtherDomainInput() {
        return this.form.domain3 && this.form.domain3.includes('Other');
    }

    get showAssociatedContactError() {
    return !!this.associatedContactError;
}

get showStateError() {
    return !!this.stateError;
}

    onMultiSelectChange(event) {
        const { name, value } = event.target;
        this.form = { ...this.form, [name]: value };
        
        if (name === 'domain3' && !value.includes('Other')) {
            this.form = { ...this.form, otherDomain: '' };
        }
    }

    // CUSTOM TOAST METHODS
    showToast(title, message, variant = 'success', duration = 3000) {
        if (this._toastTimer) {
            clearTimeout(this._toastTimer);
            this._toastTimer = null;
        }
        
        const baseClass = 'custom-toast';
        const variantClass = `toast-${variant}`;
        
        this.toast = {
            visible: true,
            title,
            message,
            variant,
            className: `${baseClass} ${variantClass}`,
            isSuccess: variant === 'success',
            isError: variant === 'error',
            isWarning: variant === 'warning',
            isInfo: variant === 'info'
        };
        
        this._toastTimer = setTimeout(() => {
            this.closeToast();
        }, duration);
    }

    closeToast() {
        this.toast = {
            ...this.toast,
            visible: false
        };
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
        const countryField = data.picklistFieldValues.MailingCountryCode;
        this.countryOptions = countryField.values.map(c => ({
            label: c.label,
            value: c.value
        }));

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
        const match = this.timeZoneOptions.find(opt => opt.value === normalized);
        if (match) {
            this.timeZone = match.value;
        }
    }

    handleTimeZoneChange(event) {
        this.timeZone = event.detail.value;
    }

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

    //  UPDATED TOAST HELPER METHODS
    extractErrorMessage(error) {
        if (!error) return 'Unknown error';
        if (Array.isArray(error.body)) return error.body.map(e => e.message).join(', ');
        if (error.body && error.body.message) return error.body.message;
        if (error.message) return error.message;
        if (typeof error === 'string') return error;
        return 'Unknown error';
    }

    showSuccessToast() {
        this.showToast(
            'Success',
            'Successfully Registered',
            'success',
            4000
        );
    }

    showInfoToast1() {
        this.showToast(
            'Submitted',
            'Your registration is under review. You currently have limited access. Once approved, you will receive full access and be notified by email',
            'info',
            6000
        );
    }

    showInfoToast2() {
        this.showToast(
            'Info',
            'This email is already registered. Please Log in to proceed',
            'info',
            4000
        );
    }

    showOrgExistsToast() {
    this.showToast(
        'Already Registered',
        'An organization with this name already exists. Please use a different name or log in.',
        'warning',
        5000
    );
}

    showErrorToast(error) {
        const message = this.extractErrorMessage(error) || 'Registration failed. Try again.';
        this.showToast(
            'Error',
            message,
            'error',
            5000
        );
    }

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
        this.timeZone ='';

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

        const forbiddenPattern =
            /(<|>|javascript:|onload|onerror|select\s|insert\s|update\s|delete\s|drop\s|union\s|--|\/\*|\*\/|'|";)/i;

        if (forbiddenPattern.test(value)) {
            error = 'Invalid characters detected in phone number';
        }

        value = value.replace(/[^+\d]/g, '');

        if (!error && value && !value.startsWith('+')) {
            error = 'Please include your country code';
        }

        if (value.indexOf('+') > 0) {
            value = value.replace(/\+/g, '');
        }

        if (!error && value && !/^\+\d{7,15}$/.test(value)) {
            error = 'Enter a valid international phone number (e.g. +14155552671)';
        }

        event.target.value = value;
        event.target.setCustomValidity(error);
        event.target.reportValidity();

        this.form = { ...this.form, phone: value };
    }

    hasSqlOrXss(value) {
        if (!value) return false;
        const pattern =
            /(<|>|script|javascript:|onload|onerror|select\s|insert\s|update\s|delete\s|drop\s|union\s|--|\/\*|\*\/|'|";)/i;
        return pattern.test(value);
    }
    handleBusiness() {
        this.selectedRole = 'business';

        // If "Individual" was selected before, clear it
        if (this.form.communityIdentity === 'Individual') {
            this.form = { ...this.form, communityIdentity: '', associatedContact: '' };
            this.associatedContact = [];
        }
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
        value = value.replace(/[^A-Za-z0-9-]/g, '');
        let error = '';

        if (value.startsWith('-') || value.endsWith('-')) {
            error = 'Hyphen (-) is allowed only in the middle of the postal code';
        }

        if ((value.match(/-/g) || []).length > 1) {
            error = 'Only one hyphen (-) is allowed in the postal code';
        }

        if (!error && value.length > 0 && value.length < 3) {
            error = 'Postal code must be at least 3 characters';
        }

        event.target.value = value;
        event.target.setCustomValidity(error);
        event.target.reportValidity();

        this.form = { ...this.form, mailingPostalCode: value };
    }

    submitForm() {
        const inputs = this.template.querySelectorAll(
            'lightning-input, lightning-combobox, lightning-dual-listbox, lightning-textarea,c-universal-picklist'
        );
        let allValid = true;

        inputs.forEach(cmp => {
            allValid = cmp.reportValidity() && allValid;
        });

        if (!allValid) {
    this.scrollToFirstError(); 
    return;
}

        const fn = (this.form.firstName || '').trim();
        const ln = (this.form.lastName || '').trim();
        const org = (this.form.orgName || '').trim();
        const email = (this.form.email || '').trim();
        const phone = (this.form.phone || '').trim();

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
                }else if (result === 'ORG_ALREADY_EXISTS') {  
        this.showOrgExistsToast();
        this.showModal = true;   
        return;} else if (result === 'NEED_TO_BE_APPROVED') {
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

    // LIFECYCLE HOOKS - iOS Fix
    connectedCallback() {
        this._outsideClickHandler = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this._outsideClickHandler);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this._outsideClickHandler);
    }

    // Handle clicks outside modal/dropdowns
    handleOutsideClick(event) {
        // If click is inside a combobox, do nothing
        if (event.target.closest('lightning-combobox')) {
            return;
        }

        // Force blur on all comboboxes (Safari fix)
        const combos = this.template.querySelectorAll('lightning-combobox');
        combos.forEach(cb => cb.blur());
    }

    handleCommunityChange(event) {
        this.form.communityIdentity = event.detail.value;
    }


scrollToFirstError() {
    setTimeout(() => {
        const modalBody = this.template.querySelector('.modal__body');
        if (!modalBody) return;

        let targetEl = null;

        const invalidNative = [...this.template.querySelectorAll(
            'lightning-input, lightning-combobox, lightning-dual-listbox'
        )].find(el => !el.checkValidity());

        if (invalidNative) {
            targetEl = invalidNative;
        } else {
            const picklistOrder = [
                { field: 'communityIdentity', value: this.form.communityIdentity },
                { field: 'associatedContact',  value: this.form.associatedContact },
                { field: 'mailingCountry',     value: this.form.mailingCountry },
                { field: 'mailingState',       value: this.form.mailingState },
                { field: 'timeZone',           value: this.timeZone }
            ];
            for (const item of picklistOrder) {
                if (!item.value) {
                    targetEl = this.template.querySelector(`[data-field="${item.field}"]`);
                    if (targetEl) break;
                }
            }
        }

        if (targetEl) {
            const modalRect = modalBody.getBoundingClientRect();
            const elRect = targetEl.getBoundingClientRect();
            const scrollOffset = elRect.top - modalRect.top + modalBody.scrollTop - 80;
            modalBody.scrollTo({ top: scrollOffset, behavior: 'smooth' });
        }
    }, 50);
}
handlePicklistToggle(event) {
        const picklistName = event.target.name;

        // Reset errors
        this.associatedContactError = '';
        this.stateError = '';

        if (picklistName === 'associatedContact' && !this.form.communityIdentity) {
            this.associatedContactError = 'Please select Community Identity first.';
            event.target.close();
            return;
        }

        if (picklistName === 'mailingState' && !this.form.mailingCountry) {
            this.stateError = 'Please select Country first.';
            event.target.close();
            return;
        }

        // Close others
        this.template.querySelectorAll('c-universal-picklist').forEach(p => {
            if (p !== event.target) p.close();
        });
    }

    handlePicklistChange(event) {
        const { name, value } = event.detail;

        // update form
        this.form = { ...this.form, [name]: value };

        // Community → Associated Contact
        if (name === 'communityIdentity') {
            this.communityIdentityError = '';
            this.form.associatedContact = '';
            this.associatedContact = [];

            if (value) {
                this.loadassociatedContactOptions(value);
            }
        }
        if (name === 'associatedContact') this.associatedContactErrorMsg = '';  // ✅
if (name === 'mailingCountry')    this.countryError = '';               // ✅
if (name === 'mailingState')      this.stateErrorMsg = '';              // ✅
if (name === 'timeZone') {
    this.timeZone = value;
    this.timeZoneError = '';
}  

        // Country → State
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

        //  Time Zone
        if (name === 'timeZone') {
            this.timeZone = value;
        }
    }
}