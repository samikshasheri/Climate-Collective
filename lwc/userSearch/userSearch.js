import { LightningElement, track, api } from 'lwc';

import searchEligibleUsers from '@salesforce/apex/FinancialsController.searchEligibleUsers';
import createManageAccess from '@salesforce/apex/FinancialsController.createManageAccess';
import syncInvestorRelations from '@salesforce/apex/FinancialsController.syncInvestorRelations';
import getAccessedUsers from '@salesforce/apex/FinancialsController.getAccessedUsers';

import { showToast } from 'c/utility';

export default class UserSearch extends LightningElement {

    @api userId;
    @track open = false;
    @track query = '';
    @track users = [];
    @track selectedUsers = [];
    @track loading = false;

    activeTab = 'searchUsers';
    permittedUsers = [];
    _originalPermittedUsers = [];

    _tabScrollOffset = 0;
    isOpen = false;
    tabs = [];
    searchTimeout;

    connectedCallback() {
        this.initializeTabs();
    }

    /* ================= TABS ================= */
    initializeTabs() {
        const baseTabs = [
            { value: 'searchUsers', label: 'Search Users' },
            { value: 'authorizedUsers', label: 'Authorized Users' },
        ];
        this.tabs = baseTabs.map(tab => ({
            ...tab,
            className: this.activeTab === tab.value ? 'tab-button tab-active' : 'tab-button'
        }));
    }

    get isSearchUsersTab() { return this.activeTab === 'searchUsers'; }
    get isAuthorizedUsersTab() { return this.activeTab === 'authorizedUsers'; }

    handleTabClick(event) {
        event.preventDefault();
        const clickedValue = event.currentTarget.dataset.value;
        if (this.activeTab === clickedValue) return;

        this.activeTab = clickedValue;
        this.initializeTabs();

        const scrollY = window.scrollY || window.pageYOffset;
        const tabsCard = this.template.querySelector('.tabs-card');
        if (tabsCard) tabsCard.style.minHeight = tabsCard.offsetHeight + 'px';

        requestAnimationFrame(() => {
            window.scrollTo(0, scrollY);
            requestAnimationFrame(() => {
                if (tabsCard) tabsCard.style.minHeight = '';
                window.scrollTo(0, scrollY);

                const container = this.template.querySelector('[data-id="tabsContainer"]');
                const activeBtn = this.template.querySelector('.tab-active');
                if (!container || !activeBtn) return;

                const containerRect = container.getBoundingClientRect();
                const btnRect = activeBtn.getBoundingClientRect();

                if (btnRect.left < containerRect.left) {
                    this._tabScrollOffset = Math.max(
                        0,
                        this._tabScrollOffset - (containerRect.left - btnRect.left) - 16
                    );
                    this._applyTabScroll();
                } else if (btnRect.right > containerRect.right) {
                    this._tabScrollOffset = this._tabScrollOffset + (btnRect.right - containerRect.right) + 16;
                    this._applyTabScroll();
                }
                event.currentTarget.blur();
            });
        });
    }

    get hasSelectedUsers() { return this.selectedUsers.length > 0; }
    get showEmpty() { return !this.loading && this.users.length === 0 && this.query; }
    get visibleUsers() { return this.permittedUsers.filter(u => u.visible); }
    get hasUsers() { return this.visibleUsers.length > 0; }

