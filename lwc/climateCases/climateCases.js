import { LightningElement, wire, track } from 'lwc';
import getCases from '@salesforce/apex/CaseHistoryController.getCases';
import getInternalComments from '@salesforce/apex/CaseController.getInternalComments';
import addCaseComment from '@salesforce/apex/CaseController.createCaseComment';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import USER_ID from '@salesforce/user/Id';
import TIME_ZONE from '@salesforce/i18n/timeZone';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';



export default class CaseList extends NavigationMixin(LightningElement) {
    showBackButton = false;
    userTimeZone = TIME_ZONE;
    @track cases = [];
    @track filteredCases = [];
    @track internalComments = [];

    @track selectedCase = null;
    @track filter = 'All';

    @track isLoading = true;
    @track sessionExpired = false;
    @track errorMessage = '';

    @track newCommentBody = '';
    @track isPostingComment = false;

    allowedFormats = [
        'bold', 'italic', 'underline',
        'strike', 'list', 'indent', 'outdent',
        'link', 'clean'
    ];

connectedCallback() {
    this.sessionTimer = setTimeout(() => {
        if (this.isLoading) {
            this.sessionExpired = true;
            this.isLoading = false;
            this.errorMessage = 'Your session has expired. Please log in again.';
        }
    }, 10000); 

    this.loadCases();
}

async loadCases() {
    try {
        const data = await getCases();
        clearTimeout(this.sessionTimer);

        this.cases = data.map(cs => ({
            ...cs,
            CreatedDate: cs.CreatedDate ? cs.CreatedDate.split('T')[0] : null,
    LastModifiedDate: cs.LastModifiedDate ? cs.LastModifiedDate.split('T')[0] : null,
            Subject: cs.Subject || 'Untitled Case',
            Type: cs.Type || 'General',
            Reason: cs.Reason || '',
            Description: cs.Description || '',
            InternalComments: cs.InternalComments__c || '',
            statusClass: this.getStatusClass(cs.Status),
            cardClass: 'case-card'
        }));

        this.applyFilter();
        this.isLoading = false;
    } catch (error) {
        clearTimeout(this.sessionTimer);
        this.sessionExpired = true;
        this.errorMessage = 'Your session has expired. Please log in again.';
        this.isLoading = false;
    }
}

    handleRelogin() {
    window.location.href = '/login';
}


    tabs = [
        { label: 'All', value: 'All' },
        { label: 'Active', value: 'Active' },
        { label: 'Escalated', value: 'At risk' },
        { label: 'On Hold', value: 'Monitoring' },
        { label: 'Closed', value: 'Closed' }
    ];

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference?.state?.c__fromPage === 'Profile') {
            this.showBackButton = true;
        }
    }

    handleBackClick() {
        // Build the URL dynamically with the current user's ID
        const profileUrl = `/profile/${USER_ID}`;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: profileUrl
            }
        });
    }

    @wire(getCases)
    wiredCases({ error, data }) {
        if (data) {
            this.cases = data.map(cs => ({
                ...cs,
                CreatedDate: cs.CreatedDate ? cs.CreatedDate.split('T')[0] : null,
                LastModifiedDate: cs.LastModifiedDate ? cs.LastModifiedDate.split('T')[0] : null,

                Subject: cs.Subject || 'Untitled Case',
                Type: cs.Type || 'General',
                Reason: cs.Reason || '',
                Description: cs.Description || '',
                InternalComments: cs.InternalComments__c || '',
                statusClass: this.getStatusClass(cs.Status),
                cardClass: 'case-card'
            }));
            this.applyFilter();
        } else if (error) {
            
        }
    }
    handleCommentChange(event) {
    this.newCommentBody = event.target.value;
}

