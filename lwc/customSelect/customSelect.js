import { LightningElement, api, track } from 'lwc';

export default class CustomSelect extends LightningElement {

    @api label = '';
    @api placeholder = 'Select an option';
    @api disabled = false;
    @api name;
    _value = '';
    @api variant = 'standard'; 
    _options = []
    @api groups = []; 
    @api variantHeight = '';

    @track isOpen = false;
    @track selectedLabel = '';
    @track focusedIndex = -1;
    @track showScrollUp = false;
    @track showScrollDown = false;
    @track searchQuery = '';
    @api optiontextvariant;

    hasError = false;
    errorMessage = '';

connectedCallback() {
    this._handleOutsideClick = this.handleOutsideClick.bind(this);
    document.addEventListener('click', this._handleOutsideClick);
}
disconnectedCallback() {
    document.removeEventListener('click', this._handleOutsideClick);
}

    renderedCallback() {
        if (this.isOpen) {
            this.updateScrollButtons();
        }
    }
     get optiontext(){
        return `option-text ${this.optiontextvariant}`;
    }

    @api
    get value() {
        return this._value;
    }
    set value(val) {
        this._value = val;
        this.updateSelectedLabel();
    }

    @api
    get options() {
        return this._options;
    }
    set options(value) {
        this._options = value || [];
        if (this._options.length > 0) {
            const stillValid = this._options.some(opt => opt.value === this._value);
            if (!stillValid) {
                this._value = '';
                this.selectedLabel = '';
            }
        }

        this.updateSelectedLabel();
    }

    get hasGroups() {
        return this.groups && this.groups.length > 0;
    }

    get flatOptions() {
        if (this.hasGroups) {
            return this.groups.flatMap(group => group.options || []);
        }
        return this.options;
    }
    get filteredOptions() {
        const q = this.searchQuery.toLowerCase();
        if (!q) return this.options;
        return this.options.filter(opt => opt.label.toLowerCase().includes(q));
    }

    get filteredGroups() {
        const q = this.searchQuery.toLowerCase();
        if (!q) return this.groups;
        return this.groups.map(group => ({
            ...group,
            options: (group.options || []).filter(opt => opt.label.toLowerCase().includes(q))
        })).filter(group => group.options.length > 0);
    }

    get noResults() {
        if (this.hasGroups) {
            return this.filteredGroups.length === 0;
        }
        return this.filteredOptions.length === 0;
    }

    get displayValue() {
        return this.selectedLabel || this.placeholder;
    }

    get triggerClass() {
        return `select-trigger ${this.disabled ? 'disabled' : ''} ${this.isOpen ? 'open' : ''} ${this.hasError ? 'error' : ''}`;
    }

    get contentClass() {
        return `select-content ${this.isOpen ? 'open' : ''} ${this.variantHeight}`;
    }

