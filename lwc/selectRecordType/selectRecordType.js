import { LightningElement, api } from 'lwc';

export default class SelectRecordType extends LightningElement {
    _isOpen = false; 
    selectedValue = 'Active'; 

    @api
    get isOpen() {
        return this._isOpen;
    }
    set isOpen(value) {
        this._isOpen = value;
        if (value) {
            this.selectedValue = 'Active';
        }
    }

    get isActiveChecked() {
        return this.selectedValue === 'Active';
    }

    get isCollabChecked() {
        return this.selectedValue === 'Collab';
    }

    handleChange(event) {
        this.selectedValue = event.target.value;
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('closertmodal'));
    }

    handleNext() {
        this.dispatchEvent(
            new CustomEvent('recordselect', { detail: this.selectedValue })
        );
    }
}