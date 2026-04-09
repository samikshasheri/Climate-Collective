import { LightningElement, wire, track, api } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getMosambiEventsforProfile from '@salesforce/apex/EventsController.getMosambiEventsforProfile';
import requestEventDeletion from '@salesforce/apex/EventsController.requestEventDeletion';
import USER_ID from '@salesforce/user/Id';
import EventDefaultImage from '@salesforce/resourceUrl/EventDefaultImage';

const BATCH_SIZE = 4;

export default class MosambiEventsByUser extends NavigationMixin(LightningElement) {
    @track events = [];
    @track error;
    @api isInvestor = false;
    @api isApproved = false;

    isLoading = true;
    initialLoading = true;
    visibleCount = BATCH_SIZE;
    wiredEventsResult;
    recordId = null; 
    currentUserId = USER_ID; 
    isEventFormOpen = false;
    editEventId = null;

    @wire(CurrentPageReference)
    wiredPageReference(ref) {
        if (ref) {
            this.recordId = ref.attributes.recordId || this.currentUserId;
        }
    }

    @wire(getMosambiEventsforProfile, { userId: '$recordId' })
    wiredEvents(result) {        
        this.wiredEventsResult = result;
        this.isLoading = false;

        if (result.data) {
            this.events = result.data.map(event => {
                // Check the approval status from Mosambi_Events__c
                const mosambiApprovalStatus = event.Mosambi_Events__r?.Approval_Status__c;
                const eventDeleteCheckbox = event.Mosambi_Events__r?.Delete_Event__c;
                const eventOwnerId = event.User__c;
                const isApproved = mosambiApprovalStatus === 'Approved';
                const isRequested = mosambiApprovalStatus === 'Requested';
                const isRejected = mosambiApprovalStatus === 'Rejected';
                const isOwner = this.currentUserId === eventOwnerId;
                const isDeletionRequested = isRequested && eventDeleteCheckbox === true;
                const isEditRequested = isRequested && eventDeleteCheckbox === false;
                
                return {
                    ...event,
                    eventFormatBadges: event.Event_Format__c
                        ? event.Event_Format__c.split(';').map(v => v.trim())
                        : null,
                    eventType: event.Event_Type__c
                        ? event.Event_Type__c.split(';').join(', ')
                        : null,
                    formattedDate: this.formatDate(event.Start_Date_and_Time__c),
                    imageUrl: event.Profile_Image_Download_Url__c || EventDefaultImage,
                    showActions: isOwner,
                    canEdit: (isApproved || isRejected) && isOwner,
                    canDelete: (isApproved || isRejected) && isOwner,
                    isUnderApproval: isRequested,
                    isDeletionRequested: isDeletionRequested,
                    isEditRequested: isEditRequested,
                    approvalStatusBadge: this.getApprovalStatusBadge(mosambiApprovalStatus, eventDeleteCheckbox),
                    mosambiApprovalStatus: mosambiApprovalStatus,
                    eventDeleteCheckbox: eventDeleteCheckbox,
                    isOwner: isOwner,
                    approvalStatusBadge: isOwner
                ? this.getApprovalStatusBadge(mosambiApprovalStatus, eventDeleteCheckbox)
                : null
                 };
            });
            this.error = undefined;
            this.initialLoading = false;
        } else if (result.error) {
            this.error = result.error;
            this.events = [];
            this.initialLoading = false;
        }
    }

    getApprovalStatusBadge(status, deleteCheckbox) {
                if (status === 'Requested' && deleteCheckbox === true) {
            return { label: 'Deletion Pending', class: 'status-deletion-pending' };
        }
        
        const statusMap = {
            'Approved': { label: 'Approved', class: 'status-approved' },
            'Requested': { label: 'Under Review', class: 'status-requested' },
            'Rejected': { label: 'Rejected', class: 'status-rejected' },
            'Draft': { label: 'Draft', class: 'status-draft' }
        };
        return statusMap[status] || { label: status, class: 'status-default' };
    }
    get hasEvents() {
        return this.events.length > 0;
    }

    get visibleEvents() {
        return this.events.slice(0, this.visibleCount);
    }

    get showViewMore() {
        return this.visibleCount < this.events.length;
    }

    handleViewMore() {
        this.visibleCount += BATCH_SIZE;
    }

    /* ========= LIST EVENT BUTTON ========= */

    get showListEventButton() {
        const profileId15 = this.recordId?.substring(0, 15);
        const currentId15 = this.currentUserId?.substring(0, 15);
        const isOwnProfile = profileId15 === currentId15;

        if (!isOwnProfile) return false;

        // If investor, must also be approved
        if (this.isInvestor) {
            return this.isApproved === true;
        }

        // Non-investors who own the profile can see the button
        return true;  
    }

    openEventForm() {
        this.editEventId = null;
        this.isEventFormOpen = true;
    }

    closeEventForm() {
        this.isEventFormOpen = false;
        this.editEventId = null;
    }

    formatDate(dateString) {
        if (!dateString) return '';
        const date = new Date(dateString);
        return date.toLocaleDateString('en-US', {
            year: 'numeric',
            month: 'short',
            day: 'numeric'
        });
    }

