import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getMosambiEvents from '@salesforce/apex/EventsController.getMosambiEvents';
import getPicklistValues from '@salesforce/apex/ProfileDetailsController.getPicklistValues';
import EventDefaultImage from '@salesforce/resourceUrl/EventDefaultImage';

function extractIANATimezone(timezoneString) {
    if (!timezoneString) return 'UTC';
    const match = timezoneString.match(/\(([^)]+)\)/);
    return (match && match[1]) ? match[1] : timezoneString;
}
export default class EventsCards extends NavigationMixin(LightningElement) {
    events = [];
    filteredEvents = [];
    searchKey = '';
    selectedCommunity = 'All';
    communityOptions = [];
    currentPage = 1;
pageSize = 9;

allFilteredEvents = [];
filteredEvents = [];

    error;
    isEventFormOpen = false;
    showFilterDropdown = false;

    @wire(getPicklistValues, { objName: 'Mosambi_Events__c', fieldName: 'Community_Identity__c' })
    wiredPicklist({ data, error }) {
        if (data) {
            this.communityOptions = [
                { label: 'All', value: 'All' },
                ...data.map(v => ({ label: v, value: v }))
            ];
        }
    }

    @wire(getMosambiEvents)
    wiredEvents({ data, error }) {
        if (data) {
             this.events = data.map(evt => {
            return {
                ...evt,
                imageUrl: evt.Profile_Image_Download_Url__c
                    ? evt.Profile_Image_Download_Url__c
                    : EventDefaultImage,
                    ianaTimezone: extractIANATimezone(evt.Time_Zone__c) 
            };
        });
            this.applyFilters();
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.events = [];
            this.filteredEvents = [];
        }
    }
    connectedCallback() {
        this.handleOutsideClick = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this.handleOutsideClick);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this.handleOutsideClick);
    }

    handleOutsideClick(event) {
        const filterContainer = this.template.querySelector('.filter-container');
        if (filterContainer && !filterContainer.contains(event.target)) {
            this.showFilterDropdown = false;
        }
    }

    handleSearch(event) {
        this.searchKey = event.target.value.toLowerCase();
        this.applyFilters();
    }

    toggleFilterDropdown(event) {
        event.stopPropagation();
        this.showFilterDropdown = !this.showFilterDropdown;
    }

    handleCommunityFilter(event) {
        this.selectedCommunity = event.currentTarget.dataset.value;
        this.showFilterDropdown = false;
        this.applyFilters();
    }

    openEventRecord(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName: 'Site_Events__c',
                actionName: 'view'
            }
        });
    }

    applyFilters() {
        let filtered = [...this.events];

        // Apply search filter
        if (this.searchKey) {
            filtered = filtered.filter(e =>
                e.Name?.toLowerCase().includes(this.searchKey)
            );
        }

        // Apply community filter
        if (this.selectedCommunity !== 'All') {
            filtered = filtered.filter(e =>
                e.Community_Identity__c === this.selectedCommunity
            );
        }

        this.allFilteredEvents = filtered;
    this.currentPage = 1;

    this.updatePagedEvents();
    }
updatePagedEvents() {
    const start = (this.currentPage - 1) * this.pageSize;
    const end = start + this.pageSize;
    this.filteredEvents = this.allFilteredEvents.slice(start, end);
}
nextPage() {
    if (this.currentPage < this.totalPages) {
        this.currentPage++;
        this.updatePagedEvents();
    }
}

prevPage() {
    if (this.currentPage > 1) {
        this.currentPage--;
        this.updatePagedEvents();
    }
}
get totalPages() {
    return Math.ceil(this.allFilteredEvents.length / this.pageSize);
}

get isPrevDisabled() {
    return this.currentPage === 1;
}

get isNextDisabled() {
    return this.currentPage === this.totalPages;
}

get hasPrograms() {
    return this.allFilteredEvents.length > 0;
}

    get selectedCommunityLabel() {
        const selected = this.communityOptions.find(
            opt => opt.value === this.selectedCommunity
        );
        return selected ? selected.label : 'All';
    }

    get noResults() {
        return this.filteredEvents.length === 0 && (this.searchKey || this.selectedCommunity !== 'All');
    }

    handleRegister(event) {
        const link = event.currentTarget.dataset.link;
        if (link) {
            window.open(link, "_blank");
        }
    }

    openEventForm() {
        this.isEventFormOpen = true;
    }

    closeEventForm() {
        this.isEventFormOpen = false;
    }

    handleEventCreated(event) {
        this.isEventFormOpen = false;
    }
}