import { LightningElement, wire, track } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import getCollaborationPrograms from '@salesforce/apex/AccelerationProgramController.getCollaborationPrograms';
import getCollaborationById from '@salesforce/apex/AccelerationProgramController.getCollaborationById';
import deleteCollaboration from '@salesforce/apex/AccelerationProgramController.deleteCollaboration';
import USER_ID from '@salesforce/user/Id';
import ActiveProgramDefaultImage from '@salesforce/resourceUrl/ActiveProgramDefaultImage';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const BATCH_SIZE = 4;

export default class CollaborationsByUser extends NavigationMixin(LightningElement) {
    @track programs = [];
    @track error;
    @track isDeleteModalOpen = false;
    @track collaborationToDelete = null;

    initialLoading = true; 

    isLoading = true;
    visibleCount = BATCH_SIZE;
    isEditMode = false;
    editingCollaborationId = null;
    editingCollaborationData = null;

    currentUserId = USER_ID;
    recordId;
    wiredProgramsResult;

    @wire(CurrentPageReference)
    wiredPageReference(ref) {
        if (ref) {
            this.recordId = ref.attributes.recordId || this.currentUserId;
        }
    }

    @wire(getCollaborationPrograms, { userId: '$recordId' })
    wiredPrograms(result) {
        this.wiredProgramsResult = result;
        this.isLoading = false;

        if (result.data) {
            this.programs = result.data.map(program => ({
                ...program,
                collaborationTypeBadges: program.Collaboration_Type__c
                    ? program.Collaboration_Type__c.split(';').map(v => {
                        const trimmed = v.trim();
                        return trimmed.toLowerCase() === 'other' && program.Other_Collaboration_Type__c
                            ? program.Other_Collaboration_Type__c.trim()
                            : trimmed;
                    })
                    : null,
                programTypeBadges: program.Program_Type__c
                    ? program.Program_Type__c.split(';').map(v => {
                        const trimmed = v.trim();
                        return trimmed.toLowerCase() === 'other' && program.Other_Program_Type__c
                            ? program.Other_Program_Type__c.trim()
                            : trimmed;
                    })
                    : null,
                eligiblePartners: program.Eligible_Partner_Types__c
                    ? program.Eligible_Partner_Types__c.split(';').join(', ')
                    : null,
                imageUrl: program.Program_Logo_Download_Url__c || ActiveProgramDefaultImage,
                canEdit: this.canEditProgram(program)
            }));
            this.error = undefined;
             this.initialLoading = false;
        } else if (result.error) {
            this.error = result.error;
            this.programs = [];
             this.initialLoading = false;
        }
    }

    /* ========= PERMISSION CHECK ========= */

    canEditProgram(program) {
        const programOwnerId15 = program.OwnerId?.substring(0, 15);
        const currentUserId15 = this.currentUserId?.substring(0, 15);
        const profileId15 = this.recordId?.substring(0, 15);
        return profileId15 === currentUserId15 && programOwnerId15 === currentUserId15;
    }

    get canEdit() {
        const profileId15 = this.recordId?.substring(0, 15);
        const currentId15 = this.currentUserId?.substring(0, 15);
        return profileId15 === currentId15;
    }

    /* ========= DISPLAY LOGIC ========= */

    get hasPrograms() {
        return this.programs.length > 0;
    }

    get visiblePrograms() {
        return this.programs.slice(0, this.visibleCount);
    }

    get showViewMore() {
        return this.visibleCount < this.programs.length;
    }

    get emptyStateMessage() {
        return this.recordId === this.currentUserId
            ? 'You have no collaboration programs at the moment.'
            : 'This user has no collaboration programs at the moment.';
    }

    handleViewMore() {
        this.visibleCount += BATCH_SIZE;
    }

    handleLinkClick(event) {
        event.stopPropagation();
    }