async handlePostComment() {
    try {
        if (!this.selectedCase?.Id) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'No case selected',
                    message: 'Please select a case before posting a comment.',
                    variant: 'warning'
                })
            );
            return;
        }
        const plainText = (this.newCommentBody || '')
            .replace(/<[^>]*>/g, '')
            .replace(/&nbsp;/g, ' ')
            .trim();

        if (!plainText) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Comment required',
                    message: 'Please enter a comment before posting.',
                    variant: 'warning'
                })
            );
            return;
        }
        this.isPostingComment = true;
            await addCaseComment({
            caseId: this.selectedCase.Id,
            commentBody: plainText
        });
        this.newCommentBody = '';
        this.internalComments = await getInternalComments({ caseId: this.selectedCase.Id });
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Comment posted successfully.',
                variant: 'success'
            })
        );
    } catch (error) {
        const message =
            error?.body?.message ||
            error?.message ||
            'Unable to post comment. Please try again.';

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message,
                variant: 'error'
            })
        );
    } finally {
        this.isPostingComment = false;
    }
}
    get hasCases() {
        return this.filteredCases && this.filteredCases.length > 0;
    }
    getStatusClass(status) {
        switch (status) {
            case 'New':
            case 'Working':
            case 'In Progress':
            case 'Escalated':
            case 'On Hold':
            case 'Waiting for Customer':
            case 'Response Received':
                return 'badge badge-status-active';
            case 'Closed':
            case 'Merged':
                return 'badge badge-status-closed';
            default:
                return 'badge badge-default';
        }
    }

    applyFilter() {
        if (this.filter === 'All') {
            this.filteredCases = [...this.cases];
        } else if (this.filter === 'Active') {
            this.filteredCases = this.cases.filter(cs =>
                ['New', 'Working', 'In Progress', 'Escalated', 'On Hold', 'Waiting for Customer', 'Response Received']
                    .includes(cs.Status)
            );
        } else if (this.filter === 'At risk') {
            this.filteredCases = this.cases.filter(cs => cs.Status === 'Escalated');
        } else if (this.filter === 'Monitoring') {
            this.filteredCases = this.cases.filter(cs =>
                ['On Hold', 'Waiting for Customer', 'Response Received'].includes(cs.Status)
            );
        } else if (this.filter === 'Closed') {
            this.filteredCases = this.cases.filter(cs =>
                ['Closed', 'Merged'].includes(cs.Status)
            );
        }
        this.tabs = this.tabs.map(tab => {
            let count = 0;
            if (tab.value === 'All') {
                count = this.cases.length;
            } else if (tab.value === 'Active') {
                count = this.cases.filter(cs =>
                    ['New', 'Working', 'In Progress', 'Escalated', 'On Hold', 'Waiting for Customer', 'Response Received']
                        .includes(cs.Status)
                ).length;
            } else if (tab.value === 'At risk') {
                count = this.cases.filter(cs => cs.Status === 'Escalated').length;
            } else if (tab.value === 'Monitoring') {
                count = this.cases.filter(cs =>
                    ['On Hold', 'Waiting for Customer', 'Response Received'].includes(cs.Status)
                ).length;
            } else if (tab.value === 'Closed') {
                count = this.cases.filter(cs =>
                    ['Closed', 'Merged'].includes(cs.Status)
                ).length;
            }

            return {
                ...tab,
                className: this.filter === tab.value ? 'tab active' : 'tab',
                count
            };
        });

        //  Clear selection whenever filter is applied
        this.selectedCase = null;
    }

    handleFilterChange(event) {
        this.filter = event.currentTarget.dataset.value;
        this.applyFilter();
    }

    async handleSelectCase(event) {
    const caseId = event.currentTarget.dataset.id;
    this.selectedCase = this.filteredCases.find(cs => cs.Id === caseId);
    this.filteredCases = this.filteredCases.map(cs => ({
        ...cs,
        cardClass: cs.Id === caseId ? 'case-card selected' : 'case-card'
    }));

    // Load internal comments
    try {
        this.internalComments = await getInternalComments({ caseId });
    } catch (error) {
        
        this.internalComments = [];
    }
  }


    handleSearch(event) {
        const searchTerm = event.target.value.toLowerCase();

        // Filter only inside current filter set, not entire cases
        let baseList = [];
        if (this.filter === 'All') {
            baseList = this.cases;
        } else {
            this.applyFilter(); 
            baseList = this.filteredCases;
        }

        this.filteredCases = baseList.filter(cs =>
            (cs.Subject && cs.Subject.toLowerCase().includes(searchTerm)) ||
            (cs.Description && cs.Description.toLowerCase().includes(searchTerm)) ||
            (cs.CaseNumber && cs.CaseNumber.toString().includes(searchTerm))
        );

        this.selectedCase = null;


    }

}