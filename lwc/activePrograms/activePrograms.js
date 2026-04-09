import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getActivePrograms from '@salesforce/apex/AccelerationProgramController.getActivePrograms';
import ActiveProgramDefaultImage from '@salesforce/resourceUrl/ActiveProgramDefaultImage';

export default class ActivePrograms extends NavigationMixin(LightningElement) {
    programs = [];
    filteredPrograms = [];
    allFilteredPrograms = [];

    initialLoading = true;

    selectedFilter = 'All';
    showDropdown = false;
    currentPage = 1;
    pageSize = 9;
    searchTerm = '';
    
    filterOptions = [
        { label: 'All Active Programs', value: 'All' },
        { label: 'Corporate', value: 'Corporate' },
        { label: 'ESO', value: 'ESO' },
        { label: 'Foundation', value: 'Foundation' },
        { label: 'Government Agency', value: 'Government Agency' }
    ];

    @wire(getActivePrograms)
    wiredPrograms({ data }) {
        if (data) {
            this.programs = data.map(rec => {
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
}

                return {
                    id: rec.Id,
                    name: rec.Name,
                    description: rec.Description_of_Program__c,
                    focusArea: (() => {
    if (!rec.Industry_Focus_Area__c) return '—';
    return rec.Industry_Focus_Area__c
        .split(';')
        .map(v => {
            const trimmed = v.trim();
            return trimmed.toLowerCase() === 'other' && rec.Other_Industry_Focus_Area__c
                ? rec.Other_Industry_Focus_Area__c.trim()
                : trimmed;
        })
        .join(', ');
})(),
                    applicationLink: rec.Application_Link__c,
                    primaryRole: rec.Primary_Role__c,
                    logoUrl: rec.Program_Logo_Download_Url__c || ActiveProgramDefaultImage,
                    formattedDate: this.formatDate(rec.Last_Date_To_Apply__c),
                    programTypeBadges: programTypeBadges,
                    linkedinProfile: rec.Linkedin_profile__c,
                    primaryContact: rec.Primary_Contact_Person__c
                };
            });
            this.applyFilter();
            this.initialLoading = false;
        }
    }

    handleSearch(event) {
        this.searchTerm = event.target.value;
        this.currentPage = 1;
        this.applyFilter();
    }
    get showEmptyState() {
    return !this.initialLoading && !this.hasPrograms;
}

    clearSearch() {
        this.searchTerm = '';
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

    handleOutsideClick(event) {
        const filterContainer = this.template.querySelector('.filter-container');
        if (filterContainer && !filterContainer.contains(event.target)) {
            this.showFilterDropdown = false;
        }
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

    handleOutsideClick() {
        this.showDropdown = false;
    }

   applyFilter() {
        let result = [...this.programs];

        // Filter by role/type dropdown
        if (this.selectedFilter !== 'All') {
            result = result.filter(prog => prog.primaryRole === this.selectedFilter);
        }

        // Filter by search term
        if (this.searchTerm && this.searchTerm.trim().length > 0) {
            const term = this.searchTerm.toLowerCase().trim();
            result = result.filter(prog =>
                (prog.name && prog.name.toLowerCase().includes(term)) ||
                (prog.description && prog.description.toLowerCase().includes(term)) ||
                (prog.focusArea && prog.focusArea.toLowerCase().includes(term)) ||
                (prog.primaryContact && prog.primaryContact.toLowerCase().includes(term))
            );
        }

        this.allFilteredPrograms = result;
        this.currentPage = 1;
        this.updatePagedPrograms();
    }
    /* ---------------- PAGINATION ---------------- */

    updatePagedPrograms() {
        const start = (this.currentPage - 1) * this.pageSize;
        const end = start + this.pageSize;
        this.filteredPrograms = this.allFilteredPrograms.slice(start, end);
    }

    get totalPages() {
        return Math.ceil(this.allFilteredPrograms.length / this.pageSize) || 1;
    }

    prevPage() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.updatePagedPrograms();
            this.scrollToTop();
        }
    }

    nextPage() {
        if (this.currentPage < this.totalPages) {
            this.currentPage++;
            this.updatePagedPrograms();
            this.scrollToTop();
        }
    }

    get isPrevDisabled() {
        return this.currentPage === 1;
    }

    get isNextDisabled() {
        return this.currentPage === this.totalPages;
    }

    get selectedFilterLabel() {
        return (
            this.filterOptions.find(opt => opt.value === this.selectedFilter)
                ?.label || 'All Programs'
        );
    }

    get hasPrograms() {
        return this.filteredPrograms && this.filteredPrograms.length > 0;
    }

    /* ---------------- UTIL ---------------- */

    formatDate(dateValue) {
        if (!dateValue) return '';
        const date = new Date(dateValue);
        return date.toLocaleDateString('en-IN', {
            day: '2-digit',
            month: 'short',
            year: 'numeric'
        });
    }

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