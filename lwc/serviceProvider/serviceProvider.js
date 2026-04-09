import { LightningElement, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getPicklistValues from '@salesforce/apex/ProfileDetailsController.getPicklistValues';
import getAllProviders from '@salesforce/apex/ServiceProviderController.getAllProviders';
import getAllFeeStructures from '@salesforce/apex/ServiceProviderController.getAllFeeStructures';
import submitInterest from '@salesforce/apex/ServiceProviderController.submitInterest';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import ServiceProviderdefault from '@salesforce/resourceUrl/ServiceProviderdefault';
import getRedirectUrl from '@salesforce/apex/ServiceProviderController.getRedirectUrl';
import IS_GUEST from '@salesforce/user/isGuest';

const SQL_INJECTION_REGEX = /(\b(select|insert|delete|update|drop|union|alter|create|truncate|exec|execute|cast|convert|char|nchar|varchar)\b|--|;|\/\*|\*\/|=|'|`)/i;

const XSS_REGEX = /<\s*script[\s\S]*?>[\s\S]*?<\s*\/\s*script\s*>|<[^>]*>|javascript\s*:|on\w+\s*=|&lt;|&gt;|&#|<\s*img|<\s*iframe|<\s*svg|<\s*object|<\s*embed/i;

export default class ServiceProvider extends NavigationMixin(LightningElement) {

    // ================= STATE =================
    @track isModalOpen = false;
    @track showGuestModal = false;
    @track selectedProviderId = null;

    @track interestMessage = '';
    @track interestFirstName = '';
    @track interestLastName = '';
    @track interestEmail = '';
    @track interestPhone = '';
    @track interestCompany = '';

    @track firstNameError = '';
    @track lastNameError = '';
    @track emailError = '';
    @track phoneError = '';
    @track companyError = '';
    @track messageError = '';

    // ================= CSS CLASS GETTERS FOR ERROR STYLING =================
    get firstNameInputClass() {
        return this.firstNameError ? 'input-error' : '';
    }

    get lastNameInputClass() {
        return this.lastNameError ? 'input-error' : '';
    }

    get emailInputClass() {
        return this.emailError ? 'input-error' : '';
    }

    get phoneInputClass() {
        return this.phoneError ? 'input-error' : '';
    }

    get companyInputClass() {
        return this.companyError ? 'input-error' : '';
    }

    get messageInputClass() {
        return this.messageError ? 'interest-modal-text-area input-error' : 'interest-modal-text-area';
    }

    // ================= GETTER FOR GUEST STATUS =================
    get isGuest() {
        return IS_GUEST;
    }

    // @wire(getPicklistValues, {
    //     objName: 'Account',
    //     fieldName: 'Industry_Focus__c'
    // })
    // wiredIndustryPicklist({ data, error }) {
    //     if (data) {
    //         this.industryOptions = [...data]
    //             .sort((a, b) => a.localeCompare(b))
    //             .map((label, i) => ({
    //                 key: 'ind_' + i,
    //                 label: label
    //             }));
    //     }
    // }
    @wire(getPicklistValues, {
    objName: 'Account',
    fieldName: 'Industry_Focus__c'
    })
    wiredIndustryPicklist({ data, error }) {
        if (data) {
            if (data.success && data.data) {
                this.industryOptions = [...data.data]
                    .sort((a, b) => a.localeCompare(b))
                    .map((label, i) => ({
                        key: 'ind_' + i,
                        label: label
                    }));
            } else if (!data.success) {
                this.industryOptions = [];
            }
        }
    }
    @wire(getAllFeeStructures)
    wiredFeeStructures({ data, error }) {
        if (data) {
            this.feeOptions = data;
        }
    }

    // ================= DATA =================
    allProviders = [];
    @track filteredProviders = [];
    @track pagedProviders = [];
    noData = false;

    // ================= FILTER STATE =================
    searchKey = '';
    selectedIndustry = '';
    selectedFeeStructure = '';

    @track industryOptions = [];
    @track feeOptions = [];

    // ================= PAGINATION =================
    currentPage = 1;
    pageSize = 9;

    // ================= DROPDOWN STATE =================
    @track showIndustryDropdown = false;
    @track showFeeDropdown = false;

    // ================= LIFECYCLE =================
    connectedCallback() {
        this.loadProviders();
        this.handleOutsideClick = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this.handleOutsideClick);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this.handleOutsideClick);
    }

    get industryHeadingClass() {
        return `filter-heading ${this.showIndustryDropdown ? 'open' : ''}`;
    }

    get feeHeadingClass() {
        return `filter-heading ${this.showFeeDropdown ? 'open' : ''}`;
    }

    // ================= LOAD DATA =================
    loadProviders() {
        getAllProviders()
            .then(result => {
                const mapped = result.map(p => ({
                    ...p,
                    id: p.id,
                    fee: (p.fee !== null && p.fee !== undefined && p.fee !== '') ? p.fee : 0,
                    coverphoto: p.coverphoto ? p.coverphoto : ServiceProviderdefault,
                    durationDisplay: p.averageProjectPeriod || 'N/A',
                    serviceOffering: p.serviceOffering || 'N/A',
                    industryFocusDisplay: p.industryFocus
                    ? p.industryFocus.split(';').map(v => v.trim()).join(', ')
                    : 'N/A',
                    showFullDescription: false,
                    descriptionClass: 'provider-description collapsed',
                    viewMoreLabel: 'View more',
                    ratingStars: Array.from({ length: 5 }, (_, i) => ({
                        id: i,
                        class: p.customerRating
                            ? (i < Math.floor(p.customerRating) ? 'star filled-star' : 'star empty-star')
                            : 'star no-rating-star'
                    }))
                }));

                this.allProviders = mapped;
                this.filteredProviders = mapped;

                this.currentPage = 1;
                this.updatePagedProviders();
                this.noData = mapped.length === 0;
            })
            .catch(() => {
                this.noData = true;
            });
    }

    // ================= SEARCH =================
    handleSearch(event) {
        this.searchKey = event.target.value.toLowerCase().trim();
        this.applyFilters();
    }

    // ================= DROPDOWN TOGGLES =================
    toggleIndustryDropdown(event) {
        event.stopPropagation();
        this.showIndustryDropdown = !this.showIndustryDropdown;
        this.showFeeDropdown = false;
    }

    toggleFeeDropdown(event) {
        event.stopPropagation();
        this.showFeeDropdown = !this.showFeeDropdown;
        this.showIndustryDropdown = false;
    }

    handleIndustryFilter(event) {
        event.stopPropagation();
        this.selectedIndustry = event.currentTarget.dataset.value || '';
        this.showIndustryDropdown = false;
        this.applyFilters();
    }

    handleFeeFilter(event) {
        event.stopPropagation();
        this.selectedFeeStructure = event.currentTarget.dataset.value || '';
        this.showFeeDropdown = false;
        this.applyFilters();
    }

    get industryHeadingText() {
        return this.selectedIndustry || 'All Industries';
    }

    get feeHeadingText() {
        return this.selectedFeeStructure || 'All Fee Structures';
    }

    // ================= APPLY FILTERS =================
    applyFilters() {
        this.filteredProviders = this.allProviders.filter(p => {
            const matchesSearch =
                !this.searchKey ||
                p.name?.toLowerCase().includes(this.searchKey) ||
                p.serviceOffering?.toLowerCase().includes(this.searchKey);

            const matchesIndustry =
                !this.selectedIndustry ||
                (p.industryFocus &&
                p.industryFocus.split(';').map(v => v.trim()).includes(this.selectedIndustry.trim()));
            const matchesFee =
                !this.selectedFeeStructure ||
                p.feeStructure === this.selectedFeeStructure;

            return matchesSearch && matchesIndustry && matchesFee;
        });

        this.currentPage = 1;
        this.updatePagedProviders();
        this.noData = this.filteredProviders.length === 0;
    }

    // ================= PAGINATION =================
    updatePagedProviders() {
        const start = (this.currentPage - 1) * this.pageSize;
        const end = start + this.pageSize;
        this.pagedProviders = this.filteredProviders.slice(start, end);
    }

    get totalPages() {
        return Math.ceil(this.filteredProviders.length / this.pageSize);
    }

    prevPage() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.updatePagedProviders();
        }
    }

    nextPage() {
        if (this.currentPage < this.totalPages) {
            this.currentPage++;
            this.updatePagedProviders();
        }
    }

    get isPrevDisabled() {
        return this.currentPage === 1;
    }

    get isNextDisabled() {
        return this.currentPage === this.totalPages;
    }

    // ================= CARD CLICK =================
    handleCardClick(event) {
        const clickedElement = event.target;
        const isButton = clickedElement.tagName === 'BUTTON' ||
            clickedElement.closest('button') !== null;

        if (isButton) return;

        event.preventDefault();
        event.stopPropagation();

        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;

        if (this.isGuest) {
            this.showGuestModal = true;
            return;
        }

        getRedirectUrl({ serviceProviderId: recordId })
            .then(url => {
                window.location.href = url;
            })
            .catch(() => {});
    }

    clearFilters() {
        this.selectedIndustry = '';
        this.selectedFeeStructure = '';
        this.showIndustryDropdown = false;
        this.showFeeDropdown = false;
        this.filteredProviders = [...this.allProviders];
        this.noData = this.allProviders.length === 0;
        this.updatePagedProviders();
    }

    stopCardClick(event) {
        event.stopPropagation();
    }

    handleViewMore(event) {
        event.stopPropagation();
        const providerId = event.currentTarget.dataset.id;

        const updatedProviders = [];
        for (let i = 0; i < this.pagedProviders.length; i++) {
            const p = this.pagedProviders[i];
            if (p.id === providerId) {
                const expanded = !p.showFullDescription;
                updatedProviders.push({
                    ...p,
                    showFullDescription: expanded,
                    descriptionClass: expanded
                        ? 'provider-description expanded'
                        : 'provider-description collapsed',
                    viewMoreLabel: expanded ? 'View less' : 'View more'
                });
            } else {
                updatedProviders.push({ ...p });
            }
        }

        this.pagedProviders = updatedProviders;
    }

    // ================= VIEW DETAILS =================
    handleViewDetails(event) {
        event.stopPropagation();
        event.preventDefault();

        const serviceProviderId = event.currentTarget.dataset.id;
        if (!serviceProviderId) return;

        getRedirectUrl({ serviceProviderId: serviceProviderId })
            .then(url => {
                window.location.href = url;
            })
            .catch(() => {
                this.showToast('Error', 'Unable to load profile. Please try again.', 'error');
            });
    }

    handleOutsideClick(event) {
        const clickedInsideFilter =
            event.target.closest('.filter-container') ||
            event.target.closest('.filter-heading') ||
            event.target.closest('.dropdown-list');

        if (!clickedInsideFilter) {
            this.showIndustryDropdown = false;
            this.showFeeDropdown = false;
        }
    }

    // ================= SEND INTEREST =================
    handleSendInterest(event) {
        event.preventDefault();
        event.stopPropagation();

        if (this.isGuest) {
            this.showGuestModal = true;
            return;
        }

        this.selectedProviderId = event.currentTarget.dataset.id;
        this.isModalOpen = true;
    }

    closeModal() {
        this.isModalOpen = false;
        this.resetInterestForm();
    }

    // ================= GUEST MODAL =================
    closeGuestModal() {
        this.showGuestModal = false;
    }

    stopModalClick(event) {
        event.stopPropagation();
    }

    goToRegister() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: '/login/SelfRegister' }
        });
    }

    goToLogin() {
        this.showGuestModal = false;
        this[NavigationMixin.Navigate]({
            type: 'comm__loginPage',
            attributes: { actionName: 'login' }
        }).catch(() => {
            window.location.href = '/login';
        });
    }

    // ================= SECURITY CHECKS =================
    hasSqlInjection(value) {
        if (!value) return false;
        if (SQL_INJECTION_REGEX.test(value)) return true;
        if (XSS_REGEX.test(value)) return true;
        if (/<\s*script/i.test(value)) return true;
        return false;
    }

    isDangerous(value) {
        if (!value) return false;
        return /<\s*script/i.test(value) || this.hasSqlInjection(value);
    }

    // ================= FORM HANDLERS =================
    onFirstNameChange(e) {
        this.interestFirstName = e.target.value;
        if (this.isDangerous(this.interestFirstName)) {
            this.firstNameError = 'Scripts and special characters are not allowed.';
        } else {
            this.firstNameError = '';
        }
    }

    onLastNameChange(e) {
        this.interestLastName = e.target.value;
        if (this.isDangerous(this.interestLastName)) {
            this.lastNameError = 'Scripts and special characters are not allowed.';
        } else {
            this.lastNameError = '';
        }
    }

    onEmailChange(e) {
        this.interestEmail = e.target.value;
        if (this.isDangerous(this.interestEmail)) {
            this.emailError = 'Scripts and special characters are not allowed.';
        } else {
            this.emailError = '';
        }
    }

    onPhoneChange(e) {
        let value = e.target.value;
        value = value.replace(/[^+0-9]/g, '');

        if (value.includes('+')) {
            const parts = value.split('+');
            value = '+' + parts.join('').replace(/\+/g, '');
        }

        value = value.slice(0, 15);
        this.interestPhone = value;
        e.target.value = value;
        this.phoneError = '';
    }

    onCompanyChange(e) {
        this.interestCompany = e.target.value;
        if (this.isDangerous(this.interestCompany)) {
            this.companyError = 'Scripts and special characters are not allowed.';
        } else {
            this.companyError = '';
        }
    }

    onInterestChange(e) {
        this.interestMessage = e.target.value;
        if (this.isDangerous(this.interestMessage)) {
            this.messageError = 'Scripts and special characters are not allowed.';
        } else {
            this.messageError = '';
        }
    }

    // ================= VALIDATION METHODS =================
    validateFirstName() {
        const alphaSpaceRegex = /^[A-Za-z]+([ -][A-Za-z]+)*$/;
        if (!this.interestFirstName.trim()) {
            this.firstNameError = 'Complete this field.';
        } else if (this.isDangerous(this.interestFirstName)) {
            this.firstNameError = 'Scripts and special characters are not allowed.';
        } else if (!alphaSpaceRegex.test(this.interestFirstName.trim())) {
            this.firstNameError = 'First Name should contain only letters and spaces.';
        } else {
            this.firstNameError = '';
        }
    }

    validateLastName() {
        const alphaSpaceRegex = /^[A-Za-z]+([ -][A-Za-z]+)*$/;
        if (!this.interestLastName.trim()) {
            this.lastNameError = 'Complete this field.';
        } else if (this.isDangerous(this.interestLastName)) {
            this.lastNameError = 'Scripts and special characters are not allowed.';
        } else if (!alphaSpaceRegex.test(this.interestLastName.trim())) {
            this.lastNameError = 'Last Name should contain only letters and spaces.';
        } else {
            this.lastNameError = '';
        }
    }

    validateEmail() {
        const emailRegex = /^[a-zA-Z0-9._+-]+@[a-zA-Z0-9-]+\.[a-zA-Z]{2,}(\.[a-zA-Z]{2,})?$/;
        if (!this.interestEmail.trim()) {
            this.emailError = 'Complete this field.';
        } else if (this.isDangerous(this.interestEmail)) {
            this.emailError = 'Scripts and special characters are not allowed.';
        } else if (!emailRegex.test(this.interestEmail.trim())) {
            this.emailError = 'Please enter a valid email address.';
        } else {
            this.emailError = '';
        }
    }

    validatePhone() {
        const internationalPhoneRegex = /^\+\d{11,13}$/;
        const localPhoneRegex = /^\d{10}$/;
        if (!this.interestPhone) {
            this.phoneError = 'Complete this field.';
        } else if (!internationalPhoneRegex.test(this.interestPhone) && !localPhoneRegex.test(this.interestPhone)) {
            this.phoneError = 'Phone must be 10 digits.';
        } else {
            this.phoneError = '';
        }
    }

    validateCompany() {
        const alphaSpaceHyphenRegex = /^[A-Za-z -]+$/;
        if (!this.interestCompany.trim()) {
            this.companyError = 'Complete this field.';
        } else if (this.isDangerous(this.interestCompany)) {
            this.companyError = 'Scripts and special characters are not allowed.';
        } else if (!alphaSpaceHyphenRegex.test(this.interestCompany.trim())) {
            this.companyError = 'Company name should contain only letters, spaces, and hyphens.';
        } else {
            this.companyError = '';
        }
    }

    validateMessage() {
        if (!this.interestMessage.trim()) {
            this.messageError = 'Complete this field.';
        } else if (this.isDangerous(this.interestMessage)) {
            this.messageError = 'Scripts and special characters are not allowed.';
        } else {
            this.messageError = '';
        }
    }

    // ================= SUBMIT =================
    async submitInterest() {
        if (this.isDangerous(this.interestMessage)) {
            this.messageError = 'Scripts and special characters are not allowed.';
            return;
        }
        if (this.isDangerous(this.interestFirstName)) {
            this.firstNameError = 'Scripts and special characters are not allowed.';
            return;
        }
        if (this.isDangerous(this.interestLastName)) {
            this.lastNameError = 'Scripts and special characters are not allowed.';
            return;
        }
        if (this.isDangerous(this.interestEmail)) {
            this.emailError = 'Scripts and special characters are not allowed.';
            return;
        }
        if (this.isDangerous(this.interestCompany)) {
            this.companyError = 'Scripts and special characters are not allowed.';
            return;
        }

        if (this.isGuest) {
            this.validateFirstName();
            this.validateLastName();
            this.validateEmail();
            this.validatePhone();
            this.validateCompany();
            this.validateMessage();

            if (
                this.firstNameError ||
                this.lastNameError ||
                this.emailError ||
                this.phoneError ||
                this.companyError ||
                this.messageError
            ) {
                return;
            }
        } else {
            this.validateMessage();
            if (this.messageError) return;
        }

        try {
            await submitInterest({
                accountId: this.selectedProviderId,
                message: this.interestMessage,
                firstName: this.interestFirstName,
                lastName: this.interestLastName,
                email: this.interestEmail,
                phone: this.interestPhone,
                company: this.interestCompany
            });

            this.showToast('Success', 'Your interest has been recorded successfully.', 'success');
            this.isModalOpen = false;
            this.resetInterestForm();

        } catch (error) {
            const msg = error?.body?.message || '';

            if (msg.includes('already expressed interest')) {
                this.showToast('Information', 'You have already expressed interest in this provider.', 'info');
                return;
            }

            const isNetworkError =
                !error?.body ||
                error?.status === 0 ||
                error?.message?.toLowerCase().includes('disconnected') ||
                error?.message?.toLowerCase().includes('network');

            const isMessageTooLong =
                msg.includes('STRING_TOO_LONG') ||
                msg.toLowerCase().includes('too long');

            if (isNetworkError) {
                this.showToast('Network Error', 'You appear to be offline. Please check your internet connection and try again.', 'error');
                return;
            }

            if (isMessageTooLong) {
                this.messageError = 'Message is too long. Please shorten it.';
                this.showToast('Error', this.messageError, 'error');
                return;
            }
            this.showToast('Error', 'Something went wrong. Please try again later.', 'error');
        }
    }

    // ================= RESET FORM =================
    resetInterestForm() {
        this.interestFirstName = '';
        this.interestLastName = '';
        this.interestEmail = '';
        this.interestPhone = '';
        this.interestCompany = '';
        this.interestMessage = '';

        this.firstNameError = '';
        this.lastNameError = '';
        this.emailError = '';
        this.phoneError = '';
        this.companyError = '';
        this.messageError = '';

        this.selectedProviderId = null;
    }

    // ================= TOAST =================
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant,
                mode: 'dismissable'
            })
        );
    }
}