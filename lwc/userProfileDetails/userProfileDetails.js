import { LightningElement, api, track, wire } from 'lwc';
import { MessageContext, subscribe, unsubscribe } from 'lightning/messageService';
import { CurrentPageReference } from 'lightning/navigation';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import Id from '@salesforce/user/Id';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import ACCELERATION_OBJECT from '@salesforce/schema/Acceleration_programs__c';

import getCurrentUserProfile from "@salesforce/apex/ProfileDetailsController.getCurrentUserProfile";
import getConnectionCounts from "@salesforce/apex/ProfileDetailsController.getConnectionCounts";
import uploadProfilePic from "@salesforce/apex/ProfileDetailsController.uploadProfilePic";
import updateBannerPhotoUrl from "@salesforce/apex/ProfileDetailsController.updateBannerPhotoUrl";
import updateUserProfile from "@salesforce/apex/ProfileDetailsController.updateUserProfile";
import followUser from "@salesforce/apex/ProfileDetailsController.followUser";
import UnfollowUser from "@salesforce/apex/ProfileDetailsController.UnfollowUser";
import getGroupsCount from "@salesforce/apex/ProfileDetailsController.getGroupsCount";
import getFilesCount from "@salesforce/apex/ProfileDetailsController.getFilesCount";
import getCasesCreatedByUserCount from "@salesforce/apex/ProfileDetailsController.getCasesCreatedByUserCount";
import getUserRolesMethod from "@salesforce/apex/ProfileDetailsController.getUserRolesMethod";

import ROLE_CHANNEL from "@salesforce/messageChannel/roleChannel__c";
import { showToast, validateForm } from 'c/utility';

export default class ProfileHeader extends NavigationMixin(LightningElement) {

    @track user = {
        firstName: '',
        lastName: '',
        name: '',
        email: '',
        aboutMe: '',
        profileImageUrl: '',
        backgroundProfilePic: '',
        address: '',
        self: false,
        isFollower: false,
        isFollowing: false,
        isApproved: true
    };
    wiredUserProfileDetails;
    followBtnText = '';
    @track followersCount;
    @track followingCount;
    @track followersDetails = [];
    @track followingDetails = [];
    @track cases = [];
    @track files = [];
    @track roleBadges = [];
    @track groupsCount = 0;
    @track filesCount = 0;
    @track casesCount = 0;
    showGuestModal = false;
    currentUserId = Id;
    isLoading = false;
    isOpen = false;
    isCoverImage = false;
    @track isUploadModalOpen = false;
    @track selectedModalTitle = '';
    subscription = null;
    selectedFile;
    @track isAboutMeExpanded = false;
    @track isExpanded = false;
    truncatedText = '';
    MAX_ABOUTUS_LENGTH = 150
    @track isDialogOpen = false;
    @track isDialog2Open = false;
    @track recordId;
    @track form;
    primaryRole = '';
    @wire(MessageContext)
    messageContext;

    @wire(CurrentPageReference)
    wiredPageReference(currentPageReference) {
        if (currentPageReference?.attributes?.recordId) {
            const newId = currentPageReference.attributes.recordId;
            if (this.recordId !== newId) {
                this.recordId = newId;
                this.user = {};
                this.isLoading = true;
                this.followBtnText = '';
            }
        }
    }

    wiredRolesResult;
    @wire(getUserRolesMethod, { userId: '$recordId' })
    wiredRoles(result) {
        this.wiredRolesResult = result;
        if (result.data) {
            if (result.data.success && result.data.data) {
                const uniqueRoles = new Map();
                result.data.data.forEach(r => {
                    uniqueRoles.set(r.role, r);
                });

                this.roleBadges = [...uniqueRoles.values()].map(r => ({
                    label: r.role,
                    isPrimary: r.isPrimary,
                    cssClass: r.isPrimary ? 'role-badge primary' : 'role-badge'
                }));

                if (this.roleBadges.length > 0) {
                    this.primaryRole = this.roleBadges[0].label;
                }
            } else if (!result.data.success) {
                this.roleBadges = [];
                this.primaryRole = '';
                console.error('Error loading roles', result.data.message);
            }
        }
        if (result.error) {
            console.error('Error loading roles', result.error);
        }
    }

