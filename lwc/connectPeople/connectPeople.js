import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getCommunityIdentities from '@salesforce/apex/ClimateTechLeaders.getCommunityIdentities';
import getAllLeaders from '@salesforce/apex/ClimateTechLeaders.getAllLeaders';
import followUser from '@salesforce/apex/ClimateTechLeaders.followUser';
import unfollowUser from '@salesforce/apex/ClimateTechLeaders.unfollowUser';
import Id from '@salesforce/user/Id';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { createOptions } from 'c/utility';
import BannerImage from '@salesforce/resourceUrl/BannerImage';

export default class ClimateTechLeaders extends NavigationMixin(LightningElement) {
    leaders = [];
    filteredLeaders = [];
    searchKey = '';
    isLoading = true;
    error = null;
    currentUserId = Id;
    showGuestModal = false;
    lastClickedProfileId = null;

    // Dropdown 1: Community Identity
    selectedCommunity = 'All Community';
    showCommunityDropdown = false;
    communityOptions = [{ label: 'All Community', value: 'All Community' }];

    // Dropdown 2: Mosambi Profiles — Individual vs Organisation (static by design)
    selectedProfile = 'All Mosambi Profiles';
    showProfileDropdown = false;
    profileOptions = [
        { label: 'All Mosambi Profiles', value: 'All' },
        { label: 'Organization', value: 'Organization' },
        { label: 'Individual', value: 'Individual' }
    ];

    // Pagination
    currentPage = 1;
    pageSize = 12;

    // Internal raw value for profile filter
    _profileFilterValue = 'All';

    /* ---------------------------------------------------------
       COMPUTED CLASSES — adds 'open' to rotate ::after arrow
       --------------------------------------------------------- */
    get communityBtnClass() {
        return this.showCommunityDropdown ? 'dropdown-btn open' : 'dropdown-btn';
    }

    get profileBtnClass() {
        return this.showProfileDropdown ? 'dropdown-btn open' : 'dropdown-btn';
    }

    get isGuest() {
        return !this.currentUserId;
    }

    connectedCallback() {
        this._handleOutsideClick = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this._handleOutsideClick);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this._handleOutsideClick);
    }

    handleOutsideClick(event) {
        const filterBlocks = this.template.querySelectorAll('.filter-block');
        let clickedInside = false;
        filterBlocks.forEach(d => {
            if (d.contains(event.target)) clickedInside = true;
        });
        if (!clickedInside) {
            this.showCommunityDropdown = false;
            this.showProfileDropdown = false;
        }
    }

    /* ---------------------------------------------------------
       LOAD LEADERS FROM APEX
       --------------------------------------------------------- */
    @wire(getAllLeaders)
    wiredLeaders(result) {
        this.isLoading = true;
        if (result.data) {
            this.leaders = this.sortLeadersByName(
                result.data.map(l => ({
                    ...l,
                    isCurrentUser: l.id === this.currentUserId,
                    showFollowButton: l.id !== this.currentUserId,
                    bannerUrl: l.bannerUrl ? l.bannerUrl : BannerImage,
                    isOrganization: l.isOrganization === true || l.isOrganization === 'true'
                }))
            );
            this.filteredLeaders = [...this.leaders];
            const seen = new Set();
            const options = [{ label: 'All Community', value: 'All Community' }];

            this.leaders.forEach(leader => {
                const cat = leader.category;
                if (cat && cat.trim() !== '' && !seen.has(cat)) {
                    seen.add(cat);
                    options.push({ label: cat, value: cat });
                }
            });

            this.getIdentities();

            this.isLoading = false;
        } else if (result.error) {
            this.isLoading = false;
            this.showToast('Error', 'Failed to load Climate mosambi ecosystem', 'error');
        }
    }

    async getIdentities() {
        const identities = await getCommunityIdentities();
        const options = createOptions(identities);
        const rest = options;
        rest.sort((a, b) => a.label.localeCompare(b.label));
        this.communityOptions = [...this.communityOptions, ...rest];
    }

    sortLeadersByName(list) {
        return [...list].sort((a, b) =>
            a.name.localeCompare(b.name, undefined, { sensitivity: 'base' })
        );
    }

    /* ---------------------------------------------------------
       SEARCH
       --------------------------------------------------------- */
    handleSearch(event) {
        this.searchKey = event.target.value.toLowerCase();
        this.applyFilters();
    }

    /* ---------------------------------------------------------
       DROPDOWN 1: Community Identity
       --------------------------------------------------------- */
    toggleCommunityDropdown(event) {
        event.stopPropagation();
        this.showCommunityDropdown = !this.showCommunityDropdown;
        this.showProfileDropdown = false;
    }
