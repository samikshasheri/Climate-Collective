import { LightningElement, api,track } from 'lwc';
let PICKLIST_COUNTER = 0;


export default class UniversalPicklist extends LightningElement {
    @api name;
    @api disabled = false;
    @api label;
    @api options = [];
    @api value;
    @api placeholder = 'Select an option';
    @api required = false;
    @api externalError = '';



    @track open = false;
    @track touched = false;
    @track searchKey = '';
    @track highlightedIndex = -1;
    picklistId = ++PICKLIST_COUNTER;
    touchInProgress = false;
    static activePicklistId = null;

    // picklistId = Math.random().toString(36).substring(2, 9);

    errorMessage = 'This field is required.';



    get displayValue() {
        const selected = this.options.find(o => o.value === this.value);
        return selected ? selected.label : this.placeholder;
    }

    get valueClass() {
        return this.value ? 'value' : 'placeholder';
    }

    get triggerClass() {
        return `trigger ${this.showError ? 'error' : ''}`;
    }

    get showError() {
            if (this.externalError) {
        return false;
    }
        return this.required && this.touched && !this.value;
    }


get filteredOptions() {
    const query = (this.searchKey || '').toLowerCase().trim();

    if (!query) {
        return this.options.map((opt, index) => ({
            ...opt,
            className: `slds-listbox__item ${
                index === this.highlightedIndex ? 'highlighted' : ''
            }`
        }));
    }

    const filtered = this.options.filter(opt =>
        opt.label.toLowerCase().includes(query)
    );

    return filtered.map((opt, index) => ({
        ...opt,
        className: `slds-listbox__item ${
            index === this.highlightedIndex ? 'highlighted' : ''
        }`
    }));
}



    getOptionClass(event) {
    const index = event.currentTarget?.dataset?.index;
    return `slds-listbox__item ${
        Number(index) === this.highlightedIndex ? 'highlighted' : ''
    }`;
}

get listboxClass() {
    return `slds-listbox slds-listbox_vertical ${this.open ? 'open' : ''}`;
}




    toggle(event) {
        event.stopPropagation();
        if (this.disabled) return;

        this.open = !this.open;
        this.touched = true;
        this.highlightedIndex = -1;
    }



commitSelection(value) {
    this.open = false;
    this.value = value;
    this.searchKey = '';
    this.highlightedIndex = -1;

    this.dispatchEvent(
        new CustomEvent('change', {
            detail: {
                name: this.name,
                value
            },
            bubbles: true
        })
    );
}

handleContainerClick(event) {
    event.preventDefault();
    event.stopPropagation();

    if (this.disabled) return;

    const willOpen = !this.open;
    this.open = willOpen;
    this.touched = true;

    if (willOpen) {
        this.searchKey = '';
        this.highlightedIndex = -1;
    }

    // Notify parent
    this.dispatchEvent(
        new CustomEvent('toggle', {
            detail: { open: willOpen },
            bubbles: true,
            composed: true
        })
    );
}




handleSearchInput(event) {
    this.searchKey = event.target.value;
    this.highlightedIndex = -1;
}

get noResults() {
    const query = (this.searchKey || '').trim();
    return query && this.filteredOptions.length === 0;
}


stopPropagation(event) {
    event.stopPropagation();
}




handleTouchStart(event) {
    this.touchInProgress = true;
    this.handleContainerClick(event);
}


connectedCallback() {
    this._outside = (event) => {
        if (!this.template.contains(event.target)) {
            this.open = false;
            UniversalPicklist.activePicklistId = null;
        }
    };

    document.addEventListener('click', this._outside);
}



handleOptionTouch(event) {
    event.stopPropagation(); // allow scroll
    this.touchInProgress = true;
}


handleOptionClick(event) {
    if (this.touchInProgress) {
        this.touchInProgress = false;
    }

    event.preventDefault();
    event.stopPropagation();

    this.commitSelection(event.currentTarget.dataset.value);
}

closeIfNotActive() {
    if (UniversalPicklist.activePicklistId !== this.picklistId) {
        this.open = false;
    }
}



    handleKey(event) {
    if (this.disabled) return;

    // 🚫 Ignore key events when typing inside search input
    if (event.target.classList.contains('search-input')) {
        return;
    }

    const max = this.filteredOptions.length - 1;

    switch (event.key) {
        case 'ArrowDown':
            event.preventDefault();
            if (!this.open) {
                this.open = true;
                return;
            }
            this.highlightedIndex =
                this.highlightedIndex < max
                    ? this.highlightedIndex + 1
                    : 0;
            break;

        case 'ArrowUp':
            event.preventDefault();
            this.highlightedIndex =
                this.highlightedIndex > 0
                    ? this.highlightedIndex - 1
                    : max;
            break;

        case 'Enter':
            event.preventDefault();
            if (this.open && this.highlightedIndex >= 0) {
                const opt = this.filteredOptions[this.highlightedIndex];
                if (opt) this.commitSelection(opt.value);
            }
            break;

        case 'Escape':
            this.open = false;
            break;
    }
}



// handleKey(event) {
//     if (this.disabled) return;

//     if (event.key === 'Escape') {
//         this.open = false;
//     }
// }
getOptionClassByIndex(index) {
    return `slds-listbox__item ${
        index === this.highlightedIndex ? 'highlighted' : ''
    }`;
}



// connectedCallback() {
//     this._outside = (event) => {
//         if (!this.template.contains(event.target)) {
//             this.open = false;
//         }
//     };
//     document.addEventListener('click', this._outside);
//     document.addEventListener('touchstart', this._outside);
// }

disconnectedCallback() {
    document.removeEventListener('click', this._outside);
    document.removeEventListener('touchstart', this._outside);
}

openPicklist() {
    this.touched = true;
    this.open = true;

    window.dispatchEvent(
        new CustomEvent('picklist-opened', {
            detail: { id: this.picklistId }
        })
    );
}

@api close() {
    this.open = false;
}


    @api reportValidity() {
        this.touched = true;
        return !(this.required && !this.value);
    }

}