    get isAboutUsLong() {
        return this.user.aboutMe &&
            this.user.aboutMe.length > this.MAX_ABOUTUS_LENGTH;
    }

    get showReadMore() {
        return this.isAboutUsLong;
    }

    updateDisplayAboutUsText() {
        if (!this.user.aboutMe) {
            this.truncatedText = '';
            return;
        }

        if (this.isExpanded || !this.isAboutUsLong) {
            console.log('in if');
            this.truncatedText = this.user.aboutMe;
            console.log('truncatedText ', this.truncatedText);
        } else {
            this.truncatedText = this.user.aboutMe.slice(0, this.MAX_ABOUTUS_LENGTH) + '...';
        }
    }

    get readMoreLabel() {
        return this.isExpanded ? 'Read Less' : 'Read More';
    }

    toggleReadMore() {
        this.isExpanded = !this.isExpanded;
        this.updateDisplayAboutUsText();
    }

    get isGuest() {
        return !this.currentUserId;
    }

    @wire(getCurrentUserProfile, { targetId: '$recordId' })
    wriedUserDetails(result) {
        try {
            this.wiredUserProfileDetails = result;
            const { data, error } = result;
            if (data) {
                if (data.success && data.data) {
                    this.user = { ...data.data, name: data.data.firstName + ' ' + data.data.lastName, isApproved: data.data.isApproved };
                    this.updateDisplayAboutUsText();
                    this.isLoading = false;
                    if (!this.user.self) {
                        if (this.user.isFollowing) {
                            this.followBtnText = 'Unfollow';
                        } else if (this.user.isFollower) {
                            this.followBtnText = 'Follow Back';
                        } else {
                            this.followBtnText = 'Follow';
                        }
                    }
                    this.form = { ...this.user };
                    this.loadConnectionCounts();
                    if (this.user.self) {
                        this.loadGroupsCount();
                        this.loadFilesCount();
                        this.loadCasesCount();
                    }
                } else if (!data.success) {
                    this.isLoading = false;
                    console.log(data.message);
                }
            } else if (error) {
                this.isLoading = false;
                console.log(error);
            }
        } catch (error) {
            this.isLoading = false;
            console.log(error);
        }
    }

    get isInvestorBlocked() {
        return (
            this.primaryRole === 'Investor' &&
            this.user.isApproved === false
        );
    }

    countryOptions = [];
    stateOptions = [];
    allStates = [];
    countryToStatesMap = {};
    isStateDisabled = true;

    @wire(getObjectInfo, { objectApiName: ACCELERATION_OBJECT })
    objectInfo;

    @wire(getPicklistValuesByRecordType, {
        objectApiName: ACCELERATION_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.processCountryStatePicklists(data);
        } else if (error) {
            console.error('Error fetching dependent picklist values:', error);
        }
    }

    processCountryStatePicklists(data) {
        const countryFieldInfo = data.picklistFieldValues.Geographic_Scope__CountryCode__s;

        this.countryOptions = countryFieldInfo.values.map(v => ({
            label: v.label,
            value: v.value
        }));

        const stateFieldInfo = data.picklistFieldValues.Geographic_Scope__StateCode__s;

        const controllerValues = stateFieldInfo.controllerValues;
        this.countryToStatesMap = {};

        stateFieldInfo.values.forEach(state => {
            if (state.validFor && Array.isArray(state.validFor)) {
                state.validFor.forEach(controllerIndex => {
                    const countryValue = Object.keys(controllerValues).find(
                        key => controllerValues[key] === controllerIndex
                    );

                    if (countryValue) {
                        if (!this.countryToStatesMap[countryValue]) {
                            this.countryToStatesMap[countryValue] = [];
                        }

                        this.countryToStatesMap[countryValue].push({
                            label: state.label,
                            value: state.value
                        });
                    }
                });
            }
        });
    }

