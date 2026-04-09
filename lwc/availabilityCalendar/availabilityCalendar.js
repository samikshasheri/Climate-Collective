import { LightningElement, track, wire, api } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import TIME_ZONE from '@salesforce/i18n/timeZone';
import Id from '@salesforce/user/Id';
import getEvents from '@salesforce/apex/CalendarController.getEvents';
import createEvent from '@salesforce/apex/CalendarController.createEvent';
import editEvent from '@salesforce/apex/CalendarController.editEvent';
import searchUsers from '@salesforce/apex/CalendarController.searchUsers';
import checkConflicts from '@salesforce/apex/CalendarController.checkConflicts';
import getUserName from '@salesforce/apex/CalendarController.getUserName';

import { validateForm } from 'c/utility';

// ─────────────────────────────────────────────────────────────────────────────
// availabilityCalendar
//
// Supports two entry points:
//
//  1. DIRECT EMBED (own calendar — no URL param, no @api prop)
//     The component reads UserInfo.getUserId() in Apex → shows logged-in user's events.
//     Edit / create / "＋ New Event" all work normally.
//
//  2. NAVIGATE FROM organizationPage / marketplace
//     calendarRedirectButton navigates to:
//       /mosambi/s/calendar?c__userId=<targetUserId>
//     This component reads that param via CurrentPageReference.
//     If the param userId ≠ logged-in user → view/book mode:
//       - Shows THEIR events (Apex getEvents receives targetUserId)
//       - No edit button shown on their events
//       - "Book Intro" button pre-fills the org as a locked attendee
//       - Conflict check, duplicate attendee block, everything still works
//
//  3. PARENT PASSES @api targetUserId (e.g. from calendarPage wrapper)
//     Same behaviour as case 2 — @api takes precedence over URL param
//     only if the parent explicitly sets it; otherwise URL param wins.
// ─────────────────────────────────────────────────────────────────────────────

const DAYS_SHORT = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const MONTH_NAMES = ['January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'];
const MAX_PILLS = 3;
const PILL_COLORS = ['blue', 'teal', 'amber', 'violet', 'rose'];

const WORK_START = 0;
const WORK_END = 24;
const HOUR_MARKERS = [0, 3, 6, 9, 12, 15, 18, 21, 23].map(h => ({
    label: h === 0 ? '12AM' : h < 12 ? `${h}AM` : h === 12 ? '12PM' : h === 23 ? '11:59 PM' : `${h - 12}PM`,
    style: `left:${((h - WORK_START) / (WORK_END - WORK_START) * 100).toFixed(2)}%`
}));

const pad = n => String(n).padStart(2, '0');

const localDStr = dt =>
    `${dt.getFullYear()}-${pad(dt.getMonth() + 1)}-${pad(dt.getDate())}`;

const fmtTimeSF = (utcStr, sfTimezone) => {
    if (!utcStr) return '';
    const d = new Date(utcStr);
    try {
        return new Intl.DateTimeFormat('en-US', {
            hour: 'numeric', minute: '2-digit', hour12: true, timeZone: sfTimezone
        }).format(d);
    } catch (e) {
        const h = d.getHours(), m = d.getMinutes();
        return `${h % 12 || 12}:${pad(m)} ${h >= 12 ? 'PM' : 'AM'}`;
    }
};

const localDStrSF = (utcStr, sfTimezone) => {
    if (!utcStr) return '';
    const d = new Date(utcStr);
    try {
        return new Intl.DateTimeFormat('en-CA', {
            year: 'numeric', month: '2-digit', day: '2-digit', timeZone: sfTimezone
        }).format(d);
    } catch (e) {
        return localDStr(d);
    }
};

const todayStrSF = sfTimezone => localDStrSF(new Date().toISOString(), sfTimezone);

const buildLocalDT = (date, time) => (!date || !time) ? null : `${date}T${time}`;

const isInPastSF = (localDT, sfTimezone) => {
    if (!localDT) return false;
    try {
        const nowParts = new Intl.DateTimeFormat('en-US', {
            year: 'numeric', month: '2-digit', day: '2-digit',
            hour: '2-digit', minute: '2-digit', second: '2-digit',
            hour12: false, timeZone: sfTimezone
        }).formatToParts(new Date());
        const p = {};
        nowParts.forEach(({ type, value }) => { p[type] = value; });
        const nowStr = `${p.year}-${p.month}-${p.day}T${p.hour === '24' ? '00' : p.hour}:${p.minute}`;
        return localDT <= nowStr;
    } catch (e) { return false; }
};

