import { api, LightningElement, wire } from 'lwc';
import { MessageContext, publish } from 'lightning/messageService';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from "@salesforce/apex";

import getCategory from "@salesforce/apex/RoleController.getCategory";
import getRole from "@salesforce/apex/RoleController.getRole";
import addRole from "@salesforce/apex/RoleController.addRole";
import deleteRole from "@salesforce/apex/RoleController.deleteRole";
import getUserRolesMethod from "@salesforce/apex/ProfileDetailsController.getUserRolesMethod";

import ROLE_CHANNEL from "@salesforce/messageChannel/roleChannel__c";
import { showToast, validateForm } from "c/utility";

export default class AddAddtionalRole extends LightningElement {
    @api userId = null;
    isDialogOpen = false;
    category = '';
    type = '';
    roleCategories = [];
    roleTypes = [];
    currentRoles = [];
    isLoading = false;
    _wiredRolesResult = null;

    // view: 'menu' | 'add' | 'delete'
    view = 'menu';
    basicData = { category: '', role: '' };
    // --- View getters ---
    get isMenuView() { return this.view === 'menu'; }
    get isAddView() { return this.view === 'add'; }
    get isDeleteView() { return this.view === 'delete'; }
    get hasCurrentRoles() { return this.currentRoles.length > 0; }
    get currentUserRoles() { return this.currentRoles }

    @wire(MessageContext)
    messageContext;

    @wire(getCategory)
    wiredCategory({ data, error }) {
        try {
            if (data) {
                this.roleCategories = data.map((data) => ({ label: data, value: data }));
            }
            if (error) {
                showToast(this,{title: 'Error', message: error.body.message, variant: 'error'});
            }
        } catch (error) {
            console.log(JSON.stringify(error));
        }
    }

    @wire(getUserRolesMethod, { userId: '$userId' })
    wiredRoles(result) {
        this._wiredRolesResult = result;
        const { data, error } = result;
        if (data) {
            if (data.success && data.data) {
                this.currentRoles = data.data.slice(1).map(r => ({ label: r.role, value: r.role }));
            } else if (!data.success) {
                this.currentRoles = [];
                showToast(this,{title: 'Error', message: data.message, variant: 'error'});
            }
        }
        if (error) {
            showToast(this,{title: 'Error', message: error.body.message, variant: 'error'});
        }
    }

    openDialog() {
        this.isDialogOpen = true;
        this.view = 'menu';
    }

    closeDialog() {
        this.isDialogOpen = false;
        this.view = 'menu';
        this.roleTypes = [];
        this.resetForm();
    }

    async loadCurrentRoles() {
        try {const roles = await getUserRolesMethod({ userId: this.userId });
            if (roles.success && roles.data) {
                this.currentRoles = roles.data.slice(1).map(r => ({ label: r.role, value: r.role }));
            } else if (!roles.success) {
                this.currentRoles = [];
                showToast(this,{title: 'Error', message: roles.message, variant: 'error'});
            }
        } catch (error) {
            showToast(this,{title: 'Error', message: error.body.message, variant: 'error'});
        }
    }

    // --- Navigation ---
    goToMenuView() {
        this.resetForm();
        this.roleTypes = [];
        this.view = 'menu';
    }
    goToAddView() { this.view = 'add'; }
    goToDeleteView() { this.view = 'delete'; }

    // --- Add Role logic (unchanged from original) ---
    async handleCategories(event) {
        try {
            this.basicData = { ...this.basicData, category: event.detail.value };
            const role = await getRole({ category: this.basicData.category });
            this.roleTypes = role.map((data) => ({ label: data, value: data }));
        } catch (error) {
            showToast(this,{title: 'Error', message: error.body.message, variant: 'error'});
        }
    }

    async handleSelect(event) {
        try {
            const { field, value } = event.detail;
            this.basicData = { ...this.basicData, [field]: value };
            if (field === 'category') {
                const role = await getRole({ category: this.basicData.category });
                this.roleTypes = role.map((data) => ({ label: data, value: data }));
                this.basicData = { ...this.basicData, [field]: value, role: '' };
            }
        } catch (error) {
            showToast(this,{title: 'Error', message: error.body.message, variant: 'error'});
        }
    }

    handleRoleType(event) {
        this.basicData = { ...this.basicData, role: event.detail.value };
    }

    async handleSave() {
        try {
            const validation = validateForm(
                this.basicData,
                { required: ['category', 'role'] },
                this.template,
            );

            if (!validation.isValid) return;

            this.isLoading = true;
            const data = await addRole({ category: this.basicData.category, role: this.basicData.role });
            if (data.data && data.success) {
                this.dispatchEvent(new CustomEvent('roleadded', { detail: true }));
                const message = {
                    roleAdded: true,
                    communityIdentity: this.basicData.category
                }
                publish(this.messageContext, ROLE_CHANNEL, message);
                if (this.basicData.category === 'Investor') {
                    showToast(this, {
                        title: 'Request Submitted',
                        message: 'Your investor request is under review. We will update you soon.',
                        variant: 'warning'
                    });
                } else {
                    await refreshApex(this._wiredRolesResult)
                    showToast(this, { title: 'Success', message: 'Role added successfully', variant: 'success' });
                }
                const dialog = this.template.querySelector('c-dialog');
                if (dialog) dialog.close();
                console.log('currentRoles ', JSON.stringify(this.currentRoles));
                this.resetForm();
            } else if (!data.success) {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        } finally {
            this.isLoading = false;
        }
    }
    async handleDeleteRole(event) {
        const roleValue = event.currentTarget.dataset.role;
        try {
            this.isLoading = true;
            const response = await deleteRole({ role: roleValue, userId: this.userId });
            if (response.data && response.success) {
                const message = {
                    roleDeleted: true,
                    communityIdentity: roleValue
                }
                publish(this.messageContext, ROLE_CHANNEL, message);

                await refreshApex(this._wiredRolesResult)
                showToast(this, { title: 'Success', message: 'Community Identity deleted successfully', variant: 'success' });
                this.dispatchEvent(new CustomEvent('roledeleted', { detail: true }));
                this.handleClose();
            } else if (!response.success) {
                showToast(this, { title: 'Error', message: response.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        } finally {
            this.isLoading = false;
        }
    }

    // --- Shared ---
    resetForm() {
        this.basicData = { ...this.basicData, category: '', role: '' };
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant,
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

    handleClose() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }
}