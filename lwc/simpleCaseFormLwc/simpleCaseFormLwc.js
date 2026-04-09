import { LightningElement, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord } from 'lightning/uiRecordApi';
import USER_ID from '@salesforce/user/Id';

import CASE_OBJECT from '@salesforce/schema/Case';
import { getObjectInfo, getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';

// User fields
import USER_EMAIL from '@salesforce/schema/User.Email';
import USER_PHONE from '@salesforce/schema/User.Phone';
import USER_CONTACTID from '@salesforce/schema/User.ContactId';

// Contact fields
import CONTACT_NAME from '@salesforce/schema/Contact.Name';
import CONTACT_EMAIL from '@salesforce/schema/Contact.Email';
import CONTACT_PHONE from '@salesforce/schema/Contact.Phone';

// Apex
import createCase from '@salesforce/apex/CaseController.createCase';
import getSupportCaseSettings from '@salesforce/apex/ClimateFooterController.getSupportCaseSettings';

export default class SimpleCaseFormLwc extends LightningElement {

    @track fullName = '';
    @track email = '';
    @track phone = '';
    @track caseType = '';
    @track subject = '';
    @track description = '';
    @track errors = {};
    @track isSessionExpired = false;
    @track sessionMessage = '';

    @track typeOptions = [];

    caseTypeKey = 0;
    descriptionKey = 0;

    initialFullName;
    initialEmail;
    initialPhone;

    contactId = null;
    isSubmitting = false;
    buttonLabel = 'Submit';

    supportEmail = '';
    supportPhone = '';

    get fullNameClass() {
        return `mosambi-input ${this.errors.fullName ? 'error-input' : ''}`;
    }

    get emailClass() {
        return `mosambi-input ${this.errors.email ? 'error-input' : ''}`;
    }

    get phoneClass() {
        return `mosambi-input ${this.errors.phone ? 'error-input' : ''}`;
    }

    get subjectClass() {
        return `mosambi-input ${this.errors.subject ? 'error-input' : ''}`;
    }

    get descriptionClass() {
        return `mosambi-textarea ${this.errors.description ? 'error-input' : ''}`;
    }

    get typeClass() {
        return `mosambi-select ${this.errors.caseType ? 'error-input' : ''}`;
    }

    get supportEmailHref() {
        return this.supportEmail ? `mailto:${this.supportEmail}` : 'javascript:void(0);';
    }

    isTypeOpen = false;

    get selectedTypeLabel() {
        const selected = this.typeOptions.find(o => o.value === this.caseType);
        return selected ? selected.label : 'Select a type';
    }

    get typeDropdownClass() {
        return `custom-dropdown ${this.errors.caseType ? 'error-input' : ''}`;
    }

    get typeValueClass() {
        return this.caseType ? 'dropdown-value' : 'dropdown-placeholder';
    }

    toggleTypeDropdown() {
        this.isTypeOpen = !this.isTypeOpen;
    }

    closeTypeDropdown() {
        this.isTypeOpen = false;
    }

    selectType(event) {
        this.caseType = event.currentTarget.dataset.value;
        delete this.errors.caseType;
        this.isTypeOpen = false;
    }

    connectedCallback() {
        this.handleOutsideClick = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this.handleOutsideClick);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this.handleOutsideClick);
    }

    handleOutsideClick(event) {
        if (!this.template.contains(event.target)) {
            this.isTypeOpen = false;
        }
    }

    stopPropagation(event) {
        event.stopPropagation();
    }

    handleDropdownClick(event) {
        event.stopPropagation();
        this.toggleTypeDropdown();
    }

    @wire(getSupportCaseSettings)
    wiredSupportCaseSettings({ data, error }) {
        if (data && data.success && data.data) {
            this.supportEmail = data.data.supportEmail || '';
            this.supportPhone = data.data.phoneNumber || '';
        } else if (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body?.message || error.message,
                    variant: 'error'
                })
            );
        }
    }

    /* ================= USER & CONTACT ================= */
    @wire(getRecord, { recordId: USER_ID, fields: [USER_CONTACTID, USER_EMAIL, USER_PHONE] })
    wiredUser({ data }) {
        if (data) {
            this.contactId = data.fields.ContactId?.value ?? null;

            this.email = data.fields.Email?.value ?? '';
            this.phone = data.fields.Phone?.value ?? '';

            this.initialEmail ??= this.email;
            this.initialPhone ??= this.phone;
        }
    }

    @wire(getRecord, { recordId: '$contactId', fields: [CONTACT_NAME, CONTACT_EMAIL, CONTACT_PHONE] })
    wiredContact({ data }) {
        if (data) {
            this.fullName = data.fields.Name?.value ?? this.fullName;

            this.initialFullName ??= this.fullName;
        }
    }

    /* ================= PICKLIST ================= */

    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseInfo;

    @wire(getPicklistValuesByRecordType, {
        objectApiName: CASE_OBJECT,
        recordTypeId: '$caseInfo.data.defaultRecordTypeId'
    })
    wiredPicklists({ data }) {
        if (data) {
            this.typeOptions = data.picklistFieldValues.Type.values.map(v => ({
                label: v.label,
                value: v.value
            }));
        }
    }

    redirectToLogin() {
        window.location.href = '/login';
    }

    get isGuestUser() {
        return !this.contactId;
    }

    get isFullNameReadOnly() {
        return !this.isGuestUser && !!this.initialFullName;
    }

    get isEmailReadOnly() {
        return !this.isGuestUser && !!this.initialEmail;
    }

    get isPhoneReadOnly() {
        return !this.isGuestUser && !!this.initialPhone;
    }

    handleTypeChange(event) {
        this.caseType = event.target.value;

        if (this.caseType) {
            delete this.errors.caseType;
        }
    }

    handleSubjectChange(event) {
        const value = event.target.value || '';

        if (this.hasSqlOrXss(value)) {
            this.errors.subject = 'Invalid characters detected';
        } else if (!value.trim()) {
            this.errors.subject = 'Subject is required';
        } else {
            delete this.errors.subject;
        }

        this.subject = value;
    }

    handleDescriptionChange(event) {
        const value = event.target.value || '';

        if (this.hasSqlOrXss(value)) {
            this.errors.description = 'Invalid characters detected';
        } else if (!value.trim()) {
            this.errors.description = 'Comment is required';
        } else {
            delete this.errors.description;
        }

        this.description = value;
    }

    /* ================= SECURITY ================= */

    containsScript(v) {
        return /(<script|javascript:|on\w+=|<iframe|<img|<svg)/i.test(v);
    }

    containsSql(v) {
        return /\b(select|insert|update|delete|drop|alter|truncate|union|exec)\b|(--|;|'|")/i.test(v);
    }

    isSafeInput(v) {
        return !this.containsScript(v) && !this.containsSql(v);
    }

    isValidEmail(v) {
        return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v);
    }

    isValidPhone(v) {
        return /^[0-9]{7,15}$/.test(v);
    }

    sanitize(v) {
        return v
            ?.replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;')
            .replace(/'/g, '&#39;');
    }

    /* ================= VALIDATION ================= */

    validateInputs() {
        this.errors = {};

        if (!this.fullName?.trim()) {
            this.errors.fullName = 'Full Name is required';
        } else if (this.hasSqlOrXss(this.fullName)) {
            this.errors.fullName = 'Invalid characters detected';
        } else if (!/^[A-Za-z ]+$/.test(this.fullName)) {
            this.errors.fullName = 'Only alphabets and spaces are allowed';
        }

        if (!this.email?.trim()) {
            this.errors.email = 'Email is required';
        } else if (!this.isValidEmail(this.email)) {
            this.errors.email = 'Enter a valid email address';
        }

        if (!this.phone?.trim()) {
            this.errors.phone = 'Phone number is required';
        }

        if (!this.caseType) {
            this.errors.caseType = 'Type is required';
        }

        if (!this.subject?.trim()) {
            this.errors.subject = 'Subject is required';
        } else if (this.hasSqlOrXss(this.subject)) {
            this.errors.subject = 'Invalid characters detected';
        }

        if (!this.description?.trim()) {
            this.errors.description = 'Comment is required';
        } else if (this.hasSqlOrXss(this.description)) {
            this.errors.description = 'Invalid characters detected';
        }

        return Object.keys(this.errors).length === 0;
    }

    hasSqlOrXss(value) {
        if (!value) return false;

        const pattern =
            /(<|>|script|javascript:|onload|onerror|select\s|insert\s|update\s|delete\s|drop\s|union\s|--|\/\*|\*\/|'|";)/i;

        return pattern.test(value);
    }

    handlePhoneChange(event) {
        let value = (event.target.value || '').trim();
        let error = '';

        if (this.hasSqlOrXss(value)) {
            error = 'Invalid characters detected in phone number';
        }

        value = value.replace(/[^+\d]/g, '');

        if (!error && value && !value.startsWith('+')) {
            error = 'Please include your country code (e.g. +91)';
        }

        if (value.indexOf('+') > 0) {
            value = value.replace(/\+/g, '');
        }

        if (!error && value && !/^\+\d{7,15}$/.test(value)) {
            error = 'Enter a valid international phone number (e.g. +14155552671)';
        }

        this.phone = value;

        if (error) {
            this.errors.phone = error;
        } else {
            delete this.errors.phone;
        }
    }

    handleFullNameChange(event) {
        let value = (event.target.value || '');

        value = value.replace(/\s+/g, ' ').trimStart();

        if (this.hasSqlOrXss(value)) {
            this.errors.fullName = 'Invalid characters detected';
            this.fullName = value;
            return;
        }

        if (value && !/^[A-Za-z ]+$/.test(value)) {
            this.errors.fullName = 'Only alphabets and spaces are allowed';
        } else if (!value.trim()) {
            this.errors.fullName = 'Full Name is required';
        } else {
            delete this.errors.fullName;
        }

        this.fullName = value;
    }

    isValidName(value) {
        return /^[A-Za-z ]+$/.test(value);
    }

    handleEmailChange(event) {
        const value = (event.target.value || '').trim();

        if (this.hasSqlOrXss(value)) {
            this.errors.email = 'Invalid characters detected';
            this.email = value;
            return;
        }

        if (value && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value)) {
            this.errors.email = 'Enter a valid email address';
        } else if (!value) {
            this.errors.email = 'Email is required';
        } else {
            delete this.errors.email;
        }

        this.email = value;
    }

    /* ================= SUBMIT ================= */

    handleSubmit() {
        if (this.isSubmitting) return;

        if (Object.keys(this.errors).length > 0) {
            requestAnimationFrame(() => {
                const firstError = this.template.querySelector('.error-text');
                firstError?.scrollIntoView({ behavior: 'smooth', block: 'center' });
            });
            return;
        }

        const isValid = this.validateInputs();
        if (!isValid) {
            requestAnimationFrame(() => {
                const firstError = this.template.querySelector('.error-text');
                firstError?.scrollIntoView({ behavior: 'smooth', block: 'center' });
            });
            return;
        }

        this.isSubmitting = true;
        this.buttonLabel = 'Submitting...';

        createCase({
            subject: this.sanitize(this.subject),
            description: this.sanitize(this.description),
            typeValue: this.caseType,
            suppliedName: this.sanitize(this.fullName),
            suppliedEmail: this.email,
            suppliedPhone: this.phone,
            contactId: this.contactId
        })
            .then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Case created successfully',
                        variant: 'success'
                    })
                );
                this.resetForm();
            })
            .catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error.body?.message || error.message,
                        variant: 'error'
                    })
                );
            })
            .finally(() => {
                this.isSubmitting = false;
                this.buttonLabel = 'Submit';
            });
    }

    resetForm() {
        this.subject = '';
        this.caseType = '';
        this.description = '';
        this.errors = {};

        const typeSelect = this.template.querySelector('select.mosambi-select');
        if (typeSelect) {
            typeSelect.value = '';
        }

        const descriptionField = this.template.querySelector('textarea.mosambi-textarea');
        if (descriptionField) {
            descriptionField.value = '';
        }

        if (this.isGuestUser) {
            this.fullName = '';
            this.email = '';
            this.phone = '';
        } else {
            this.fullName = this.initialFullName;
            this.email = this.initialEmail;
            this.phone = this.initialPhone;
        }
    }
}