import { LightningElement, api, track } from 'lwc';

export default class MultiSelectDropdown extends LightningElement {
    @api name;
    @api options = [];
    @api value = [];
    @api placeholder = 'Select items...';
    @api label;
    @api dropdownBtnVariant;
    @api optionbtn;

    @track isOpen = false;

    @track hasError = false;
    @track errorMessage = '';

    connectedCallback() {
        this.handleOutsideClick = this.handleOutsideClick.bind(this);
        document.addEventListener('mousedown', this.handleOutsideClick);
    }

    disconnectedCallback() {
        document.removeEventListener('mousedown', this.handleOutsideClick);
    }

   handleOutsideClick(event) {
    const path = event.composedPath();
    if (!path.includes(this.template.host)) {
        this.isOpen = false;
    }
}

    toggleDropdown() {
        this.isOpen = !this.isOpen;
    }

    stopEvent(event) {
        event.stopPropagation();
    }

    handleToggleOption(event) {
         event.stopPropagation();
        const optionValue = event.currentTarget.dataset.value;
        this.hasError = false;
        this.errorMessage = '';

        const newValue = this.value.includes(optionValue)
            ? this.value.filter(v => v !== optionValue)
            : [...this.value, optionValue];

        this.value = newValue;
        this.dispatchChange();
    }

    handleRemoveTag(event) {
         event.stopPropagation();
        const optionValue = event.currentTarget.dataset.value;
        this.value = this.value.filter(v => v !== optionValue);
        this.dispatchChange();
    }

    dispatchChange() {
        this.dispatchEvent(
            new CustomEvent('select', {
                detail: {
                    field: this.name,
                    value: [...this.value]
                },
            })
        );
    }

    get computedOptions() {
        return this.options.map(opt => ({
            ...opt,
            selected: this.value.includes(opt.value)
        }));
    }

    get selectedOptions() {
        return this.options.filter(opt => this.value.includes(opt.value));
    }

    get hasSelections() {
        return this.value.length > 0;
    }

    get displayText() {
        if (this.value.length === 0) return this.placeholder;
        if (this.value.length === 1) return this.selectedOptions[0]?.label;
        return `${this.value.length} selected`;
    }

    get displayTextClass() {
        return this.value.length === 0
            ? 'text-muted-foreground flex-1'
            : 'text-foreground flex-1';
    }

    get chevronClass() {
        return `chevron ${this.isOpen ? 'rotate' : ''}`;
    }
    get dropdownbtn(){
        const baseClasses = `dropdown-btn ${this.dropdownBtnVariant}`;
        return this.hasError ? `${baseClasses} error` : baseClasses;
    }
    get optionbutton(){
        return `option-btn ${this.optionbtn}`;
    }

    get showError() {
        return this.hasError && this.errorMessage;
    }

    @api
    clearError() {
        this.hasError = false;
        this.errorMessage = '';
    }

    @api
    setError(message) {
        this.hasError = true;
        this.errorMessage = message;
    }
}