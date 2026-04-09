import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import EVENTS_OBJECT from '@salesforce/schema/Mosambi_Events__c';
import getPicklistValues from '@salesforce/apex/ProfileDetailsController.getPicklistValues';
import createEvent from '@salesforce/apex/EventsController.createEvent';
import updateEvent from '@salesforce/apex/EventsController.updateEvent';
import getEventById from '@salesforce/apex/EventsController.getEventById';
import { validateForm, handleCountryChange } from 'c/utility';

// ─── Constants ───────────────────────────────────────────────────────────────

const EMPTY_FORM = {
    eventName: '',
    eventFormat: '',
    description: '',
    eventWebsite: '',
    registrationLink: '',
    organiserName: '',
    organiserType: '',
    eventPartners: '',
    partnerType: '',
    startDate: '',
    startTime: '',
    endDate: '',
    endTime: '',
    timezone: '',
    venue: { street: '', city: '', state: '', postalCode: '', country: '' },
    eventPlatform: false,
    eventLink: '',
    eventType: '',
    eventObjectives: '',
    targetAudience: '',
    eventTheme: '',
    eventDomains: [],
    eventSessions: [],
    currencytype: '',
    participationType: '',
    participationFee: '',
    profileImage: { fileName: '', contentVersionId: '' },
    bannerImage: { fileName: '', contentVersionId: '' }
};

const EMPTY_ERRORS = {
    eventLink: false,
    participationFee: false
};

const EMPTY_ERROR_MESSAGES = {
    eventLink: '',
    participationFee: ''
};

export default class MosambiEventForm extends LightningElement {

    isChanged = false;

    _isModelOpen = false;
    _recordId = null;

    eventFormatOptions = [];
    organiserTypeOptions = [];
    partnerTypeOptions = [];
    eventTypeOptions = [];
    eventDomainsOptions = [];
    eventSessionsOptions = [];
    participationTypeOptions = [];
    timezoneOptions = [];
    currencyOptions = [];
    venueCountryOptions = [];
    venueStateOptions = [];
    allVenueStates = [];
    venueCountryToStatesMap = {};
    isVenueStateDisabled = true;

    @track formData = { ...EMPTY_FORM, venue: { ...EMPTY_FORM.venue } };
    errors = { ...EMPTY_ERRORS };
    errorMessages = { ...EMPTY_ERROR_MESSAGES };

    isEditMode = false;
    isLoadingData = false;
    toastStylesLoaded = false;

    @wire(getObjectInfo, { objectApiName: EVENTS_OBJECT })
    objectInfo;

    @wire(getPicklistValuesByRecordType, {
        objectApiName: EVENTS_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this._processVenueCountryStatePicklists(data);
        } else if (error) {
        }
    }

    _processVenueCountryStatePicklists(data) {
        const countryInfo = data.picklistFieldValues.Venue__CountryCode__s;
        if (countryInfo) {
            this.venueCountryOptions = countryInfo.values.map(({ label, value }) => ({ label, value }));
        }

        const stateInfo = data.picklistFieldValues.Venue__StateCode__s;
        if (stateInfo) {
            this.allVenueStates = stateInfo.values;
            const controllerValues = stateInfo.controllerValues;
            const map = {};

            this.allVenueStates.forEach(state => {
                (state.validFor || []).forEach(countryIndex => {
                    Object.entries(controllerValues).forEach(([countryValue, index]) => {
                        if (index === countryIndex) {
                            if (!map[countryValue]) map[countryValue] = [];
                            map[countryValue].push({ label: state.label, value: state.value });
                        }
                    });
                });
            });

            this.venueCountryToStatesMap = map;
        }
    }

