import { LightningElement, api } from 'lwc';

export default class DialogTitle extends LightningElement {
    @api className = '';

    get titleClasses() {
        return `dialog-title ${this.className}`;
    }
}