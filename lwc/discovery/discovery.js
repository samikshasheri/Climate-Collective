import { LightningElement, wire, track } from 'lwc';
import getSchemes from '@salesforce/apex/DiscoveryController.getSchemes';
import getUniqueStates from '@salesforce/apex/DiscoveryController.getUniqueStates';
import getUniqueSectors from '@salesforce/apex/DiscoveryController.getUniqueSectors';
import { NavigationMixin } from 'lightning/navigation';
import isGuest from '@salesforce/user/isGuest';

export default class DiscoverySchemeList extends NavigationMixin(LightningElement) {

    isGuestUser = isGuest;  

    @track allSchemes = [];
    @track filteredSchemes = [];
    @track pagedSchemes = [];

    @track stateOptions = [];
    @track sectorOptions = [];

    initialLoading = true;

    searchKeyword = '';
    selectedState = '';
    selectedSector = '';

    // dropdown visibility
    showStateDropdown = false;
    showSectorDropdown = false;

    // Show/Hide Clear Filters button
    showClearFilters = false;

    // Pagination
    currentPage = 1;
    pageSize = 9; 

    // -------------------------
    // Wire Methods
    // -------------------------

    @wire(getSchemes)
    wiredSchemes({ data }) {
        if (data) {
            this.allSchemes = data;
            this.filteredSchemes = data;
            this.updatePagedSchemes();
             this.initialLoading = false;
        }
    }

    @wire(getUniqueStates)
    wiredStates({ data }) {
        if (data) this.stateOptions = data;
    }

    @wire(getUniqueSectors)
    wiredSectors({ data, error }) {
        if (data) {
            this.sectorOptions = data;
        } else if (error) {
           
        }
    }
    
 // -------------------------
    // Dynamic CSS Classes for Arrow Rotation
    // -------------------------

    get stateHeadingClass() {
        return this.showStateDropdown ? 'filter-heading open' : 'filter-heading';
    }

    get sectorHeadingClass() {
        return this.showSectorDropdown ? 'filter-heading open' : 'filter-heading';
    }
    // -------------------------
    // Navigation Methods
    // -------------------------

openRecord(event) {
    const recordId = event.currentTarget.dataset.id;
    if (recordId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'Discovery__c',
                actionName: 'view'
            }
        });
    }
}

openPolicy(event) {
    event.stopPropagation(); 
    const url = event.currentTarget.dataset.link;
    if (url) window.open(url, "_blank");
}