    get tabIndex() {
        if (this.disabled) return -1
        return 0;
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

    updateSelectedLabel() {
        const allOptions = this.flatOptions;
        const selected = allOptions.find(opt => opt.value === this.value);
        this.selectedLabel = selected ? selected.label : '';
    }

    handleTriggerClick(event) {
        event.stopPropagation();
        if (!this.disabled) {
            window.dispatchEvent(
                new CustomEvent('selectopened', { detail: this })
            );
            this.hasError = false;
            this.errorMessage = '';
            this.isOpen = !this.isOpen;
            if (this.isOpen) {
                this.searchQuery = '';
                this.focusedIndex = this.flatOptions.findIndex(opt => opt.value === this.value);
                setTimeout(() => {
                    this.scrollToSelected();
                    const searchInput = this.template.querySelector('.search-input');
                    if (searchInput) searchInput.focus();
                }, 10);
            }
            this.dropdownHeight();
        }
    }

    handleOtherSelectOpen = (event) => {
        if (event.detail !== this) {
            this.isOpen = false;
        }
    };

handleDocumentClick(event) {
    const path = event.composedPath();
    if (!path.includes(this.template.host)) {
        this.isOpen = false;
    }
}
handleOutsideClick(event) {
    const path = event.composedPath();
    if (!path.includes(this.template.host)) {
        this.isOpen = false;
    }
}
    handleOptionClick(event) {
            event.stopPropagation();
        const selectedValue = event.currentTarget.dataset.value;
        const selectedOption = this.flatOptions.find(opt => opt.value === selectedValue);

        if (selectedOption && !selectedOption.disabled) {
            this.value = selectedValue;
            this.updateSelectedLabel();
            this.searchQuery = '';
            this.isOpen = false;

            // Dispatch change event
            this.dispatchEvent(new CustomEvent('select', {
                detail: { value: this.value, label: this.selectedLabel, field: this.name }
            }));
        }
    }

    handleSearchInput(event) {
     event.stopPropagation();
        this.searchQuery = event.target.value;
        this.focusedIndex = -1;
        this.updateScrollButtons();
    }

    handleSearchClick(event) {
        event.stopPropagation();
    }

    handleKeyDown(event) {
        if (this.disabled) return;

        const allOptions = this.flatOptions;
        const enabledOptions = allOptions.filter(opt => !opt.disabled);

        switch (event.key) {
            case 'Enter':
            case ' ':
                event.preventDefault();
                if (!this.isOpen) {
                    this.isOpen = true;
                } else if (this.focusedIndex >= 0) {
                    const option = allOptions[this.focusedIndex];
                    if (option && !option.disabled) {
                        this.value = option.value;
                        this.updateSelectedLabel();
                        this.isOpen = false;
                        this.dispatchEvent(new CustomEvent('change', {
                            detail: { value: this.value, label: this.selectedLabel }
                        }));
                    }
                }
                break;
            case 'ArrowDown':
                event.preventDefault();
                if (!this.isOpen) {
                    this.isOpen = true;
                } else {
                    let nextIndex = this.focusedIndex + 1;
                    while (nextIndex < allOptions.length && allOptions[nextIndex].disabled) {
                        nextIndex++;
                    }
                    if (nextIndex < allOptions.length) {
                        this.focusedIndex = nextIndex;
                        this.scrollToFocused();
                    }
                }
                break;
            case 'ArrowUp':
                event.preventDefault();
                if (this.isOpen) {
                    let prevIndex = this.focusedIndex - 1;
                    while (prevIndex >= 0 && allOptions[prevIndex].disabled) {
                        prevIndex--;
                    }
                    if (prevIndex >= 0) {
                        this.focusedIndex = prevIndex;
                        this.scrollToFocused();
                    }
                }
                break;
            case 'Escape':
                event.preventDefault();
                this.isOpen = false;
                break;
        }
    }

    handleScrollUp() {
        const viewport = this.template.querySelector('.select-viewport');
        if (viewport) {
            viewport.scrollTop -= 50;
        }
    }

    handleScrollDown() {
        const viewport = this.template.querySelector('.select-viewport');
        if (viewport) {
            viewport.scrollTop += 50;
        }
    }

    handleViewportScroll() {
        this.updateScrollButtons();
    }

    updateScrollButtons() {
        const viewport = this.template.querySelector('.select-viewport');
        if (viewport) {
            this.showScrollUp = viewport.scrollTop > 0;
            this.showScrollDown = viewport.scrollTop < (viewport.scrollHeight - viewport.clientHeight);
        }
    }

    scrollToSelected() {
        const selectedItem = this.template.querySelector('.select-item.selected');
        if (selectedItem) {
            selectedItem.scrollIntoView({ block: 'nearest' });
        }
    }

    scrollToFocused() {
        const items = this.template.querySelectorAll('.select-item');
        if (items[this.focusedIndex]) {
            items[this.focusedIndex].scrollIntoView({ block: 'nearest' });
        }
    }

    dropdownHeight() {
        const childHeight = this.template.querySelector(".select-container").offsetHeight;
        this.dispatchEvent(new CustomEvent("selectClick", {
            detail: { height: childHeight }
        }))
    }

    isSelected(value) {
        return this.value === value;
    }

    isFocused(index) {
        return this.focusedIndex === index;
    }

    getOptionClass(option, index) {
        const classes = ['select-item'];
        if (this.isSelected(option.value)) classes.push('selected');
        if (this.isFocused(index)) classes.push('focused');
        if (option.disabled) classes.push('disabled');
        return classes.join(' ');
    }
}