    // ─── Wire: Simple picklists ─────────────────────────────────────────────

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'Event_Format__c' })
    wiredEventFormat({ data }) { if (data) this.eventFormatOptions = data.data; }

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'Organiser_Type__c' })
    wiredOrganiserType({ data }) { if (data) this.organiserTypeOptions = data.data; }

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'Partner_Type__c' })
    wiredPartnerType({ data }) { if (data) this.partnerTypeOptions = data.data; }

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'Event_Type__c' })
    wiredEventType({ data }) { if (data) this.eventTypeOptions = data.data; }

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'Time_Zone__c' })
    wiredTimezone({ data }) { if (data) this.timezoneOptions = data.data; }

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'Event_Domains__c' })
    wiredEventDomains({ data }) { if (data) this.eventDomainsOptions = data.data; }

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'Event_Sessions__c' })
    wiredEventSessions({ data }) { if (data) this.eventSessionsOptions = data.data; }

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'CurrencyIsoCode' })
    wiredCurrency({ data }) { if (data) this.currencyOptions = data.data; }

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'Participation_Type__c' })
    wiredParticipationType({ data }) { if (data) this.participationTypeOptions = data.data; }

    // ─── Public API ─────────────────────────────────────────────────────────

    @api
    get recordId() { return this._recordId; }
    set recordId(value) {
        this._recordId = value;
        this.isEditMode = !!value;
        if (value) setTimeout(() => this.loadEventData(value), 200);
    }

    @api
    get isModelOpen() { return this._isModelOpen; }
    set isModelOpen(value) {
        this._isModelOpen = value;
        if (value && this._recordId) {
            setTimeout(() => this.loadEventData(this._recordId), 200);
        } else if (!value) {
            this.isEditMode = false;
        }
    }

    renderedCallback() {
        if (!this.toastStylesLoaded) {
            this._fixToastZIndex();
            this.toastStylesLoaded = true;
        }
    }

    _fixToastZIndex() {
        setTimeout(() => {
            const existing = document.getElementById('mobile-toast-fix');
            if (existing) existing.remove();

            const style = document.createElement('style');
            style.id = 'mobile-toast-fix';
            style.innerHTML = `
                .slds-notify-container, .slds-notify_container, .forceToastManager {
                    z-index: 999999 !important; position: fixed !important;
                    top: 0 !important; left: 0 !important; right: 0 !important;
                    padding-top: 14px !important;
                }
                .slds-notify, .slds-notify_toast, .slds-notify--toast, .slds-theme_alert-texture {
                    z-index: 999999 !important;
                }
                @supports (-webkit-touch-callout: none) { .slds-notify-container { padding-top: 12px !important; } }
                @media (max-width: 414px) { .slds-notify-container { padding-top: 10px !important; } }
            `;
            document.head.appendChild(style);
        }, 100);
    }

    loadEventData(eventId) {
        this.isLoadingData = true;
        getEventById({ eventId })
            .then(event => {
                this._populateFormWithEventData(event);
                this.isLoadingData = false;
            })
            .catch(error => {
                this._showToast('Error', 'Failed to load event data', 'error');
                this.isLoadingData = false;
            });
    }

    /**
     * Splits a Salesforce DateTime string (ISO format) into separate date (YYYY-MM-DD)
     * and time (HH:MM) strings for binding to the separate date/time input fields.
     */
    _splitDateTime(dateTimeString) {
        if (!dateTimeString) return { date: '', time: '' };
        const d = new Date(dateTimeString);
        const pad = n => String(n).padStart(2, '0');
        const date = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
        const time = `${pad(d.getHours())}:${pad(d.getMinutes())}`;
        return { date, time };
    }

    _populateFormWithEventData(event) {
        const eventDomains = event.Event_Domains__c
            ? event.Event_Domains__c.split(';').map(v => v.trim())
            : [];
        const eventSessions = event.Event_Sessions__c
            ? event.Event_Sessions__c.split(';').map(v => v.trim())
            : [];

        const country = event.Venue__CountryCode__s || '';
        if (country && this.venueCountryToStatesMap[country]) {
            this.venueStateOptions = this.venueCountryToStatesMap[country];
            this.isVenueStateDisabled = false;
        }

        // Split existing DateTime values into separate date and time parts
        const startParts = this._splitDateTime(event.Start_Date_and_Time__c);
        const endParts = this._splitDateTime(event.End_Date_and_Time__c);

        this.formData = {
            eventName: event.Name || '',
            eventFormat: event.Event_Format__c || '',
            description: event.Description__c || '',
            eventWebsite: event.Event_Website__c || '',
            registrationLink: event.Link_to_Registration_form__c || '',
            organiserName: event.Organiser_s_Name__c || '',
            organiserType: event.Organiser_Type__c || '',
            eventPartners: event.Event_Partners__c || '',
            partnerType: event.Partner_Type__c || '',
            startDate: startParts.date,
            startTime: startParts.time,
            endDate: endParts.date,
            endTime: endParts.time,
            timezone: event.Time_Zone__c || '',
            venue: {
                street: event.Venue__Street__s || '',
                city: event.Venue__City__s || '',
                state: event.Venue__StateCode__s || '',
                postalCode: event.Venue__PostalCode__s || '',
                country
            },
            eventPlatform: event.Event_platform_if_virtual__c || false,
            eventLink: event.Event_Link_if_virtual__c || '',
            eventType: event.Event_Type__c || '',
            eventObjectives: event.Event_Objectives__c || '',
            targetAudience: event.Target_Audience__c || '',
            eventTheme: event.Event_Theme__c || '',
            eventDomains,
            eventSessions,
            currencytype: event.CurrencyIsoCode || '',
            participationType: event.Participation_Type__c || '',
            participationFee: event.Participation_Fee__c != null
                ? String(event.Participation_Fee__c)
                : event.Participation_fee__c != null
                    ? String(event.Participation_fee__c)
                    : '',
            profileImage: { fileName: '', contentVersionId: '' },
            bannerImage: { fileName: '', contentVersionId: '' }
        };
    }
    get minStartDate() {
        return new Date().toISOString().split('T')[0];
    }
    get minEndDate() {
        return this.formData.startDate || this.minStartDate;
    }

    get isEventLinkMandatory() { return this.formData.eventPlatform === true; }
    get modalTitle() { return this.isEditMode ? 'Update Event' : 'List Your Event'; }
    get submitButtonLabel() { return this.isEditMode ? 'Update' : 'Submit'; }

    _toOptions(arr) {
        return (arr || []).map(v => ({ label: v, value: v }));
    }

    get eventFormatOptionsFormatted() { return this._toOptions(this.eventFormatOptions); }
    get organiserTypeOptionsFormatted() { return this._toOptions(this.organiserTypeOptions); }
    get partnerTypeOptionsFormatted() { return this._toOptions(this.partnerTypeOptions); }
    get timezoneOptionsFormatted() { return this._toOptions(this.timezoneOptions); }
    get eventTypeOptionsFormatted() { return this._toOptions(this.eventTypeOptions); }
    get participationTypeOptionsFormatted() { return this._toOptions(this.participationTypeOptions); }

    get eventDomainsOptionsFormatted() {
        return (this.eventDomainsOptions || []).map((v, i) => ({ id: `domain-${i}`, label: v, value: v }));
    }

    get eventSessionsOptionsFormatted() {
        return (this.eventSessionsOptions || []).map((v, i) => ({ id: `session-${i}`, label: v, value: v }));
    }
    _combineDateTime(date, time) {
        if (!date || !time) return null;
        return new Date(`${date}T${time}:00`).toISOString();
    }

    get _eventPayload() {
        const { formData } = this;
        const joinMulti = arr => Array.isArray(arr) ? arr.join(';') : (arr || '');

        return {
            eventName: formData.eventName,
            eventFormat: formData.eventFormat,
            description: formData.description,
            eventWebsite: formData.eventWebsite || '',
            registrationLink: formData.registrationLink,
            organiserName: formData.organiserName,
            organiserType: formData.organiserType || '',
            eventPartners: formData.eventPartners || '',
            partnerType: formData.partnerType || '',
            startDateTime: this._combineDateTime(formData.startDate, formData.startTime),
            endDateTime: this._combineDateTime(formData.endDate, formData.endTime),
            timezone: formData.timezone,
            venueStreet: formData.venue.street || '',
            venueCity: formData.venue.city || '',
            venueState: formData.venue.state || '',
            venuePostalCode: formData.venue.postalCode || '',
            venueCountry: formData.venue.country || '',
            eventPlatform: Boolean(formData.eventPlatform),
            eventLink: formData.eventLink || '',
            eventType: formData.eventType,
            eventObjectives: formData.eventObjectives || '',
            targetAudience: formData.targetAudience || '',
            eventTheme: formData.eventTheme || '',
            eventDomains: joinMulti(formData.eventDomains),
            eventSessions: joinMulti(formData.eventSessions),
            participationType: formData.participationType,
            participationFee: formData.participationFee || 0,
            profileImageContentVersionId: formData.profileImage.contentVersionId || '',
            profileImageFileName: formData.profileImage.fileName || '',
            bannerImageContentVersionId: formData.bannerImage.contentVersionId || '',
            bannerImageFileName: formData.bannerImage.fileName || ''
        };
    }

    // ─── Event handlers ──────────────────────────────────────────────────────

 handleSelectChange(event) {
    const field = event.detail.name || event.target.dataset.name || event.detail.field;
    const value = event.detail.value;
    this.formData = { ...this.formData, [field]: value };

    //Clear fee error when participation type changes away from "Open (Paid)"
    if (field === 'participationType' && value !== 'Open (Paid)') {
        this.errors.participationFee = false;
        this.errorMessages.participationFee = '';
        this.errors = { ...this.errors };
        this.errorMessages = { ...this.errorMessages };
    }

    this.isChanged = true;
}

    handleVenueCountrySelect(event) {
        const { selectedCountry, stateOptions } = handleCountryChange(
            event.detail.value,
            this.venueCountryToStatesMap
        );
        this.venueStateOptions = stateOptions;
        this.isVenueStateDisabled = stateOptions.length === 0;
        this.formData = {
            ...this.formData,
            venue: { ...this.formData.venue, country: selectedCountry, state: '' }
        };
        this.isChanged = true;
    }

    handleVenueStateSelect(event) {
        this.formData = {
            ...this.formData,
            venue: { ...this.formData.venue, state: event.detail.value }
        };
        this.isChanged = true;
    }
    handleInputChange(event) {
        const field = event.detail.field;
        const value = event.target ? event.target.value : event.detail.value;
        const venueFieldMap = {
            venueStreet: 'street',
            venueCity: 'city',
            venuePostalCode: 'postalCode'
        };

        if (venueFieldMap[field]) {
            this.formData = {
                ...this.formData,
                venue: { ...this.formData.venue, [venueFieldMap[field]]: value }
            };
        } else {
            this.formData = { ...this.formData, [field]: value };
        }

        this.isChanged = true;
    }

    handleCheckboxChange(event) {
        const field = event.target.dataset.id;
        this.formData = { ...this.formData, [field]: event.target.checked };
        if (field === 'eventPlatform') {
            this.errors.eventLink = false;
            this.errorMessages.eventLink = '';
        }

        this.isChanged = true
    }

    handleMultiSelectChange(event) {
        const { field, value } = event.detail;
        if (field === 'eventDomains' || field === 'eventSessions') {
            this.formData = { ...this.formData, [field]: [...value] };
        }

        this.isChanged = true
    }

    handleFileChange(event) {
        const { field, value: file } = event.detail;
        this.formData = {
            ...this.formData,
            [field]: { fileName: file.name, contentVersionId: file.contentVersionId }
        };

        this.isChanged = true;
    }

    // ─── Validation ──────────────────────────────────────────────────────────

    _validateForm() {
        const validation = validateForm(
            this.formData,
            {
                required: [
                    'participationType', 'eventFormat', 'timezone', 'eventType',
                    'startDate', 'startTime', 'endDate', 'endTime',
                    'eventName', 'organiserName', 'description', 'registrationLink'
                ],
                fieldValidators: {
                    description: { type: 'LONG_TEXT' },
                    registrationLink: { type: 'URL' },
                    organiserName: { type: 'TEXT' },
                    eventName: { type: 'TEXT' },
                    participationType: { type: 'TEXT' },
                    eventFormat: { type: 'TEXT' },
                    timezone: { type: 'TEXT' },
                    eventType: { type: 'TEXT' },
                    eventWebsite: { type: 'URL' },
                    eventPartners: { type: 'LONG_TEXT' },
                    venueStreet: { type: 'TEXT' },
                    venueCity: { type: 'TEXT' },
                    venuePostalCode: { type: 'POSTAL_CODE' },
                    eventLink: { type: 'URL' },
                    eventObjectives: { type: 'LONG_TEXT' },
                    targetAudience: { type: 'LONG_TEXT' },
                    eventTheme: { type: 'LONG_TEXT' },
                    participationFee: { type: 'NUMBER' },
                    startDate: { type: 'DATE' },
                    endDate: { type: 'DATE' },
                    startTime: { type: 'TIME' },
                    endTime: { type: 'TIME' }
                },
                dateFields: [
                    {
                        errorField: 'endDate',
                        start: 'startDate',
                        end: 'endDate',
                        message: 'End Date should be after Start Date'
                    }
                ],
                lastDateValidation: [
                    {field: 'startDate', lastDate: 'startDate', message: 'Start Date cannot be in past'},
                    {field: 'endDate', lastDate: 'endDate', message: 'End Date cannot be in past'}
                ],
                timeValidation: [
                    {
                        start: 'startTime',
                        end: 'endTime',
                        startDate: 'startDate',
                        endDate: 'endDate',
                        field: 'endTime'
                    }
                ]
            },
            this.template
        );

        let isValid = validation.isValid;

        if (this.formData.eventPlatform && !this.formData.eventLink?.trim()) {
            this.errors.eventLink = true;
            this.errorMessages.eventLink = 'Event link is required when platform is virtual';
            isValid = false;
        }

        console.log('particiation type ', console.log(this.formData.participationType))

        const fee = this.formData.participationFee?.toString().trim();
        if (this.formData.participationType === 'Open (Paid)' && !fee) {
            this.errors.participationFee = true;
            this.errorMessages.participationFee = 'Fee is required for paid participation';
            isValid = false;
        } else {
            // Clear the error for all other participation types
            this.errors.participationFee = false;
            this.errorMessages.participationFee = '';
        }

        return isValid;
    }

    // ─── Submit ──────────────────────────────────────────────────────────────

    async createEvent() {
        try {
            if (!this.isChanged) {
                this._showToast('Info', 'No Changes in the event', 'Info');
                return;
            }

            if (!this._validateForm()) {
                this.errors = { ...this.errors };
                this.errorMessages = { ...this.errorMessages };
                setTimeout(() => {
                    const firstError = this.template.querySelector('.error-input');
                    if (firstError) firstError.scrollIntoView({ behavior: 'smooth', block: 'center' });
                }, 100);
                return;
            }

            const payload = this._eventPayload;
            let eventId;

            if (this.isEditMode) {
                eventId = await updateEvent({ eventId: this.recordId, ...payload });
                this._showToast('Success', 'The Updated event details are submitted to the Internal Team for review and will be published in the event section once approved.', 'success');
            } else {
                eventId = await createEvent(payload);
                this._showToast('Success', 'The event has been submitted to the Internal Team for review and will be published in the event section once approved.', 'success');
            }

            this._closeModal(eventId);

        } catch (error) {
            this._showToast('Error', error.body?.message ?? error.message, 'error');
        }
    }

    cancel() {
        this._closeModal();
    }

    closeDialog() {
        this._clearForm();
        this.dispatchEvent(new CustomEvent('closeevent', { bubbles: true, composed: true }));
        this.isChanged = false;
    }

    // ─── Private helpers ─────────────────────────────────────────────────────

    _closeModal(eventId) {
        this._clearForm();
        const modal = this.template.querySelector('c-dialog');
        if (modal) modal.handleCloseClick();
        if (eventId) {
            this.dispatchEvent(new CustomEvent('eventcreated', { detail: { eventId } }));
        }
    }

    _clearForm() {
        this.formData = { ...EMPTY_FORM, venue: { ...EMPTY_FORM.venue } };
        this.venueStateOptions = [];
        this.isVenueStateDisabled = true;
        this.errors = { ...EMPTY_ERRORS };
        this.errorMessages = { ...EMPTY_ERROR_MESSAGES };
    }

    _showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}