import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getCollaborations from '@salesforce/apex/AccelerationProgramController.getCollaborations';
import ActiveProgramDefaultImage from '@salesforce/resourceUrl/ActiveProgramDefaultImage';

export default class Collaborations extends NavigationMixin(LightningElement) {
    collaborations = [];
    filteredCollaborations = [];
    allFilteredCollaborations = [];

    selectedFilter = 'All';
    showDropdown = false;
    currentPage = 1;
    pageSize = 9;
    searchTerm = '';

    filterOptions = [
        { label: 'All Collaborations', value: 'All' },
        { label: 'Corporate', value: 'Corporate' },
        { label: 'ESO', value: 'ESO' },
        { label: 'Foundation', value: 'Foundation' },
        { label: 'Government Agency', value: 'Government Agency' }
    ];

    @wire(getCollaborations)
    wiredCollaborations({ data }) {
        if (data) {
            this.collaborations = data.map(rec => {
                let collaborationTypeBadges = null;

if (rec.Collaboration_Type__c) {
collaborationTypeBadges = rec.Collaboration_Type__c
    .split(';')
    .map(type => {
        const normalized = type.trim().toLowerCase();

        if (normalized === 'other') {
            return rec.Other_Collaboration_Type__c
                ? rec.Other_Collaboration_Type__c.trim()
                : 'Other';
        }

        return type.trim();
    })
    .filter(type => type.length > 0);
}
                let programTypeBadges = null;
if (rec.Program_Type__c) {
    programTypeBadges = rec.Program_Type__c
        .split(';')
        .map(type => {
            const trimmed = type.trim();
            return trimmed.toLowerCase() === 'other' && rec.Other_Program_Type__c
                ? rec.Other_Program_Type__c.trim()
                : trimmed;
        })
        .filter(type => type.length > 0);
}                let eligiblePartners = null;
                if (rec.Eligible_Partner_types__c) {
                    eligiblePartners = rec.Eligible_Partner_types__c
                        .split(';')
                        .map(partner => partner.trim())
                        .filter(partner => partner.length > 0)
                        .join(', ');
                }

                return {
                    id: rec.Id,
                    name: rec.Name,
                    description: rec.Description_of_Program__c,
                    collaborationTypeBadges: collaborationTypeBadges,
                    programTypeBadges: programTypeBadges,
                    eligiblePartners: eligiblePartners || '—',
                    logoUrl: rec.Program_Logo_Download_Url__c || ActiveProgramDefaultImage,
                    primaryRole: rec.Primary_Role__c,
                    primaryContact: rec.Primary_Contact_Person__c,
                    linkedinProfile: rec.Linkedin_profile__c
                };
            });

            this.applyFilter();
        }
    }
    handleSearch(event) {
        this.searchTerm = event.target.value;
        this.currentPage = 1;
        this.applyFilter();
    }
    connectedCallback() {
    this.handleOutsideClick = this.handleOutsideClick.bind(this);
    document.addEventListener('click', this.handleOutsideClick);
}

disconnectedCallback() {
    document.removeEventListener('click', this.handleOutsideClick);
}


    /* ---------------- FILTER ---------------- */

    toggleDropdown(event) {
        event.stopPropagation();
        this.showDropdown = !this.showDropdown;
    }

    handleFilterSelect(event) {
        this.selectedFilter = event.currentTarget.dataset.value;
        this.showDropdown = false;
        this.applyFilter();
    }

   handleOutsideClick(event) {
    const clickedInsideDropdown =
        event.target.closest('.filter-block') ||
        event.target.closest('.dropdown-list') ||
        event.target.closest('.filter-heading');

    if (!clickedInsideDropdown) {
        this.showDropdown = false;
    }
}


    applyFilter() {
        let result = [...this.collaborations];
        // Filter by role/type dropdown
        if (this.selectedFilter !== 'All') {
            result = result.filter(collab => collab.primaryRole === this.selectedFilter);
        }
        // Filter by search term
        if (this.searchTerm && this.searchTerm.trim().length > 0) {
            const term = this.searchTerm.toLowerCase().trim();
            result = result.filter(collab =>
                (collab.name && collab.name.toLowerCase().includes(term)) ||
                (collab.description && collab.description.toLowerCase().includes(term)) ||
                (collab.focusArea && collab.focusArea.toLowerCase().includes(term)) ||
                (collab.primaryContact && collab.primaryContact.toLowerCase().includes(term))
            );
        }

        this.allFilteredCollaborations = result;
        this.currentPage = 1;
        this.updatePagedCollaborations();
    }

    get selectedFilterLabel() {
        return (
            this.filterOptions.find(opt => opt.value === this.selectedFilter)
                ?.label || 'All Collaborations'
        );
    }

    /* ---------------- PAGINATION ---------------- */

    updatePagedCollaborations() {
        const start = (this.currentPage - 1) * this.pageSize;
        const end = start + this.pageSize;
        this.filteredCollaborations = this.allFilteredCollaborations.slice(start, end);
    }

    get totalPages() {
        return Math.ceil(this.allFilteredCollaborations.length / this.pageSize) || 1;
    }

    prevPage() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.updatePagedCollaborations();
            this.scrollToTop();
        }
    }

    nextPage() {
        if (this.currentPage < this.totalPages) {
            this.currentPage++;
            this.updatePagedCollaborations();
            this.scrollToTop();
        }
    }

    get isPrevDisabled() {
        return this.currentPage === 1;
    }

    get isNextDisabled() {
        return this.currentPage === this.totalPages;
    }

    get hasPrograms() {
        return this.filteredCollaborations && this.filteredCollaborations.length > 0;
    }

    /* ---------------- UTIL ---------------- */

    handleLinkClick(event) {
        event.stopPropagation();
    }

    openRecord(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName: 'Acceleration_programs_Detail__c',
                actionName: 'view'
            }
        });
    }

    scrollToTop() {
        const container = this.template.querySelector('.container');
        if (container) {
            container.scrollIntoView({ behavior: 'smooth', block: 'start' });
        }
    }
}