    /* ========= NAVIGATION ========= */

    handleRegisterClick(event) {
        event.stopPropagation();
        const url = event.currentTarget.dataset.url;
        if (url) {
            window.open(url, '_blank');
        }
    }

    openEventRecord(event) {
        const recordId = event.currentTarget.dataset.id;
        
        if (!recordId) {
            return;
        }

        // Prevent default event behavior
        event.stopPropagation();
        event.preventDefault();

        const eventData = this.events.find(e => e.Id === recordId);

        try {
            // Direct URL navigation - most reliable for Experience Cloud
            const currentPath = window.location.pathname;
            const currentUrl = window.location.href;
            
            
            // Determine if we're in a community
            let detailUrl;
            if (currentPath.includes('/s/')) {
                const baseUrl = currentUrl.split('/s/')[0];
                detailUrl = `${baseUrl}/s/detail/${recordId}`;
            } else {
                detailUrl = `/detail/${recordId}`;
            }
            
            
            // Use setTimeout to avoid promise issues
            setTimeout(() => {
                window.location.href = detailUrl;
            }, 0);
            
        } catch (error) {
            
            this.showToast(
                'Navigation Error', 
                'Unable to view event details. Please try again.', 
                'error'
            );
        }
    }

    handleEdit(event) {
        event.stopPropagation();
        const recordId = event.currentTarget.dataset.id;
        
        const eventData = this.events.find(e => e.Id === recordId);
        
        if (!eventData) {
            return;
        }


        if (!eventData.isOwner) {
            this.showToast(
                'Access Denied', 
                'You do not have permission to edit this event. Only the event creator can make changes.', 
                'error'
            );
            return;
        }

        if (!eventData.canEdit) {
            if (eventData.isDeletionRequested) {
                this.showToast(
                    'Deletion Pending', 
                    'This event has a pending deletion request under review. You cannot edit it until the deletion request is processed.', 
                    'info'
                );
            } else if (eventData.isEditRequested) {
                this.showToast(
                    'Edit Under Review', 
                    'This event has pending changes under review by the approval team. You cannot make additional edits until the current changes are approved.', 
                    'info'
                );
            } else {
                this.showToast(
                    'Cannot Edit', 
                    'This event cannot be edited at this time. Only approved events can be modified.', 
                    'warning'
                );
            }
            return;
        }
        
        if (recordId) {
            this.editEventId = recordId;
            this.isEventFormOpen = true;
        }
    }

    /* ========= DELETE FUNCTIONALITY ========= */

    handleDelete(event) {
        event.stopPropagation();
        const recordId = event.currentTarget.dataset.id;
        const eventName = event.currentTarget.dataset.name;
        
        const eventData = this.events.find(e => e.Id === recordId);

        if (!eventData) {
            return;
        }


        if (!eventData.isOwner) {
            this.showToast(
                'Access Denied', 
                'You do not have permission to delete this event. Only the event creator can delete it.', 
                'error'
            );
            return;
        }

        if (!eventData.canDelete) {
            if (eventData.isDeletionRequested) {
                this.showToast(
                    'Deletion Already Requested', 
                    'This event already has a pending deletion request under review.', 
                    'info'
                );
            } else if (eventData.isEditRequested) {
                this.showToast(
                    'Edit Under Review', 
                    'This event has pending changes under review. You cannot request deletion until the current changes are processed.', 
                    'info'
                );
            } else {
                this.showToast(
                    'Cannot Delete', 
                    'This event cannot be deleted at this time.', 
                    'warning'
                );
            }
            return;
        }

        if (confirm(`Are you sure you want to request deletion of "${eventName}"? This will be sent for approval.`)) {
            this.isLoading = true;
            
            requestEventDeletion({ eventId: recordId })
                .then(() => {
                    this.showToast(
                        'Deletion Requested', 
                        `Deletion request for "${eventName}" has been submitted for approval.`, 
                        'success'
                    );
                    
                    return refreshApex(this.wiredEventsResult);
                })
                .then(() => {
                    this.isLoading = false;
                })
                .catch(error => {
                    this.showToast('Error', this.getErrorMessage(error), 'error');
                    this.isLoading = false;
                });
        } else {
        }
    }

    /* ========= EVENT CREATED/UPDATED HANDLER ========= */

    handleEventCreated(event) {
        this.isLoading = true;
        refreshApex(this.wiredEventsResult)
            .then(() => {
                this.isLoading = false;
            })
            .catch(error => {
                this.isLoading = false;
            });
    }

    /* ========= TOAST NOTIFICATION ========= */

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant
        });
        this.dispatchEvent(event);
    }

    getErrorMessage(error) {
        let errorMsg = 'An unknown error occurred';
        
        if (error.body && error.body.message) {
            errorMsg = error.body.message;
        } else if (error.message) {
            errorMsg = error.message;
        }
        
        return errorMsg;
    }

    get emptyStateMessage() {
        return 'No upcoming events at the moment.';
    }
}