handleCommunityFilter(event) {
    event.stopPropagation();
    this.selectedCommunity = event.target.dataset.value;
    this.showCommunityDropdown = false;

    if (this.selectedCommunity.toLowerCase().trim() === 'individuals') {
        this.selectedProfile = 'All Mosambi Profiles';
        this._profileFilterValue = 'All';
        this.showProfileDropdown = false;
    }

    this.applyFilters();
}

    /* ---------------------------------------------------------
       DROPDOWN 2: Mosambi Profiles
       --------------------------------------------------------- */
    toggleProfileDropdown(event) {
        event.stopPropagation();
        this.showProfileDropdown = !this.showProfileDropdown;
        this.showCommunityDropdown = false;
    }

    handleProfileFilter(event) {
        event.stopPropagation();
        const val = event.target.dataset.value;
        const opt = this.profileOptions.find(o => o.value === val);
        this.selectedProfile = opt ? opt.label : 'All Mosambi Profiles';
        this._profileFilterValue = val;
        this.showProfileDropdown = false;
        this.applyFilters();
    }

    /* ---------------------------------------------------------
       CLEAR ALL FILTERS
       --------------------------------------------------------- */
    clearFilters() {
        this.selectedCommunity = 'All Community';
        this.selectedProfile = 'All Mosambi Profiles';
        this._profileFilterValue = 'All';
        this.searchKey = '';
        this.showCommunityDropdown = false;
        this.showProfileDropdown = false;
        const searchInput = this.template.querySelector('.search-input');
        if (searchInput) searchInput.value = '';
        this.filteredLeaders = [...this.leaders];
        this.currentPage = 1;
    }

    /* ---------------------------------------------------------
       APPLY BOTH FILTERS + SEARCH
       --------------------------------------------------------- */
    applyFilters() {
        this.filteredLeaders = this.leaders.filter(leader => {

            const matchesSearch =
                leader.name.toLowerCase().includes(this.searchKey) ||
                (leader.title && leader.title.toLowerCase().includes(this.searchKey)) ||
                (leader.description && leader.description.toLowerCase().includes(this.searchKey));

            const matchesCommunity =
                this.selectedCommunity === 'All Community' ||
                leader.category === this.selectedCommunity;

            let matchesProfile = true;
            const profileVal = this._profileFilterValue || 'All';
            if (profileVal === 'All') {
                matchesProfile = true;
            } else if (profileVal === 'Individual') {
                matchesProfile = !leader.isOrganization;
            } else if (profileVal === 'Organization') {
                matchesProfile = leader.isOrganization === true;
            }

            return matchesSearch && matchesCommunity && matchesProfile;
        });

        this.currentPage = 1;
    }

    /* ---------------------------------------------------------
       FOLLOW BUTTON
       --------------------------------------------------------- */
    async handleFollow(event) {
        if (this.isGuest) {
            this.lastClickedProfileId = event.target.dataset.userId;
            this.showGuestModal = true;
            return;
        }
        const userId = event.target.dataset.userId;
        const leaderIndex = this.leaders.findIndex(l => l.id === userId);
        const filteredIndex = this.filteredLeaders.findIndex(l => l.id === userId);
        if (leaderIndex === -1) return;
        const leader = this.leaders[leaderIndex];
        const button = event.target.closest('.follow-btn');
        if (button) button.disabled = true;
        try {
            if (leader.isFollowing) {
                await unfollowUser({ followerId: this.currentUserId, followeeId: userId });
                leader.isFollowing = false;
                leader.followers = Math.max(0, leader.followers - 1);
                if (filteredIndex !== -1) {
                    this.filteredLeaders[filteredIndex].isFollowing = false;
                    this.filteredLeaders[filteredIndex].followers = leader.followers;
                }
                this.showToast('Success', 'You have successfully unfollowed', 'success');
            } else {
                await followUser({ followerId: this.currentUserId, followeeId: userId });
                leader.isFollowing = true;
                leader.followers += 1;
                if (filteredIndex !== -1) {
                    this.filteredLeaders[filteredIndex].isFollowing = true;
                    this.filteredLeaders[filteredIndex].followers = leader.followers;
                }
                this.showToast('Success', 'You are now following this profile', 'success');
            }
            this.leaders = [...this.leaders];
            this.filteredLeaders = [...this.filteredLeaders];
        } catch (error) {
            this.showToast('Error', 'Failed to update follow status', 'error');
        } finally {
            if (button) button.disabled = false;
        }
    }

    /* ---------------------------------------------------------
       CARD CLICK
       --------------------------------------------------------- */
    handleCardClick(event) {
        const recordId = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'User_Profile',
                actionName: 'view'
            }
        }).then((relativeUrl) => {
            window.open(window.location.origin + relativeUrl, '_blank', 'noopener,noreferrer');
        });
    }

    /* ---------------------------------------------------------
       MODAL HANDLERS
       --------------------------------------------------------- */
    handleCloseModal() {
        this.showGuestModal = false;
        this.lastClickedProfileId = null;
    }

    handleModalClick(event) {
        event.stopPropagation();
    }

    handleLogin() {
        const basePath = window.location.pathname.split('/s/')[0];
        if (this.lastClickedProfileId) {
            const profileUrl = `${basePath}/s/profile/${this.lastClickedProfileId}`;
            this.lastClickedProfileId = null;
            window.location.href = `${window.location.origin}${basePath}/s/login/?startURL=${encodeURIComponent(profileUrl)}`;
        } else {
            window.location.href = `${window.location.origin}${basePath}/s/login/`;
        }
    }

    handleRegister() {
        const basePath = window.location.pathname.split('/s/')[0];
        if (this.lastClickedProfileId) {
            const profileUrl = `${basePath}/s/profile/${this.lastClickedProfileId}`;
            this.lastClickedProfileId = null;
            window.location.href = `${window.location.origin}${basePath}/s/login/SelfRegister?startURL=${encodeURIComponent(profileUrl)}`;
        } else {
            window.location.href = `${window.location.origin}${basePath}/s/login/SelfRegister`;
        }
    }

    /* ---------------------------------------------------------
       PAGINATION
       --------------------------------------------------------- */
    get paginatedLeaders() {
        if (!this.filteredLeaders) return [];
        this.totalPages = Math.ceil(this.filteredLeaders.length / this.pageSize);
        const start = (this.currentPage - 1) * this.pageSize;
        return this.filteredLeaders.slice(start, start + this.pageSize);
    }

    get isPrevDisabled() { return this.currentPage <= 1; }
    get isNextDisabled() { return this.currentPage >= this.totalPages; }

    prevPage() { if (this.currentPage > 1) this.currentPage -= 1; }
    nextPage() { if (this.currentPage < this.totalPages) this.currentPage += 1; }

    /* ---------------------------------------------------------
       UTILITY
       --------------------------------------------------------- */
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    get hasLeaders() {
        return !this.isLoading && this.filteredLeaders.length > 0;
    }

    get showNoResults() {
        return !this.isLoading && this.filteredLeaders.length === 0 && this.leaders.length > 0;
    }

    get showNoData() {
        return !this.isLoading && this.leaders.length === 0;
    }

    get showLoading() {
        return this.isLoading;
    }
get showProfileFilter() {
    return this.selectedCommunity.toLowerCase().trim() !== 'individuals';
}
}