const dtLocalVal = (ds, h = 9) => ({ date: ds, time: `${pad(h)}:00` });

const currentTimeSF = sfTimezone => {
    try {
        const parts = new Intl.DateTimeFormat('en-US', {
            hour: '2-digit', minute: '2-digit', hour12: false, timeZone: sfTimezone
        }).formatToParts(new Date());
        const p = {};
        parts.forEach(({ type, value }) => { p[type] = value; });
        return `${p.hour === '24' ? '00' : p.hour}:${p.minute}`;
    } catch (e) {
        const now = new Date();
        return `${pad(now.getHours())}:${pad(now.getMinutes())}`;
    }
};

export default class AvailabilityCalendar extends LightningElement {

    // ── @api targetUserId ────────────────────────────────────────────────────
    // Optional: parent component can pass this directly.
    // If not set, the component reads c__userId from the URL instead.
    // null / undefined → own calendar mode.
    @api targetUserId;

    // Logged-in user's ID — used to detect "is this my own calendar?"
    _currentUserId = Id;

    userTimezone = TIME_ZONE;

    @track viewYear;
    @track viewMonth;
    @track startDate;
    @track endDate;
    _wiredResult;

    @track _rawEvents = [];
    @track wireError;
    @track isLoading = true;
    @track targetUserName = '';

    // ── Resolved target ID (from @api prop OR URL param) ────────────────────
    // This is what gets passed to Apex getEvents as targetUserId.
    @track _resolvedTargetUserId = null;

    @track selectedDay;

    @track showModal = false;
    @track isEditMode = false;
    @track editingEventId = null;
    @track isSaving = false;
    @track modalError;
    @track conflictWarning;

    @track newEvt = {};

    @track selectedAttendees = [];
    @track existingAttendeeContactIds = [];
    @track attendeeSearch = '';
    @track searchResults = [];
    @track showSearchResults = false;
    @track isSearching = false;
    _searchTimer;

    @track toast = { visible: false, message: '', cssClass: '', icon: '' };
    _toastTimer;

    // ── Read URL param c__userId from CurrentPageReference ──────────────────
    // Runs whenever the page reference changes (including on first load).
    // Priority:
    //   1. @api targetUserId  (set by parent component)
    //   2. c__userId URL param (set by calendarRedirectButton navigation)
    //   3. null → own calendar
    @wire(CurrentPageReference)
    handlePageRef(ref) {
        if (!ref) return;

        // If parent already passed @api targetUserId, honour that — don't override.
        if (this.targetUserId) {
            this._resolveTargetUser(this.targetUserId);
            return;
        }

        // Read the URL query param — Experience Cloud namespaces it as c__userId
        const urlUserId = ref?.state?.c__userId || null;

        if (urlUserId && urlUserId !== this._currentUserId) {
            // Navigated here from "Book an Intro" or "View Calendar" for another user
            this._resolveTargetUser(urlUserId);
        } else {
            // No param or param matches logged-in user → own calendar
            this._resolvedTargetUserId = null;
            this.targetUserName = '';
        }
    }

    // Fetch the user's display name and set the resolved ID
    _resolveTargetUser(userId) {
        this._resolvedTargetUserId = userId;
        getUserName({ userId })
            .then(name => { this.targetUserName = name || ''; })
            .catch(() => { this.targetUserName = ''; });
    }

    connectedCallback() {
        const now = new Date();
        this.viewYear = now.getFullYear();
        this.viewMonth = now.getMonth();
        this._setWireDates();
    }

    // ── Wire: reactive on _resolvedTargetUserId ──────────────────────────────
    // When null → Apex falls back to UserInfo.getUserId() (own calendar).
    // When set  → Apex loads that user's events (view/book mode).
    @wire(getEvents, {
        startDate: '$startDate',
        endDate: '$endDate',
        targetUserId: '$_resolvedTargetUserId'
    })
    wiredEvents(result) {
        this._wiredResult = result;
        this.isLoading = false;
        if (result.data) {
            this.wireError = null;
            this._rawEvents = result.data.map((e, idx) => ({
                ...e,
                colorIdx: idx % PILL_COLORS.length
            }));
        } else if (result.error) {
            this.wireError = result.error.body?.message || 'Failed to load calendar events.';
            this._rawEvents = [];
        }
    }