    get showLinkOrganization() {
        return (
            this.user?.self &&
            this.primaryRole &&
            this.primaryRole.toLowerCase() !== 'individuals'
        );
    }

    async handleProfileImageChange(contentVersionId) {
        try {
            const result = await uploadProfilePic({
                contentVersionId: contentVersionId,
                userId: this.recordId
            });

            if (result.success) {
                this.user = {
                    ...this.user,
                    profileImageUrl: result.data
                };
            } else {
                showToast(this, {
                    title: 'Error',
                    message: result.message,
                    variant: 'error'
                });
            }
        } catch (error) {
            console.error('Error updating profile image:', error);
            showToast(this, {
                title: 'Error',
                message: error.body?.message || error.message,
                variant: 'error'
            });
        }
    }

    get dropdownClass() {
        return this.isOpen ? 'dropdown active' : 'dropdown';
    }

    toggleDropdown(event) {
        event.stopPropagation();
        this.isOpen = !this.isOpen;
    }

    stopPropagation(event) {
        event.stopPropagation();
    }

    removeCover() {
        this.isOpen = false;
    }

    handleRoleMessage(message) {
        console.log('message ', JSON.stringify(message));
        if (message.roleAdded) {
            if (message.communityIdentity === 'Investor') return;
            this.roleBadges = [...this.roleBadges, { label: message.communityIdentity, value: message.communityIdentity, cssClass: 'role-badge' }];
        } else if (message.roleDeleted) {
            this.roleBadges = this.roleBadges.filter(role => role.label != message.communityIdentity);
            console.log('filetered roles ', JSON.stringify(this.roleBadges));
        }
    }

    connectedCallback() {
        window.addEventListener('click', this.handleOutsideClick);
        this.subscription = subscribe(this.messageContext, ROLE_CHANNEL, (message) => this.handleRoleMessage(message));
    }

    disconnectedCallback() {
        window.removeEventListener('click', this.handleOutsideClick);
        this.unSubscribeRoleMessage();
    }

    unSubscribeRoleMessage() {
        unsubscribe(this.subscription);
        this.subscription = null;
    }

    handleOutsideClick = () => {
        this.isOpen = false;
    }

    openUploadModal(event) {
        const label = event.currentTarget.dataset.name;
        const type = event.currentTarget.dataset.type;

        this.selectedModalTitle = label;
        this.isCoverImage = type === 'cover';
        this.isUploadModalOpen = true;
    }

    closeUploadModal() {
        this.isUploadModalOpen = false;
        this.selectedFile = null;

        const input = this.template.querySelector('c-input-wrapper[name="uploadFile"]');
        if (input) input.value = null;
    }

    cancleCompany() {
        const dialogs = this.template.querySelectorAll('c-dialog');
        if (dialogs) {
            dialogs.forEach(dialog => dialog.close());
        }
        this.isUploadModalOpen = false;
        this.isDialogOpen = false;
        this.selectedFile = null;
    }

    handleFileUpload(event) {
        this.selectedFile = event.detail.value;
    }

    async handleUploadSave() {
        try {
            if (!this.selectedFile) {
                showToast(this, {
                    title: 'Error',
                    message: 'Please select a file',
                    variant: 'error'
                });
                return;
            }

            const contentVersionId = this.selectedFile.contentVersionId;

            if (this.isCoverImage) {
                await this.handleCoverChange(contentVersionId);
            } else {
                await this.handleProfileImageChange(contentVersionId);
            }

            this.closeImageDialog();
            this.closeUploadModal();

        } catch (error) {
            console.error(error);
            showToast(this, {
                title: 'Error',
                message: error.body?.message || error.message,
                variant: 'error'
            });
        }
    }

    closeImageDialog() {
        const dialog = this.template.querySelector('[data-id="uploadDialog"]');
        if (dialog) dialog.close();
    }

    handleCountryChange(event) {
        const selectedCountry = event.detail.value;

        this.formData.country = selectedCountry;
        this.formData.state = '';

        if (selectedCountry && this.countryToStatesMap[selectedCountry]) {
            this.stateOptions = this.countryToStatesMap[selectedCountry];
            this.isStateDisabled = false;
        } else {
            this.stateOptions = [];
            this.isStateDisabled = true;
        }

        this.formData = { ...this.formData };
    }

