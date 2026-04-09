import { LightningElement, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { refreshApex } from "@salesforce/apex";
import Id from '@salesforce/user/Id';
import { NavigationMixin } from 'lightning/navigation';


import getOrganizationDetail from '@salesforce/apex/OrganizationController.getOrganizationDetail';
import uploadProfilePic from '@salesforce/apex/OrganizationController.uploadProfilePic';
import uploadCoverPhoto from '@salesforce/apex/OrganizationController.uploadCoverPhoto';
import updateOrganizationDetails from '@salesforce/apex/OrganizationController.updateOrganizationDetails';
import getAccountRecordTypeName from '@salesforce/apex/OrganizationController.getAccountRecordTypeName';
import getConnectionCounts from "@salesforce/apex/ProfileDetailsController.getConnectionCounts";
import followUser from "@salesforce/apex/ProfileDetailsController.followUser";
import UnfollowUser from "@salesforce/apex/ProfileDetailsController.UnfollowUser";
import getGroupsCount from "@salesforce/apex/ProfileDetailsController.getGroupsCount";
import getFilesCount from "@salesforce/apex/ProfileDetailsController.getFilesCount";
import getCasesCreatedByUserCount from "@salesforce/apex/ProfileDetailsController.getCasesCreatedByUserCount";


import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';

import { showToast, validateForm } from 'c/utility';
import ACCELERATION_OBJECT from '@salesforce/schema/Acceleration_programs__c';

// alias utility method to avoid name collision
import {
    processCountryStatePicklists,
    handleCountryChange as utilityHandleCountryChange
} from 'c/utility';

export default class OrganizationPage extends NavigationMixin(LightningElement) {
    /* ================= STATE ================= */
    @track organization;
    organizationResult;
    @track isFollowing = false;
    @track activeTab = 'name';
    @track tabs = [];
    @track isEditOpen = false;

    @track editForm = {
        aboutUs: '',
        website: '',
        street: '',
        city: '',
        state: '',
        country: '',
        postalCode: ''
    };

    @track followersCount;
    @track followingCount;
    @track followersDetails = [];
    @track followingDetails = [];
    @track cases = [];
    @track files = [];
    @track groupsCount = 0;
    @track filesCount = 0;
    @track casesCount = 0;
    showGuestModal = false;
    currentUserId = Id;
    @track isExpanded = false;
    truncatedText = '';
    MAX_ABOUTUS_LENGTH = 150  // for read more
    isLoading = true;
    isOpen = false;
    isCoverImage = false;

    stats = [];

    countryOptions = [];
    stateOptions = [];
    countryToStatesMap = {};

    recordId = '';
    recordTypeName;
    wiredOrganizaitonResult;

    /* ================= TAB SCROLL STATE ================= */
    _tabScrollOffset = 0;
    TAB_SCROLL_STEP = 160;
    @track isUploadModalOpen = false;
    @track selectedModalTitle = '';

    selectedFile;

    @wire(CurrentPageReference)
    getStateParameters(ref) {
        if (ref?.attributes?.recordId) {
            this.recordId = ref.attributes.recordId;
        }
    }

    @wire(getOrganizationDetail, { Id: '$recordId' })
    wiredOrganizaiton(result) {
        this.wiredOrganizaitonResult = result;
        const { data, error } = result;
        if (data) {
            if (data.data != null && data.success) {


                this.organization = data.data;
                this.isExpanded = false;
                if (!this.organization.isSelf) {
                    if (this.organization.isFollowing) {
                        this.followBtnText = 'Unfollow';
                    } else if (this.organization.isFollower) {
                        this.followBtnText = 'Follow Back';
                    } else {
                        this.followBtnText = 'Follow';
                    }
                }
                this.initializeTabs();
                this.updateDisplayAboutUsText();
                if (this.organization.isSelf) {
                    this.loadGroupsCount();
                    this.loadFilesCount();
                    this.loadCasesCount();
                }
                this.loadConnectionCounts();
                this.isLoading = false;
            } else if (!data.success) {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' })
            }
            this.initialLoading = false;
        } else if (error) {
            this.isLoading = false;
            this.initialLoading = false;
            showToast(this, { title: 'Error', message: error.message.body, variant: 'error' })
        }
    }

    @wire(getAccountRecordTypeName, { userId: '$recordId' })
    wiredRecordType({ data, error }) {
        if (data) {
            this.recordTypeName = data;
        } else if (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' });
        }
    }

    /* ================= PICKLIST SETUP ================= */
    @wire(getObjectInfo, { objectApiName: ACCELERATION_OBJECT })
    objectInfo;

    @wire(getPicklistValuesByRecordType, {
        objectApiName: ACCELERATION_OBJECT,
        recordTypeId: '$objectInfo.data.defaultRecordTypeId'
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            const { countryOptions, countryToStatesMap } = processCountryStatePicklists(data);
            this.countryOptions = countryOptions;
            this.countryToStatesMap = countryToStatesMap;
        }
    }

    initialLoading = true;

    /* ================= TABS ================= */
    initializeTabs() {
        const baseTabs = [
            { value: 'name', label: 'Organization Details', visible: true },
            { value: 'products', label: 'Products/Services', visible: this.organization?.isStartup },
            { value: 'financials', label: 'Financials', visible: this.organization?.isStartup && (this.organization.isSelf || this.organization.permittedUser) },
            { value: 'fundraising', label: 'Fundraising', visible: this.organization?.isStartup },
            { value: 'investmentThesis', label: 'Investment Thesis', visible: this.organization?.isInvestor },
            { value: 'trackRecord', label: 'Track Record', visible: this.organization?.isInvestor },
            { value: 'theoryOfChange', label: 'Theory Of Change', visible: this.organization?.isFoundation },
            { value: 'projects', label: 'Projects', visible: this.organization?.isServiceProvider },
            { value: 'teams', label: 'Teams', visible: true },
            { value: 'activePartners', label: 'Active Partners', visible: (this.organization?.isCorporate || this.organization?.isGovernmentAgency || this.organization?.isFoundation || this.organization?.isESO) },
            { value: 'events', label: 'Events', visible: (true && this.currentUserId) },
            { value: 'activePrograms', label: 'Active Programs', visible: (this.activeAndCollab && this.currentUserId) },
            { value: 'collaborations', label: 'Collaborations', visible: (this.activeAndCollab && this.currentUserId) },
        ];

        this.tabs = baseTabs
            .filter(tab => tab.visible)
            .map(tab => ({
                ...tab,
                className: this.activeTab === tab.value ? 'tab-button tab-active' : 'tab-button'
            }));
        setTimeout(() => this._updateArrowStates(), 0);
    }

    /* ================= GETTERS ================= */
    get isCoverPic() {
        return this.organization.coverPhoto?.length > 0;
    }
    get isProfilePic() {
        return this.organization.profilePic?.length > 0;
    }
    get isName() { return this.activeTab === 'name'; }
    get isProducts() { return this.activeTab === 'products'; }
    get isFinancials() { return this.activeTab === 'financials'; }
    get isFundraising() { return this.activeTab === 'fundraising'; }
    get isTeams() { return this.activeTab === 'teams'; }
    get isActivePartners() { return this.activeTab === 'activePartners'; }
    get isInvestmentThesis() { return this.activeTab === 'investmentThesis'; }
    get isTheoryOfChange() { return this.activeTab === 'theoryOfChange'; }
    get isTrackRecord() { return this.activeTab === 'trackRecord'; }
    get isProjects() { return this.activeTab === 'projects'; }
    get isEvents() { return this.activeTab === 'events'; }
    get isActivePrograms() { return this.activeTab === 'activePrograms'; }
    get isCollaborations() { return this.activeTab === 'collaborations'; }
    get activeAndCollab() { return this.organization.isFoundation || this.organization.isESO || this.organization.isCorporate || this.organization.isGovernmentAgency }

    get organizationName() {
        if (!this.organization?.name) return '';
        return this.organization.name
            .split(' ')
            .map(word => word[0])
            .join('')
            .toUpperCase()
            .substring(0, 2);
    }

    get formattedAddress() {
        if (!this.organization) return '';
        return [
            this.organization.city,
            this.organization.state,
            this.organization.country
        ].filter(Boolean).join(', ');
    }

    get organizationBadges() {
        if (!this.organization?.types) return [];
        return Object.keys(this.organization.types)
            .filter(type => this.organization.types[type])
            .map(type => ({
                label: type,
                className: `org-badge ${this.getBadgeClass(type)}`
            }));
    }

    get isAboutUsLong() {
        return this.organization.aboutUs &&
            this.organization.aboutUs.length > this.MAX_ABOUTUS_LENGTH;
    }

    get isGuest() {
        return !this.currentUserId;
    }


    get userEditAccess() {
        return this.organization.isSelf && this.organization.isApproved;
    }

    get calenderButton() {
        return !this.organization.isSelf && this.organization.isApproved && this.organization.isServiceProvider;
    }
    get showNotFound() {
        return !this.initialLoading && !this.organization;
    }

    get showReadMore() {
        return this.isAboutUsLong;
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

    connectedCallback() {
        window.addEventListener('click', this.handleOutsideClick);
    }

    disconnectedCallback() {
        window.removeEventListener('click', this.handleOutsideClick);
    }

    handleOutsideClick = () => {
        this.isOpen = false;
    }

    openUploadModal(event) {
        const label = event.currentTarget.dataset.name;
        this.isCoverImage = event.currentTarget.dataset.isCoverImage === 'true';
        this.selectedModalTitle = label;
        this.isUploadModalOpen = true;
    }

    closeUploadModal() {
        this.isUploadModalOpen = false;
        this.selectedFile = null;
    }

    handleFileUpload(event) {
        this.selectedFile = event.detail.value;
    }

    handleUploadSave() {
        if (this.selectedFile == null) {
            showToast(this, { title: 'error', message: 'Please select a file', variant: 'error' });
            return;
        }
        const contentVersionId = this.selectedFile.contentVersionId;
        if (this.isCoverImage) {
            this.handleCoverChange(contentVersionId);
        } else {
            this.handleAvatarChange(contentVersionId);
        }
        this.closeImageDialog();
        this.closeUploadModal();
    }

    closeImageDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    updateDisplayAboutUsText() {
        if (!this.organization.aboutUs) {
            this.truncatedText = '';
            return;
        }
        if (this.isExpanded || !this.isAboutUsLong) {
            this.truncatedText = this.organization.aboutUs;
        } else {
            this.truncatedText = this.organization.aboutUs.slice(0, this.MAX_ABOUTUS_LENGTH) + '...';
        }
    }

    get readMoreLabel() {
        return this.isExpanded ? 'Read Less' : 'Read More';
    }

    toggleReadMore() {
        this.isExpanded = !this.isExpanded;
        this.updateDisplayAboutUsText();
    }

    getBadgeClass(type) {
        switch (type) {
            case 'Startup': return 'badge-startup';
            case 'Investor': return 'badge-investor';
            case 'Service Providers': return 'badge-service';
            case 'Foundation': return 'badge-foundation';
            case 'Corporate': return 'badge-corporate';
            default: return 'badge-default';
        }
    }

    triggerAvatarUpload() {
        const avatarInput = this.template.querySelector('[data-id="avatarInput"]');
        if (avatarInput) avatarInput.click();
    }

    fileValidation(file) {
        const { size, type } = file;
        if (size > 2000000) {
            showToast(this, { title: 'error', message: 'File size should be less than 2 MB', variant: 'error' });
            return false;
        }
        if (type !== 'image/jpeg' && type !== 'image/png' && type !== 'image/jpg' && type !== 'image/gif') {
            showToast(this, { title: 'error', message: 'Image should be of type jpeg, png, jpg, gif', variant: 'error' });
            return false;
        }
        return true;
    }

    async handleCoverChange(contentVersionId) {
        try {
            this.isLoading = true
            const result = await uploadCoverPhoto({
                contentVersionId: contentVersionId,
                userId: this.recordId
            });
            if (result.success) {
                this.organization = { ...this.organization, coverPhoto: result.data };
            } else if (!result.success) {
                showToast(this, { title: 'error', message: result.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' });
        } finally {
            this.isLoading = false;
        }
    }

    async handleAvatarChange(contentVersionId) {
        try {
            this.isLoading = true;
            const result = await uploadProfilePic({
                contentVersionId: contentVersionId,
                userId: this.recordId
            });
            if (result.success) {
                this.organization = { ...this.organization, profilePic: result.data };
            } else if (!result.success) {
                showToast(this, { title: 'error', message: result.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' });
        } finally {
            this.isLoading = false;
        }
    }

    /* ================= EVENTS ================= */
    handleTabClick(event) {
        event.preventDefault();

        const clickedValue = event.currentTarget.dataset.value;
        if (this.activeTab === clickedValue) return;

        this.activeTab = clickedValue;
        this.initializeTabs();

        // 1. Capture scroll position BEFORE any DOM change
        const scrollY = window.scrollY || window.pageYOffset;

        // 2. Temporarily lock page height to current height
        const pageContainer = this.template.querySelector('.page-container');
        if (pageContainer) {
            pageContainer.style.minHeight = pageContainer.offsetHeight + 'px';
        }

        // setTimeout(() => {
        requestAnimationFrame(() => {
            // Restore scroll position after new content renders
            window.scrollTo(0, scrollY);

            requestAnimationFrame(() => {
                // Remove the height lock after second paint (content fully settled)
                if (pageContainer) {
                    pageContainer.style.minHeight = '';
                }
                window.scrollTo(0, scrollY);
                // window.scrollTo({ top: scrollY, behavior: 'instant' });
                const container = this.template.querySelector('[data-id="tabsContainer"]');
                const activeBtn = this.template.querySelector('.tab-active');
                if (!container || !activeBtn) return;

                const containerRect = container.getBoundingClientRect();
                const btnRect = activeBtn.getBoundingClientRect();

                if (btnRect.left < containerRect.left) {
                    // Tab is hidden to the LEFT — scroll back
                    this._tabScrollOffset = Math.max(
                        0,
                        this._tabScrollOffset - (containerRect.left - btnRect.left) - 16
                    );
                    this._applyTabScroll();
                } else if (btnRect.right > containerRect.right) {
                    // Tab is hidden to the RIGHT — scroll forward
                    this._tabScrollOffset = this._tabScrollOffset + (btnRect.right - containerRect.right) + 16;
                    this._applyTabScroll();
                }

                this._updateArrowStates();

                event.currentTarget.blur();
            });
        })
        // }, 50);
    }

    /* ================= TAB ARROW NAVIGATION ================= */
    scrollTabsLeft(event) {
        event.preventDefault();
        this._tabScrollOffset = Math.max(0, this._tabScrollOffset - this.TAB_SCROLL_STEP);
        this._applyTabScroll();
    }

    scrollTabsRight(event) {
        event.preventDefault();
        const container = this.template.querySelector('[data-id="tabsContainer"]');
        const list = container?.querySelector('.tabs-list');
        if (!container || !list) return;

        const maxScroll = list.scrollWidth - container.clientWidth;
        this._tabScrollOffset = Math.min(maxScroll, this._tabScrollOffset + this.TAB_SCROLL_STEP);
        this._applyTabScroll();
    }

    _applyTabScroll() {
        const list = this.template.querySelector('.tabs-list');
        if (list) {
            list.style.transform = `translateX(-${this._tabScrollOffset}px)`;
        }
        this._updateArrowStates();
    }

    _updateArrowStates() {
        const container = this.template.querySelector('[data-id="tabsContainer"]');
        const list = container?.querySelector('.tabs-list');
        if (!container || !list) return;

        const maxScroll = Math.max(0, list.scrollWidth - container.clientWidth);

        const leftBtn = this.template.querySelector('.tabs-arrow-left');
        const rightBtn = this.template.querySelector('.tabs-arrow-right');

        if (leftBtn) leftBtn.disabled = this._tabScrollOffset <= 0;
        if (rightBtn) rightBtn.disabled = this._tabScrollOffset >= maxScroll;
    }

    /* ================= EDIT DIALOG ================= */
    openEditDialog() {
        // Match country by label first, fallback to value
        let selectedCountryValue = '';
        if (this.organization.country) {
            const countryOption =
                this.countryOptions.find(opt => opt.label === this.organization.country) ||
                this.countryOptions.find(opt => opt.value === this.organization.country);
            selectedCountryValue = countryOption ? countryOption.value : '';
        }

        // Match state by label first, fallback to value
        let selectedStateValue = '';
        let stateOptions = [];

        if (selectedCountryValue) {
            stateOptions = this.countryToStatesMap[selectedCountryValue] || [];
            if (this.organization.state) {
                const stateOption =
                    stateOptions.find(opt => opt.label === this.organization.state) ||
                    stateOptions.find(opt => opt.value === this.organization.state);
                selectedStateValue = stateOption ? stateOption.value : '';
            }
        }

        // Set stateOptions BEFORE setting editForm
        this.stateOptions = stateOptions;

        this.editForm = {
            aboutUs: this.organization.aboutUs || '',
            website: this.organization.website || '',
            street: this.organization.street || '',
            city: this.organization.city || '',
            state: selectedStateValue,
            country: selectedCountryValue,
            postalCode: this.organization.postalCode || ''
        };

        this.isEditOpen = true;

        setTimeout(() => {
            this.stateOptions = [...stateOptions];
        }, 0);
    }

    closeEditDialog() {
        this.isEditOpen = false;
    }

    handleEditChange(event) {
        const field = event.detail.field;
        const value = event.detail.value;
        this.editForm = { ...this.editForm, [field]: value };
    }

    handleCountryChange(event) {
        const { selectedCountry, stateOptions } =
            utilityHandleCountryChange(
                event.detail.value,
                this.countryToStatesMap
            );

        this.editForm = {
            ...this.editForm,
            country: selectedCountry,
            state: ''
        };

        this.stateOptions = stateOptions;
    }

    handleStateChange(event) {
        const { value } = event.detail;
        this.editForm = {
            ...this.editForm,
            state: value
        };
    }

    async saveCompany() {
        const validation = validateForm(
            this.editForm,
            {
                required: ['country', 'state', 'city', 'street', 'postalCode', 'aboutUs'],
                fieldValidators: {
                    aboutUs: { type: 'LONG_TEXT' },
                    website: { type: 'URL' },
                    street: { type: 'TEXT' },
                    city: { type: 'TEXT' },
                    postalCode: { type: 'NUMBER' }
                }
            },
            this.template,
        );

        if (!validation.isValid) return;

        try {
            this.isLoading = true;
            const result = await updateOrganizationDetails({
                organizationId: this.organization.id,
                aboutUs: this.editForm.aboutUs,
                website: this.editForm.website,
                street: this.editForm.street,
                city: this.editForm.city,
                state: this.editForm.state,
                country: this.editForm.country,
                postalCode: this.editForm.postalCode
            });

            if (result.success) {

                const countryLabel =
                    this.countryOptions.find(opt => opt.value === this.editForm.country)?.label ||
                    this.editForm.country;

                const stateLabel =
                    this.stateOptions.find(opt => opt.value === this.editForm.state)?.label ||
                    this.editForm.state;

                this.organization = {
                    ...this.organization,
                    aboutUs: this.editForm.aboutUs,
                    website: this.editForm.website,
                    street: this.editForm.street,
                    city: this.editForm.city,
                    state: stateLabel,
                    country: countryLabel,
                    postalCode: this.editForm.postalCode
                };

                this.cancleCompany();
                this.isEditOpen = false;
                showToast(this, { title: 'Success', message: 'Organization updated successfully', variant: 'success' });
                await refreshApex(this.wiredOrganizaitonResult);
            } else if (!result.success) {
                showToast(this, { title: 'error', message: result.message, variant: 'error' });
            }

        } catch (error) {
            showToast(this, { title: 'Error', message: error.body?.message || 'Failed to update organization', variant: 'error' });
        } finally {
            this.isLoading = false;
        }
    }

    cancleCompany() {
        const dialogs = this.template.querySelectorAll('c-dialog');
        if (dialogs) dialogs.forEach(dialog => dialog.close());
    }

    handleSave() {
        const dialog = this.template.querySelector('c-dialog');
        dialog.close();
    }

    async loadConnectionCounts() {
        try {
            const response = await getConnectionCounts({ userId: this.recordId });
            if (!response.success) {
                showToast(this, { title: 'Error', message: response.message, variant: 'error' });
                return;
            }
            this.followersCount = response.data.followers;
            this.followingCount = response.data.following;
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    handleGroupsClick() {
        if (!this.recordId) return;
        const url = `/mosambi/s/profile/related/${this.recordId}/GroupMemberships`;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: url }
        });
    }

    handleFilesClick() {
        if (!this.recordId) return;
        const url = `/mosambi/s/profile/related/${this.recordId}/OwnedContentDocuments`;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: url }
        });
    }

    handleFollowersClick() {
        if (this.isGuest) return;
        if (!this.recordId) return;
        const url = `/mosambi/s/profile/related/${this.recordId}/FeedSubscriptionsForEntity`;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: url }
        });
    }

    handleFollowingClick() {
        if (this.isGuest) return;
        if (!this.recordId) return;
        const url = `/mosambi/s/profile/related/${this.recordId}/FeedSubscriptions`;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: url }
        });
    }

    handleClick() {
        const url = '/ticketscases?c__fromPage=Profile';
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: url }
        });
    }

    async loadGroupsCount() {
        try {
            const count = await getGroupsCount({ userId: this.recordId });
            if (!count.success) {
                showToast(this, { title: 'Error', message: count.message, variant: 'error' });
                return;
            }
            this.groupsCount = count.data;
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    async loadFilesCount() {
        try {
            const response = await getFilesCount({ userId: this.recordId });
            if (!response.success) {
                showToast(this, { title: 'Error', message: response.message, variant: 'error' });
                return;
            }
            this.filesCount = response.data;
        } catch (e) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    async loadCasesCount() {
        try {
            const response = await getCasesCreatedByUserCount({ userId: this.recordId });
            if (!response.success) {
                showToast(this, { title: 'Error', message: response.message, variant: 'error' });
                return;
            }
            this.casesCount = response.data;
        } catch (e) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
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
                if (hasUnfollowed.success) {
                    this.organization = { ...this.organization, isFollowing: false };
                    this.followBtnText = this.organization.isFollower ? 'Follow Back' : 'Follow';
                    showToast(this, { title: 'success', message: 'Unfollowed successfully', variant: 'success' });
                }
            } else {
                const isFollowing = await followUser({ followingId: this.recordId });
                if (isFollowing.success) {
                    this.organization = { ...this.organization, isFollowing: true };
                    this.followBtnText = 'Unfollow';
                    showToast(this, { title: 'success', message: 'Followed successfully', variant: 'success' });
                }
            }

            await this.loadConnectionCounts();
            await refreshApex(this.wiredUserProfileDetails);

        } catch (error) {
            showToast(this, { title: 'error', message: error.body.message, variant: 'error' });
        }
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