get showNoData() {
    return !this.initialLoading && this.filteredSchemes.length === 0;
}

    // -------------------------
    // viewdetails button
    // -------------------------

    handleViewDetails(event) {
        event.stopPropagation(); 
        const recordId = event.currentTarget.dataset.id;
        const fileUrl = event.currentTarget.dataset.file;

        //  IF file exists → open file
        if (fileUrl && fileUrl.trim() !== '') {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/file?recordId=${recordId}`
            }
        });
        return;
        }

        //  ELSE → open record
        if (recordId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: recordId,
                    objectApiName: 'Discovery_Hub__c',
                    actionName: 'view'
                }
            });
        }
    }
    // -------------------------
    // Search & Filter
    // -------------------------

    handleSearchChange(event) {
        this.searchKeyword = event.target.value.toLowerCase();
        this.applyAllFilters();
    }
toggleStateDropdown(event) {
    event.stopPropagation();
    this.showStateDropdown = !this.showStateDropdown;
    this.showSectorDropdown = false;
}

   toggleSectorDropdown(event) {
    event.stopPropagation();
    this.showSectorDropdown = !this.showSectorDropdown;
    this.showStateDropdown = false;
}

    handleStateSelect(event) {
    event.stopPropagation();
    this.selectedState = event.currentTarget.dataset.value || '';
    this.showStateDropdown = false;
    this.showClearFilters = (this.selectedState || this.selectedSector);
    this.applyAllFilters();
}

    handleSectorSelect(event) {
    event.stopPropagation();
    this.selectedSector = event.currentTarget.dataset.value || '';
    this.showSectorDropdown = false;
    this.showClearFilters = (this.selectedState || this.selectedSector);
    this.applyAllFilters();
}
   applyAllFilters() {
    let tempList = [...this.allSchemes];

    const selectedState = this.selectedState?.trim().toLowerCase();
    const selectedSector = this.selectedSector?.trim().toLowerCase();
    const searchKey = this.searchKeyword?.trim().toLowerCase();

    //  Search filter
    if (searchKey) {
        tempList = tempList.filter(sc =>
            sc.Name && sc.Name.toLowerCase().includes(searchKey)
        );
    }

    // State filter (independent)
    if (selectedState) {
        tempList = tempList.filter(sc =>
            sc.Geography__c &&
            sc.Geography__c.trim().toLowerCase() === selectedState
        );
    }

   //  Sector filter (MULTI-SELECT PICKLIST)
if (selectedSector) {
    tempList = tempList.filter(sc => {
        if (!sc.Focus_Sector__c) return false;

        const sectors = sc.Focus_Sector__c
            .split(';')
            .map(s => s.trim().toLowerCase());

        return sectors.includes(selectedSector);
    });
}


    this.filteredSchemes = tempList;
    this.currentPage = 1;
    this.updatePagedSchemes();
}


    // -------------------------
    //  Filter Headings
    // -------------------------

    get stateHeading() {
        return this.selectedState ? this.selectedState : 'All Geography';
    }

    get sectorHeading() {
        return this.selectedSector ? this.selectedSector : 'All Sectors';
    }

    get pagedSchemesWithTags() {
        return this.pagedSchemes.map(sc => {
            const allTags = sc.Beneficiary_Type__c
                ? sc.Beneficiary_Type__c.split(';').map(t => t.trim()).filter(Boolean)
                : [];
            const firstTag = allTags[0] || '';
            const remaining = allTags.length > 1 ? allTags.length - 1 : 0;
            return { ...sc, firstTag, remainingTags: remaining };
        });
    }

    clearAllFilters() {
        this.selectedState = '';
        this.selectedSector = '';
        this.searchKeyword = '';
        this.showClearFilters = false;
        this.applyAllFilters();
    }

    // -------------------------
    //  Pagination Methods
    // -------------------------

    updatePagedSchemes() {
        const start = (this.currentPage - 1) * this.pageSize;
        const end = start + this.pageSize;
        this.pagedSchemes = this.filteredSchemes.slice(start, end);
    }

    get totalPages() {
        return Math.ceil(this.filteredSchemes.length / this.pageSize);
    }

    prevPage() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.updatePagedSchemes();
        }
    }

    nextPage() {
        if (this.currentPage < this.totalPages) {
            this.currentPage++;
            this.updatePagedSchemes();
        }
    }

    get isPrevDisabled() {
        return this.currentPage === 1;
    }

    get isNextDisabled() {
        return this.currentPage === this.totalPages;
    }

    get startIndex() {
        return ((this.currentPage - 1) * this.pageSize) + 1;
    }

    get endIndex() {
        const end = this.currentPage * this.pageSize;
        return end > this.filteredSchemes.length ? this.filteredSchemes.length : end;
    }
    connectedCallback() {
    this._handleOutsideClick = this.handleOutsideClick.bind(this);
    document.addEventListener('click', this._handleOutsideClick);
}

disconnectedCallback() {
    document.removeEventListener('click', this._handleOutsideClick);
}
handleOutsideClick(event) {
    const path = event.composedPath();
    const stateDropdown = this.template.querySelector('.state-dropdown');
    const sectorDropdown = this.template.querySelector('.sector-dropdown');
    const clickedInsideState =
        stateDropdown && path.includes(stateDropdown);
    const clickedInsideSector =
        sectorDropdown && path.includes(sectorDropdown);
    if (!clickedInsideState && !clickedInsideSector) {
        this.showStateDropdown = false;
        this.showSectorDropdown = false;
    }
}



    
}