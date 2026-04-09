import { LightningElement, wire, track } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getActiveProgramsForUser from '@salesforce/apex/AccelerationProgramController.getActiveProgramsforProfile';
import deleteProgram from '@salesforce/apex/AccelerationProgramController.deleteProgram';
import USER_ID from '@salesforce/user/Id';
import ActiveProgramDefaultImage from '@salesforce/resourceUrl/ActiveProgramDefaultImage';

const BATCH_SIZE = 4;

export default class ActiveProgramsByUser extends NavigationMixin(LightningElement) {
    @track programs = [];
    @track error;
    @track isEditModalOpen = false;
    @track programToEdit = null;
    @track isDeleteModalOpen = false;
    @track programToDelete = null;


    isLoading = true;
    initialLoading = true;
    visibleCount = BATCH_SIZE;
    wiredProgramsResult;

    currentUserId = USER_ID;
    recordId;

    @wire(CurrentPageReference)
    wiredPageReference(ref) {
        if (ref) {
            this.recordId = ref.attributes.recordId || this.currentUserId;
        }
    }

   @wire(getActiveProgramsForUser, { userId: '$recordId' })
wiredPrograms(result) {
    this.wiredProgramsResult = result;
    this.isLoading = false;

    if (result.data) {
        this.programs = result.data.map(program => ({
            ...program,
            programTypeBadges: program.Program_Type__c
                ? program.Program_Type__c.split(';').map(v => {
                    const trimmed = v.trim();
                    return trimmed.toLowerCase() === 'other' && program.Other_Program_Type__c
                        ? program.Other_Program_Type__c.trim()
                        : trimmed;
                })
                : null,
            focusArea: program.Industry_Focus_Area__c
                ? program.Industry_Focus_Area__c.split(';').map(v => {
                    const trimmed = v.trim();
                    return trimmed.toLowerCase() === 'other' && program.Other_Industry_Focus_Area__c
                        ? program.Other_Industry_Focus_Area__c.trim()
                        : trimmed;
                }).join(', ')
                : null,
            formattedDate: this.formatDate(program.Last_Date_To_Apply__c),
            imageUrl: program.Program_Logo_Download_Url__c || ActiveProgramDefaultImage,
            Geographic_Scope__CountryCode__s: program.Geographic_Scope__CountryCode__s,
            Geographic_Scope__StateCode__s: program.Geographic_Scope__StateCode__s
        }));
        this.error = undefined;
        this.initialLoading = false;
    } else if (result.error) {
        this.error = result.error;
        this.programs = [];
        this.initialLoading = false;
    }
}

    /* ========= EDIT FUNCTIONALITY ========= */

    handleEdit(event) {
        event.stopPropagation();
        const programId = event.currentTarget.dataset.id;
        const program = this.programs.find(p => p.Id === programId);

        if (program) {
            this.programToEdit = program;
            this.isEditModalOpen = true;
        }
    }

    handleCloseEditModal() {
        this.isEditModalOpen = false;
        this.programToEdit = null;
    }

    handleProgramUpdated() {
        this.isEditModalOpen = false;
        this.programToEdit = null;
        return refreshApex(this.wiredProgramsResult);
    }

    /* ========= DELETE FUNCTIONALITY ========= */

    handleDelete(event) {
        event.stopPropagation();
        const programId = event.currentTarget.dataset.id;
        const program = this.programs.find(p => p.Id === programId);

        if (program) {
            this.programToDelete = program;
            this.isDeleteModalOpen = true;
        }
    }

    handleCancelDelete() {
        this.isDeleteModalOpen = false;
        this.programToDelete = null;
    }

    handleConfirmDelete() {
        if (!this.programToDelete) return;

        const programId = this.programToDelete.Id;

        deleteProgram({ programId: programId })
            .then(() => {
                // Show success message
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Program deleted successfully',
                        variant: 'success'
                    })
                );

                // Close modal and refresh list
                this.isDeleteModalOpen = false;
                this.programToDelete = null;
                return refreshApex(this.wiredProgramsResult);
            })
            .catch(error => {
                // Show error message
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error.body?.message || 'An error occurred while deleting the program',
                        variant: 'error'
                    })
                );

                // Close modal
                this.isDeleteModalOpen = false;
                this.programToDelete = null;
            });
    }

    /* ========= VIEW MORE LOGIC ========= */

    get hasPrograms() {
        return this.programs.length > 0;
    }

    get visiblePrograms() {
        return this.programs.slice(0, this.visibleCount);
    }

    get showViewMore() {
        return this.visibleCount < this.programs.length;
    }

    handleViewMore() {
        this.visibleCount += BATCH_SIZE;
    }

    /* ========= HELPERS ========= */

    formatDate(dateString) {
        if (!dateString) return '';
        const date = new Date(dateString);
        return date.toLocaleDateString('en-US', {
            year: 'numeric',
            month: 'short',
            day: 'numeric'
        });
    }

    handleApplyClick(event) {
        event.stopPropagation();
    }

    openRecord(event) {
       const recordId = event.currentTarget.dataset.id;        
        if (!recordId) {
            return;
        }
        event.stopPropagation();
        event.preventDefault();

        const programData = this.programs.find(e => e.Id === recordId);

        try {
            const currentPath = window.location.pathname;
            const currentUrl = window.location.href;
            let detailUrl;
            if (currentPath.includes('/s/')) {
                const baseUrl = currentUrl.split('/s/')[0];
                detailUrl = `${baseUrl}/s/detail/${recordId}`;
            } else {
                detailUrl = `/detail/${recordId}`;
            }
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

    get emptyStateMessage() {
        return this.recordId === this.currentUserId
            ? 'You have no active programs at the moment.'
            : 'This user has no active programs at the moment.';
    }

    get canEdit() {
        const profileId15 = this.recordId?.substring(0, 15);
        const currentId15 = this.currentUserId?.substring(0, 15);
        return profileId15 === currentId15;
    }
}