    async loadConnectionCounts() {
        try {
            const data = await getConnectionCounts({ userId: this.recordId });
            if (data.success && data.data) {
                this.followersCount = data.data.followers;
                this.followingCount = data.data.following;
            } else if (!data.success) {
                console.log(data.message);
            }
        } catch (error) {
            console.log(error);
        }
    }

    updateAboutMeDisplay(aboutMe) {
        if (!aboutMe) {
            this.needsTruncation = false;
            this.truncatedAboutMe = '';
            return;
        }

        let deviceWidth = window.innerWidth;
        let maxLength;
        if (deviceWidth <= 640) {
            maxLength = 150;
        } else {
            maxLength = 300;
        }

        if (aboutMe.length > maxLength) {
            this.needsTruncation = true;
            this.truncatedAboutMe = aboutMe.substring(0, maxLength).trim();

            const lastSpaceIndex = this.truncatedAboutMe.lastIndexOf(' ');

            if (lastSpaceIndex !== -1 && lastSpaceIndex > maxLength - 20) {
                this.truncatedAboutMe = this.truncatedAboutMe.substring(0, lastSpaceIndex);
            }

        } else {
            this.needsTruncation = false;
            this.truncatedAboutMe = aboutMe;
        }
    }

    handleGroupsClick() {
        if (!this.recordId) return;

        const url = `/mosambi/s/profile/related/${this.recordId}/GroupMemberships`;

        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: url
            }
        });
    }

    handleFilesClick() {
        if (!this.recordId) return;

        const url = `/mosambi/s/profile/related/${this.recordId}/OwnedContentDocuments`;

        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: url
            }
        });
    }

    handleFollowersClick() {
        if (!this.recordId) return;

        const url = `/mosambi/s/profile/related/${this.recordId}/FeedSubscriptionsForEntity`;

        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: url
            }
        });
    }

    handleFollowingClick() {
        if (!this.recordId) return;
        const url = `/mosambi/s/profile/related/${this.recordId}/FeedSubscriptions`;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: url
            }
        });
    }

    async loadGroupsCount() {
        try {
            const result = await getGroupsCount({ userId: this.recordId });
            this.groupsCount = result.success ? result.data : 0;
        } catch (error) {
            console.error('Error fetching groups count', error);
        }
    }

    async loadFilesCount() {
        try {
            const result = await getFilesCount({ userId: this.recordId });
            this.filesCount = result.success ? result.data : 0;
        } catch (e) {
            console.error(e);
        }
    }

    async loadCasesCount() {
        try {
            const result = await getCasesCreatedByUserCount({
                userId: this.recordId
            });
            this.casesCount = result.success ? result.data : 0;
        } catch (e) {
            console.error(e);
        }
    }

    toggleAboutMe() {
        this.isAboutMeExpanded = !this.isAboutMeExpanded;
    }

    triggerAvatarUpload() {
        const avatarInput = this.template.querySelector('[data-id="avatarInput"]');
        if (avatarInput) avatarInput.click();
    }

    triggerCoverUpload() {
        const coverInput = this.template.querySelector('[data-id="coverInput"]');
        if (coverInput) coverInput.click();
    }

    async handleCoverChange(contentVersionId) {
        try {
            const result = await updateBannerPhotoUrl({
                contentVersionId: contentVersionId,
                userId: this.recordId
            });

            if (result.success) {
                const refreshedUrl = result.data + '?t=' + new Date().getTime();
                this.user = {
                    ...this.user,
                    backgroundProfilePic: result.data
                };
            } else {
                showToast(this, {
                    title: 'Error',
                    message: result.message,
                    variant: 'error'
                });
            }
        } catch (error) {
            console.error('Error updating banner:', error);
            showToast(this, {
                title: 'Error',
                message: error.body?.message || error.message,
                variant: 'error'
            });
        }
    }

    handleInputChange(event) {
        const field = event.detail.field;
        const value = event.detail.value;

        this.form = { ...this.form, [field]: value };
    }

    async saveProfile() {
        try {
            const validation = validateForm(
                this.form,
                {
                    required: ['firstName', 'lastName', 'aboutMe'],
                    fieldValidators: {
                        firstName: { type: 'TEXT' },
                        lastName: { type: 'TEXT' },
                        aboutMe: { type: 'LONG_TEXT' },
                    },
                },
                this.template,
            );

            if (!validation.isValid) return;

            if (this.form.firstName.length > 36 || this.form.lastName.length > 36) {
                showToast(this, { title: 'Error', message: 'First Name and Last Name should be less than 36 characters', variant: 'error' });
                return;
            }

            const noChanges =
                this.form.firstName === this.user.firstName &&
                this.form.lastName === this.user.lastName &&
                this.form.aboutMe === this.user.aboutMe;

            if (noChanges) {
                const dialog = this.template.querySelector('c-dialog');
                if (dialog) dialog.close();
                return;
            }

            this.isLoading = true;
            const updatedUserProfile = await updateUserProfile({
                userId: this.recordId,
                aboutMe: this.form.aboutMe,
                firstName: this.form.firstName,
                lastName: this.form.lastName
            });

            if (updatedUserProfile.success) {
                this.user = { ...this.user, ...updatedUserProfile.data };
                this.form = { ...this.user };
                this.updateAboutMeDisplay(this.user.aboutMe);
                await refreshApex(this.wiredUserProfileDetails);
                this.dispatchEvent(new CustomEvent('update', { detail: this.user }));
                const dialog = this.template.querySelector('c-dialog');
                if (dialog) dialog.close();
            } else {
                showToast(this, { title: 'error', message: updatedUserProfile.message, variant: 'error' });
            }

        } catch (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' });
            console.log(error);
        } finally {
            this.isLoading = false;
        }
    }

    cancelProfile() {
        this.form = { ...this.user };
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    handleOpenDialog() {
        this.isDialogOpen = true;
    }

    handleCloseDialog() {
        this.isDialogOpen = false;
        this.form = { firstName: this.user.firstName, lastName: this.user.lastName, aboutMe: this.user.aboutMe };
    }

    handleSave() {
        this.handleCloseDialog();
    }

    handleConfirm() {
        this.handleCloseDialog2();
    }

    handleCloseModal() {
        this.showGuestModal = false;
    }

    async handleFollowUnfollow() {
        try {
            if (this.isGuest) {
                this.showGuestModal = true;
                return;
            }
            if (this.followBtnText === 'Unfollow') {
                const hasUnfollowed = await UnfollowUser({ followingId: this.recordId });
                if (hasUnfollowed.success && hasUnfollowed.data) {
                    this.user.isFollowing = false;
                    this.followBtnText = this.user.isFollower ? 'Follow Back' : 'Follow';
                    showToast(this, { title: 'success', message: 'Unfollowed successfully', variant: 'success' });
                } else if (!hasUnfollowed.success) {
                    showToast(this, { title: 'error', message: hasUnfollowed.message, variant: 'error' });
                }
            } else {
                const isFollowing = await followUser({ followingId: this.recordId });
                if (isFollowing.success && isFollowing.data) {
                    this.user.isFollowing = true;
                    this.followBtnText = 'Unfollow';
                    showToast(this, { title: 'success', message: 'Followed successfully', variant: 'success' });
                } else if (!isFollowing.success) {
                    showToast(this, { title: 'error', message: isFollowing.message, variant: 'error' });
                }
            }
            await this.loadConnectionCounts();
            await refreshApex(this.wiredUserProfileDetails);

        } catch (error) {
            console.error('Error in follow/unfollow:', error);
            showToast(this, { title: 'error', message: 'An error occurred: ' + error.body?.message || error.message, variant: 'error' });
        }
    }

    handleClick() {
        const url = '/ticketscases?c__fromPage=Profile';
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: url }
        });
    }

    handleRegister() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: '/login/SelfRegister' }
        });
    }

    handleLogin() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: '/login' }
        });
    }
}