    _setWireDates() {
        const firstOfMonth = new Date(this.viewYear, this.viewMonth, 1);
        const lastOfMonth = new Date(this.viewYear, this.viewMonth + 1, 0);
        const windowStart = new Date(firstOfMonth);
        windowStart.setDate(windowStart.getDate() - firstOfMonth.getDay());
        const windowEnd = new Date(lastOfMonth);
        windowEnd.setDate(windowEnd.getDate() + (6 - lastOfMonth.getDay()));
        this.startDate = localDStr(windowStart);
        this.endDate = localDStr(windowEnd);
        this.isLoading = true;
    }

    // ── View mode helpers ────────────────────────────────────────────────────
    // isViewMode  → true when looking at ANOTHER user's calendar
    // All UI differences (title, button label, no edit icon) derive from this.
    get isViewMode() {
        return !!this._resolvedTargetUserId;
    }

    get modalTitle() {
        if (this.isViewMode) return `Book Intro With ${this.targetUserName || 'User'}`;
        return this.isEditMode ? 'Edit Meeting' : 'Schedule a Meeting';
    }

    get actionLabel() {
        return this.isViewMode ? 'Book Intro' : '＋ Schedule a Meeting';
    }

    get viewModeBanner() {
        return `Viewing ${this.targetUserName || 'this user'}\u2019s availability \u2014 pick a free slot and click \u201cBook Intro\u201d.`;
    }

    get saveLabel() { return this.isEditMode ? 'Save Changes' : 'Create Event'; }
    get isSaveBlocked() { return this.isSaving || !!this.conflictWarning; }

    get minStartDate() { return todayStrSF(this.userTimezone); }
    get minStartTime() {
        if (this.newEvt.startDate && this.newEvt.startDate === todayStrSF(this.userTimezone)) {
            return currentTimeSF(this.userTimezone);
        }
        return '';
    }
    get minEndDate() { return this.newEvt.startDate || todayStrSF(this.userTimezone); }
    get minEndTime() {
        if (this.newEvt.endDate && this.newEvt.startDate &&
            this.newEvt.endDate === this.newEvt.startDate && this.newEvt.startTime) {
            return this.newEvt.startTime;
        }
        return '';
    }

    get currentMonthLabel() { return `${MONTH_NAMES[this.viewMonth]} ${this.viewYear}`; }
    get dayOfWeekLabels() { return DAYS_SHORT; }
    get skeletonDays() { return ['a', 'b', 'c', 'd', 'e', 'f', 'g']; }
    get skeletonWeeks() {
        return [0, 1, 2, 3, 4].map(i => ({
            id: `sw${i}`, cells: ['a', 'b', 'c', 'd', 'e', 'f', 'g'].map(l => `${i}${l}`)
        }));
    }
    get hourMarkers() { return HOUR_MARKERS; }