    openRecord(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;

        event.stopPropagation();
        event.preventDefault();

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
            this.showToast('Navigation Error', 'Unable to view event details. Please try again.', 'error');
        }
    }

    /* ========= EDIT FUNCTIONALITY ========= */

    async handleEditClick(event) {
        event.stopPropagation();
        const collaborationId = event.currentTarget.dataset.id;

        if (!collaborationId) return;

        try {
            this.isLoading = true;
            this.editingCollaborationId = collaborationId;

            const fullData = await getCollaborationById({ collaborationId });

            if (fullData) {
                this.editingCollaborationData = this.mapCollaborationToFormData(fullData);
                this.isEditMode = true;
            }
        } catch (error) {
            this.showToast('Error', 'Failed to load collaboration details', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    mapCollaborationToFormData(collaboration) {
        return {
            programId: collaboration.Id,
            programName: collaboration.Name || '',
            programType: collaboration.Program_Type__c
                ? collaboration.Program_Type__c.split(';').map(v => v.trim())
                : [],
            otherProgramType: collaboration.Other_Program_Type__c || '',
            otherCollaborationType: collaboration.Other_Collaboration_Type__c || '',
            description: collaboration.Description_of_Program__c || '',
            objectives: collaboration.Objectives_of_Program__c || '',
            scopeOfWork: collaboration.Scope_of_Work__c || '',
            eligiblePartnerTypes: collaboration.Eligible_Partner_types__c || '',
            expertiseNeeded: collaboration.Expertise_needed__c || '',
            street: collaboration.Geographic_Scope__Street__s || '',
            city: collaboration.Geographic_Scope__City__s || '',
            geoState: collaboration.Geographic_Scope__StateCode__s || '',
            postalCode: collaboration.Geographic_Scope__PostalCode__s || '',
            geoCountry: collaboration.Geographic_Scope__CountryCode__s || '',
            prerequisites: collaboration.Prerequisites__c || '',
            collaborationType: collaboration.Collaboration_Type__c
                ? collaboration.Collaboration_Type__c.split(';').map(v => v.trim())
                : [],
            contactPerson: collaboration.Primary_Contact_Person__c || '',
            designation: collaboration.Designation__c || '',
            email: collaboration.Email_ID__c || '',
            linkedin: collaboration.Linkedin_profile__c || '',
            phone: collaboration.Phone_no__c || '',
            socialMedia: collaboration.Social_media_links__c || '',
            existingLogoUrl: collaboration.Program_Logo_Download_Url__c || '',
            logo: { fileName: '', contentVersionId: '' },
            brochure: { fileName: '', contentVersionId: '' },
            application: { fileName: '', contentVersionId: '' }
        };
    }

    handleCloseEdit() {
        this.isEditMode = false;
        this.editingCollaborationId = null;
        this.editingCollaborationData = null;
    }

    async handleCollaborationUpdated() {
        this.isEditMode = false;
        this.editingCollaborationId = null;
        this.editingCollaborationData = null;
        await refreshApex(this.wiredProgramsResult);
    }

    /* ========= DELETE FUNCTIONALITY ========= */

    handleDeleteClick(event) {
        event.stopPropagation();
        const collaborationId = event.currentTarget.dataset.id;
        const collaboration = this.programs.find(p => p.Id === collaborationId);

        if (collaboration) {
            this.collaborationToDelete = collaboration;
            this.isDeleteModalOpen = true;
        }
    }

    handleCancelDelete() {
        this.isDeleteModalOpen = false;
        this.collaborationToDelete = null;
    }

    handleConfirmDelete() {
        if (!this.collaborationToDelete) return;

        const collaborationId = this.collaborationToDelete.Id;

        deleteCollaboration({ collaborationId })
            .then(() => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Success',
                    message: 'Collaboration deleted successfully',
                    variant: 'success'
                }));
                this.isDeleteModalOpen = false;
                this.collaborationToDelete = null;
                return refreshApex(this.wiredProgramsResult);
            })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: error.body?.message || 'An error occurred while deleting the collaboration',
                    variant: 'error'
                }));
                this.isDeleteModalOpen = false;
                this.collaborationToDelete = null;
            });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}