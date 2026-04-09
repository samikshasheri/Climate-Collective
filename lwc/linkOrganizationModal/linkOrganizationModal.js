import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';

import searchAccounts from '@salesforce/apex/LinkOrganizationController.searchAccounts';
import linkOrganization from '@salesforce/apex/LinkOrganizationController.linkOrganization';
import getMemberType from '@salesforce/apex/LinkOrganizationController.getMemberType';

import { getRecordId, showToast, createOptions, validateInput, validateForm } from 'c/utility';

export default class LinkOrganizationModal extends NavigationMixin(LightningElement) {
    @api isOpen = false;
    @api recordId;
    @track searchTerm = '';
    @track accounts = [];
    @track selectedCompany = null;
    @track step = 'search';
    @track isSearching = false;
    isLoading = false;

    memberTypeOptions = [];

    searchText = ''
    isAccountAvailable = true;

    formData = {
        linkedin: '',
        memberType: ''
    }

    @api role = '';
    searchTimeout;

    get isSearchStep() {
        return this.step === 'search';

    }
    get isRoleStep() {
        return this.step === 'role-selection';

    }

    get hasFilteredCompanies() {
        return this.accounts.length > 0;

    }

    get stepTitle() {
        return this.isSearchStep ? 'Link Organization' : 'Link Confirmation';

    }
    get searchTermExist() {
        return !!this.searchTerm;

    }

    get disableBtn() {
        return !this.selectedCompany;
    }

    @wire(CurrentPageReference)
    wiredReference(currentPageReference) {
        this.recordId = getRecordId(currentPageReference);

    }

    handleSearchChange(event) {
        this.searchTerm = event.detail.value;
        const validInput = validateInput(searchAccounts);
        if (!validInput.isValid) return;
        clearTimeout(this.searchTimeout);
        this.searchTimeout = setTimeout(() => { this.searchAccounts(); }, 300);
    }

    async searchAccounts() {
        if (!this.searchTerm || this.searchTerm.length < 2) {
            this.accounts = []; return;

        }
        try {
            this.isSearching = true;
            this.searchText = 'Loading...'
            this.accounts = await searchAccounts({ searchTerm: this.searchTerm, role: this.role });
            if (this.accounts.length == 0) {
                this.searchText = 'No companies found'
                this.isAccountAvailable = false;
            }
            else {
                this.isAccountAvailable = true;
            }
        } catch (error) {
            this.accounts = [];
            this.dispatchEvent(new ShowToastEvent({ title: 'Error', message: error.body?.message || 'Failed to search accounts', variant: 'error' }));
        } finally {
            this.isSearching = false;

        }
    }

    async handleCompanySelect(event) {
        const id = event.currentTarget.dataset.id;
        this.selectedCompany = this.accounts.find(acc => acc.id === id);
        this.step = 'role-selection';

        this.formData = {
        linkedin: '',
        memberType: ''
    };

        try {
            const member = await getMemberType();
            this.memberTypeOptions = createOptions(member.data);
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body?.message, variant: 'error' })
        }
    }

    handleChange(event) {
        const { field, value } = event.detail;
        console.log('field ', field, 'value ', value)
        this.formData = { ...this.formData, [field]: value };
    }

    async handleLinkCompany() {
        if (!this.selectedCompany || !this.recordId) return;
        this.isSearching = true; 

        const validation = validateForm(
            this.formData,
            {
                required: ['memberType'],
                fieldValidation: {
                    linkedin: { type: 'URL' }
                }
            },
            this.template
        )

        if (!validation.isValid) return;

        const payload = {
            linkedin: this.formData.linkedin,
            memberType: this.formData.memberType
        }

        try {
            this.isLoading = true;
            const response = await linkOrganization({ userId: this.recordId, accountId: this.selectedCompany.id, wrap: payload });
            if (!response.success) {
                showToast(this, { title: 'Info', message: response.message, variant: 'info' });
                return;
            }
            this.isSearching = false;
            showToast(this, { title: 'Success', message: 'Your request to join this organization has been sent for approval.', variant: 'success' });
            this.closeDialog();
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' })
        } finally {
            this.isLoading = false
        }
    }

    handleBack() {
        this.step = 'search';
        this.selectedCompany = null;

    }

    handleOpenDialog() {
        this.isOpen = true;
        this.dispatchEvent(new CustomEvent('open'))
    }

    closeDialog() {
        const linkDialog = this.template.querySelector('c-dialog')
        if(linkDialog) linkDialog.close();

    }

    handleClose() {
        this.isOpen = false;
        this.searchTerm = '';
        this.accounts = [];
        this.selectedCompany = null;
        this.step = 'search';
        this.dispatchEvent(new CustomEvent('close'));
        this.formData = {
            linkedin: '',
            memberType: '',
        }
    }
}