    get calendarWeeks() {
        const todayStr = todayStrSF(this.userTimezone);
        const firstDow = new Date(this.viewYear, this.viewMonth, 1).getDay();
        const daysInMon = new Date(this.viewYear, this.viewMonth + 1, 0).getDate();
        const prevMoDays = new Date(this.viewYear, this.viewMonth, 0).getDate();

        const evtMap = {};
        this._rawEvents.forEach(e => {
            const k = localDStrSF(e.startDateTime, this.userTimezone);
            if (!evtMap[k]) evtMap[k] = [];
            evtMap[k].push(e);
        });

        const cells = [];
        for (let i = firstDow - 1; i >= 0; i--) {
            cells.push({
                id: `p${i}`, dateStr: null, dayNum: prevMoDays - i,
                outside: true, cellClass: 'cal-day is-outside'
            });
        }
        for (let d = 1; d <= daysInMon; d++) {
            const ds = `${this.viewYear}-${pad(this.viewMonth + 1)}-${pad(d)}`;
            const dayEvts = evtMap[ds] || [];
            const visible = dayEvts.slice(0, MAX_PILLS);
            const more = dayEvts.length - visible.length;
            let cls = 'cal-day';
            if (ds === todayStr) cls += ' is-today';
            if (ds === this.selectedDay) cls += ' is-selected';
            if (ds < todayStr) cls += ' is-past';
            cells.push({
                id: ds,
                dateStr: ds,
                dayNum: d,
                outside: false,
                cellClass: cls,
                ariaLabel: `${d} ${MONTH_NAMES[this.viewMonth]}, ${dayEvts.length} events`,
                totalCount: dayEvts.length,
                hasEvents: dayEvts.length > 0,
                visibleEvents: visible.map(e => ({
                    id: e.id,
                    title: e.title,
                    startTime: fmtTimeSF(e.startDateTime, this.userTimezone),
                    shortTitle: e.title.length > 20 ? e.title.slice(0, 20) + '…' : e.title,
                    pillClass: `evt-pill color-${PILL_COLORS[e.colorIdx]}`
                })),
                hasMore: more > 0,
                moreLabel: `+${more} more`
            });
        }
        let trail = 1;
        while (cells.length % 7 !== 0) {
            cells.push({
                id: `n${trail}`, dateStr: null, dayNum: trail++,
                outside: true, cellClass: 'cal-day is-outside'
            });
        }
        const weeks = [];
        for (let i = 0; i < cells.length; i += 7) {
            weeks.push({ id: `wk${i}`, days: cells.slice(i, i + 7) });
        }
        return weeks;
    }

    get selectedDayWeekday() {
        if (!this.selectedDay) return '';
        const [y, m, d] = this.selectedDay.split('-').map(Number);
        return DAYS_SHORT[new Date(y, m - 1, d).getDay()];
    }
    get selectedDayFull() {
        if (!this.selectedDay) return '';
        const [y, m, d] = this.selectedDay.split('-').map(Number);
        return `${MONTH_NAMES[m - 1]} ${d}, ${y}`;
    }

    get selectedDayEvents() {
        if (!this.selectedDay) return [];
        return this._rawEvents
            .filter(e => localDStrSF(e.startDateTime, this.userTimezone) === this.selectedDay)
            .map(e => ({
                id: e.id,
                title: e.title,
                timeRange: e.isAllDay
                    ? 'All Day'
                    : `${fmtTimeSF(e.startDateTime, this.userTimezone)} – ${fmtTimeSF(e.endDateTime, this.userTimezone)}`,
                isAllDay: e.isAllDay,
                description: e.description,
                isOwner: e.isOwner,
                isInvited: e.isInvited,
                canEdit: e.isOwner && !this.isViewMode,
                barClass: `evt-card-bar color-${PILL_COLORS[e.colorIdx]}`,
                attendees: e.attendees || [],
                hasAttendees: (e.attendees || []).length > 0
            }));
    }
    get selectedDayHasEvents() { return this.selectedDayEvents.length > 0; }
    get availabilitySummary() {
        const n = this.selectedDayEvents.length;
        return n === 0 ? 'Fully available' : `${n} event${n > 1 ? 's' : ''} scheduled`;
    }
    get actionVariant() {
        return this.isViewMode ? 'success' : 'brand';
    }

    get busySlots() {
        if (!this.selectedDay) return [];
        return this._rawEvents
            .filter(e => localDStrSF(e.startDateTime, this.userTimezone) === this.selectedDay && !e.isAllDay)
            .map(e => {
                const startDt = new Date(e.startDateTime);
                const endDt = new Date(e.endDateTime);
                const sfHour = dt => {
                    const parts = new Intl.DateTimeFormat('en-US', {
                        hour: '2-digit', minute: '2-digit', hour12: false, timeZone: this.userTimezone
                    }).formatToParts(dt);
                    const p = {};
                    parts.forEach(({ type, value }) => { p[type] = value; });
                    return parseInt(p.hour === '24' ? '0' : p.hour) + parseInt(p.minute) / 60;
                };
                const startH = sfHour(startDt);
                const endH = sfHour(endDt);
                const total = WORK_END - WORK_START;
                const left = Math.max(0, Math.min(100, (startH / total) * 100));
                const width = Math.max(0.5, Math.min(100 - left, ((endH - startH) / total) * 100));
                return {
                    id: `bs-${e.id}`,
                    style: `left:${left.toFixed(2)}%;width:${width.toFixed(2)}%`,
                    tooltip: `${e.title} (${fmtTimeSF(e.startDateTime, this.userTimezone)} – ${fmtTimeSF(e.endDateTime, this.userTimezone)})`
                };
            });
    }

