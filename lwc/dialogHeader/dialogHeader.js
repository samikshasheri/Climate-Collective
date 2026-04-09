import { LightningElement, api } from 'lwc';

export default class DialogHeader extends LightningElement {
    @api className = '';

    get headerClasses() {
        return `dialog-header ${this.className}`;
    }
}