    /* ================= MODAL OPEN ================= */
    async handleManageModal() {
        this.isOpen = true;
        this.selectedUsers = [];
        this.query = '';
        this.users = [];
        this.open = false;
        this.activeTab = 'searchUsers';
        this.initializeTabs();

        try {
            const result = await getAccessedUsers({ userId: this.userId });
            if (result.success && result.data != null) {
                const mapped = result.data.map(user => ({
                    id: user.id,
                    name: user.name,
                    username: user.username,
                    email: user.email,
                    avatarUrl: user.avatarUrl,
                    initial: user.name.charAt(0),
                    visible: true,
                    fromServer: true  
                }));
                this.permittedUsers = mapped;
                this._originalPermittedUsers = mapped.map(u => ({ ...u }));
            } else if (!result.success) {
                showToast(this, { title: 'Error', message: result.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    /* ================= UNIFIED REMOVE ================= */
    handleRemove(event) {
        const id = event.currentTarget.dataset.id;

        if (this.activeTab === 'authorizedUsers') {
            const card = this.template.querySelector(`.user-card[data-id="${id}"]`);
            if (card) {
                card.classList.add('removing');
                setTimeout(() => {
                    this.permittedUsers = this.permittedUsers.map(u =>
                        u.id === id ? { ...u, visible: false } : u
                    );
                    this.selectedUsers = this.selectedUsers.filter(u => u.id !== id);
                    this.fetchUsers();
                }, 320);
            }
        } else {
            this.selectedUsers = this.selectedUsers.filter(u => u.id !== id);
            this._syncPermittedOnDeselect(id);
            this.fetchUsers();
        }
    }

    /* ================= SELECT FROM DROPDOWN ================= */
    handleSelect(event) {
        const id = event.currentTarget.dataset.id;
        const user = this.users.find(u => u.id === id);
        if (!user) return;

        const alreadySelected = this.selectedUsers.some(u => u.id === id);
        if (!alreadySelected) {
            this.selectedUsers = [...this.selectedUsers, user];
            this._syncPermittedOnSelect(id, user);
        }

        this.fetchUsers();
    }

    /* ---- Sync helpers ---- */

    // Called when a user is selected: add them to authorizedUsers list
    _syncPermittedOnSelect(id, userData) {
        const existing = this.permittedUsers.find(u => u.id === id);
        if (existing) {
            // Already in list (maybe hidden from a previous removal this session) — restore visibility
            this.permittedUsers = this.permittedUsers.map(u =>
                u.id === id ? { ...u, visible: true } : u
            );
        } else {
            // New user — append to list
            this.permittedUsers = [
                ...this.permittedUsers,
                {
                    id: userData.id,
                    name: userData.name,
                    username: userData.username,
                    email: userData.email,
                    avatarUrl: userData.avatarUrl,
                    initial: userData.name.charAt(0),
                    visible: true,
                    fromServer: false  
                }
            ];
        }
    }
    _syncPermittedOnDeselect(id) {
        this.permittedUsers = this.permittedUsers.map(u =>
            u.id === id && !u.fromServer ? { ...u, visible: false } : u
        );
    }

    /* ================= CANCEL — restore original state ================= */
    handleClose() {
        this._revertToOriginal();
        this.isOpen = false;
    }

    closeDialog() {
        this._revertToOriginal();
        const dialog = this.template.querySelector('c-dialog');
        dialog.close();
    }

    _revertToOriginal() {
        // Restore permittedUsers to the server snapshot taken on modal open
        this.permittedUsers = this._originalPermittedUsers.map(u => ({ ...u }));
        this.selectedUsers = [];
        this.query = '';
        this.users = [];
        this.open = false;
        this.activeTab = 'searchUsers';
        this.initializeTabs();
    }

    /* ================= SAVE ================= */
    async handleSave() {
        try {
            let response = null;
            if (this.activeTab === 'searchUsers') {
                const selectedUserIds = this.getSelectedUserIds();
                response = await createManageAccess({ selectedUserIds, userId: this.userId });
            } else {
                const remainingIds = this.permittedUsers
                    .filter(u => u.visible !== false)
                    .map(u => u.id);
                response = await syncInvestorRelations({ selectedUserIds: remainingIds, userId: this.userId });
            }

            if (response.success) {
                showToast(this, { title: 'Success', message: 'Access updated successfully', variant: 'success' });
                // Update snapshot so re-opening the modal reflects saved state
                this._originalPermittedUsers = this.permittedUsers
                    .filter(u => u.visible !== false)
                    .map(u => ({ ...u }));
                this.selectedUsers = [];
                this.query = '';
                this.isOpen = false;
                this.closeDialog();
            } else {
                showToast(this, { title: 'Error', message: response.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    /* ================= SEARCH ================= */
    handleImageError(event) {
        const img = event.target;
        img.style.display = 'none';
        const wrapper = img.closest('.avatar-wrapper');
        if (wrapper) wrapper.classList.add('show-initials');
    }

    @api
    getSelectedUserIds() {
        return this.selectedUsers.map(user => user.id);
    }

    @api
    setSelectedUsers(users) {
        this.selectedUsers = users.map(u => ({
            id: u.id,
            name: u.name,
            username: u.username,
            email: u.email,
            avatarUrl: u.avatarUrl
        }));
    }

    toggleDropdown() {
        this.open = true;
    }

    handleSearchChange(event) {
        this.query = event.target.value;
        this.open = true;
        clearTimeout(this.searchTimeout);
        this.searchTimeout = setTimeout(() => this.fetchUsers(), 300);
    }

    async fetchUsers() {
        this.loading = true;
        try {
            const result = await searchEligibleUsers({
                searchKey: this.query,
                excludedUserIds: []
            });
            console.log('result ', JSON.stringify(result));

            if (!result.success) {
                showToast(this, { title: 'Error', message: result.data.message, variant: 'error' });
                return;
            }

            const filtered = result.data.filter(user =>
                user.name.toLowerCase().includes(this.query.toLowerCase()) ||
                user.username.toLowerCase().includes(this.query.toLowerCase())
            );

            this.users = filtered.map(user => ({
                ...user,
                initial: user.name.charAt(0),
                isSelected: this.selectedUsers.some(u => u.id === user.id)
            }));

        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
        this.loading = false;
    }

    handleKeyDown(event) {
        if (event.key === 'Enter') event.preventDefault();
    }
}