    // ── Month navigation ─────────────────────────────────────────────────────
    prevMonth() {
        if (this.viewMonth === 0) { this.viewMonth = 11; this.viewYear--; }
        else this.viewMonth--;
        this.selectedDay = null;
        this._setWireDates();
    }
    nextMonth() {
        if (this.viewMonth === 11) { this.viewMonth = 0; this.viewYear++; }
        else this.viewMonth++;
        this.selectedDay = null;
        this._setWireDates();
    }
    goToToday() {
        const now = new Date();
        this.viewYear = now.getFullYear();
        this.viewMonth = now.getMonth();
        this.selectedDay = todayStrSF(this.userTimezone);
        this._setWireDates();
    }
    handleManualRefresh() {
        this.isLoading = true;
        refreshApex(this._wiredResult)
            .then(() => { this._showToast('Calendar refreshed', 'success'); })
            .catch(() => { this._showToast('Refresh failed', 'error'); })
            .finally(() => { this.isLoading = false; });
    }

    handleDayClick(evt) {
    const ds = evt.currentTarget.dataset.date;
    if (!ds) return;
    this.selectedDay = ds;
    setTimeout(() => {
        const panel = this.template.querySelector('.day-panel');
        if (panel) {
            panel.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
        }
    }, 50);
}

    handlePillClick(evt) {
    evt.stopPropagation();
    const ds = evt.currentTarget.dataset.date;
    if (ds) {
        this.selectedDay = ds;
        setTimeout(() => {
            const panel = this.template.querySelector('.day-panel');
            if (panel) {
                panel.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
            }
        }, 50);
    }
}
    closePanel() { this.selectedDay = null; }
    dismissError() { this.wireError = null; }
    handleActionButton() {
        if (this.isViewMode) {
            this._openBookIntroModal();
        } else {
            this.openCreateModal();
        }
    }

    // Book Intro modal — org is pre-added as a locked attendee (cannot be removed)
    _openBookIntroModal() {
        const ds = this.selectedDay || todayStrSF(this.userTimezone);
        const start = dtLocalVal(ds, 9);
        const end = dtLocalVal(ds, 10);

        this.newEvt = {
            subject: this.targetUserName ? `Intro with ${this.targetUserName}` : 'Intro Meeting',
            startDate: start.date,
            startTime: start.time,
            endDate: end.date,
            endTime: end.time,
            description: ''
        };

        this._resetAttendeeState();
        this.existingAttendeeContactIds = [];
        this.conflictWarning = null;
        this.modalError = null;
        this.isEditMode = false;
        this.editingEventId = null;
        this.selectedAttendees = [{
            id: this._resolvedTargetUserId,
            name: this.targetUserName || 'Invited User',
            email: '',
            photoUrl: '/img/avatar2.jpg',
            isExisting: false,
            isPreSelected: true
        }];

        this.showModal = true;
    }

    openCreateModal() {
        const ds = this.selectedDay || todayStrSF(this.userTimezone);
        const start = dtLocalVal(ds, 9);
        const end = dtLocalVal(ds, 10);
        this.newEvt = {
            subject: '',
            startDate: start.date,
            startTime: start.time,
            endDate: end.date,
            endTime: end.time,
            description: ''
        };
        this._resetAttendeeState();
        this.existingAttendeeContactIds = [];
        this.conflictWarning = null;
        this.modalError = null;
        this.isEditMode = false;
        this.editingEventId = null;
        this.showModal = true;
    }

    handleEditClick(evt) {
        evt.stopPropagation();
        const eventId = evt.currentTarget.dataset.id;
        const raw = this._rawEvents.find(e => e.id === eventId);
        if (!raw) return;

        const utcToSFParts = utcStr => {
            const d = new Date(utcStr);
            return {
                date: new Intl.DateTimeFormat('en-CA', {
                    year: 'numeric', month: '2-digit', day: '2-digit', timeZone: this.userTimezone
                }).format(d),
                time: new Intl.DateTimeFormat('en-GB', {
                    hour: '2-digit', minute: '2-digit', hour12: false, timeZone: this.userTimezone
                }).format(d)
            };
        };

        const sp = utcToSFParts(raw.startDateTime);
        const ep = utcToSFParts(raw.endDateTime);
        this.newEvt = {
            subject: raw.title,
            startDate: sp.date,
            startTime: sp.time,
            endDate: ep.date,
            endTime: ep.time,
            description: raw.description || ''
        };
        this.selectedAttendees = (raw.attendees || []).map(a => ({ ...a, isExisting: true }));
        this.existingAttendeeContactIds = (raw.attendees || []).map(a => a.id);
        this._resetAttendeeState(true);
        this.conflictWarning = null;
        this.modalError = null;
        this.isEditMode = true;
        this.editingEventId = eventId;
        this.showModal = true;
    }

    closeModal() { this.showModal = false; this.modalError = null; this.conflictWarning = null; }
    handleBackdropClick() { this.closeModal(); }
    stopPropagation(evt) { evt.stopPropagation(); }

    handleFieldChange(evt) {
        const { name, value } = evt.target;
        this.newEvt = { ...this.newEvt, [name]: value };
        if (['startDate', 'startTime', 'endDate', 'endTime'].includes(name)) {
            this.conflictWarning = null;
        }
    }

    handleAttendeeSearch(evt) {
        this.attendeeSearch = evt.target.value;
        clearTimeout(this._searchTimer);
        if (!this.attendeeSearch || this.attendeeSearch.trim().length < 2) {
            this.showSearchResults = false;
            this.searchResults = [];
            return;
        }
        this.isSearching = true;
        this._searchTimer = setTimeout(() => {
            searchUsers({ searchTerm: this.attendeeSearch })
                .then(data => {
                    const selectedIds = this.selectedAttendees.map(a => a.id);
                    this.searchResults = (data || []).filter(u => !selectedIds.includes(u.id));
                    this.showSearchResults = true;
                    this.isSearching = false;
                })
                .catch(() => {
                    this.isSearching = false;
                    this.showSearchResults = false;
                });
        }, 300);
    }

    handleAddAttendee(evt) {
        const { id, name, email, photo } = evt.currentTarget.dataset;
        if (this.selectedAttendees.find(a => a.id === id)) return;
        this.selectedAttendees = [
            ...this.selectedAttendees,
            { id, name, email, photoUrl: photo, isExisting: false, isPreSelected: false }
        ];
        this.attendeeSearch = '';
        this.searchResults = [];
        this.showSearchResults = false;
        this.conflictWarning = null;
        const input = this.template.querySelector('.att-search-input');
        if (input) input.value = '';
    }

    handleRemoveAttendee(evt) {
        const id = evt.currentTarget.dataset.id;
        const attendee = this.selectedAttendees.find(a => a.id === id);

        // Block removal of the locked pre-selected org attendee
        if (attendee && attendee.isPreSelected) {
            this._showToast(`${attendee.name} is required for this booking.`, 'info');
            return;
        }

        this.selectedAttendees = this.selectedAttendees.filter(a => a.id !== id);
        this.existingAttendeeContactIds = this.existingAttendeeContactIds.filter(cid => cid !== id);
        this.conflictWarning = null;
    }

    handleSaveEvent() {
        const { subject, startDate, startTime, endDate, endTime, description } = this.newEvt;
        
        if (startDate && startTime && endDate && endTime) {
            const now = new Date();
            const startDT = new Date(`${startDate}T${startTime}`);
            const endDT   = new Date(`${endDate}T${endTime}`);
            const timeErrors = {};

            if (startDT < now) timeErrors['startTime'] = 'Start time cannot be in the past';
            else if (endDT < now) timeErrors['endTime'] = 'End time cannot be in the past';
            else if (endDT <= startDT) timeErrors['endTime'] = 'End time must be later than start time';

            if (Object.keys(timeErrors).length > 0) {
                const elements = this.template.querySelectorAll('c-input-wrapper');
                elements.forEach(el => {
                    if (el.clearError) el.clearError();
                    if (el.name && timeErrors[el.name] && el.setError) {
                        el.setError(timeErrors[el.name]);
                    }
                });
                return;
            }
        }

        const validation = validateForm(
            this.newEvt,
            {
                required: ['subject', 'startDate', 'startTime', 'endDate', 'endTime'],
                fieldValidators: {
                    subject: { type: 'TEXT' },
                    startDate: { type: 'DATE' },
                    endDate: { type: 'DATE' },
                    endTime: { type: 'TIME' },
                    startTime: { type: 'TIME' },
                    description: { type: 'LONG_TEXT' },
                },
                dateFields: [{
                    errorField: 'endDate',
                    start: 'startDate',
                    end: 'endDate',
                    message: 'End Date should be after Start Date'
                }],
                timeValidation: [
                    {
                        start: 'startTime',
                        end: 'endTime',
                        startDate: 'startDate',
                        endDate: 'endDate',
                        field: 'endTime'
                    },

                ],
                lastDateValidation: [
                    { field: 'startDate', lastDate: 'startDate', message: 'Start Date cannot be in the past' },
                    { field: 'endDate',   lastDate: 'endDate',   message: 'End Date cannot be in the past' }
                ]
            },
            this.template,
        );

        if (!validation.isValid) return;

        if (!this.selectedAttendees.length) { this.modalError = 'At least one attendee is required.'; return; }

        const localStartDT = buildLocalDT(startDate, startTime);
        const localEndDT = buildLocalDT(endDate, endTime);

        this.modalError = null;
        this.isSaving = true;

        // Only non-existing attendees need to be resolved to contactIds by Apex
        const newAttendeeUserIds = this.selectedAttendees
            .filter(a => !a.isExisting)
            .map(a => a.id);
        const existingContactIds = [...this.existingAttendeeContactIds];

        // ── Conflict check (hard block — no "save anyway") ───────────────────
        checkConflicts({
            localStartDateTime: localStartDT,
            localEndDateTime: localEndDT,
            attendeeIds: newAttendeeUserIds,
            excludeEventId: this.editingEventId || ''
        })
            .then(conflicts => {
                if (conflicts && conflicts.length > 0) {
                    this.isSaving = false;
                    this.conflictWarning = `${conflicts.join(', ')} already ${conflicts.length > 1 ? 'have' : 'has'} an event during this time.`;
                    return;
                }

                this.conflictWarning = null;

                const apexCall = this.isEditMode
                    ? editEvent({
                        eventId: this.editingEventId,
                        subject,
                        localStartDateTime: localStartDT,
                        localEndDateTime: localEndDT,
                        description: description || '',
                        existingContactIds,
                        newAttendeeUserIds
                    })
                    : createEvent({
                        subject,
                        localStartDateTime: localStartDT,
                        localEndDateTime: localEndDT,
                        description: description || '',
                        attendeeIds: newAttendeeUserIds
                    });

                return apexCall.then(() => {
                    this.isSaving = false;
                    const msg = this.isEditMode
                        ? 'Event updated!'
                        : (this.isViewMode ? '🎉 Intro booked!' : 'Event created!');

                    this.closeDialog();
                    return refreshApex(this._wiredResult).then(() => {
                        this._showToast(msg, 'success');
                    });
                });
            })
            .catch(err => {
                this.isSaving = false;
                this.modalError = err.body?.message || 'An error occurred.';
            });
    }

    closeDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    _resetAttendeeState(keepSelected = false) {
        if (!keepSelected) {
            this.selectedAttendees = [];
            this.existingAttendeeContactIds = [];
        }
        this.attendeeSearch = '';
        this.searchResults = [];
        this.showSearchResults = false;
        this.isSearching = false;
    }

    _showToast(message, type = 'success') {
        clearTimeout(this._toastTimer);
        const iconMap = { success: 'utility:check', info: 'utility:info', error: 'utility:error' };
        this.toast = {
            visible: true,
            message,
            cssClass: `cal-toast cal-toast--${type}`,
            icon: iconMap[type] || 'utility:info'
        };
        this._toastTimer = setTimeout(() => {
            this.toast = { ...this.toast, visible: false };
        }, 3500);
    }
}