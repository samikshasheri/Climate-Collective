import { LightningElement, api } from 'lwc';

export default class DialogDescription extends LightningElement {
    @api className = '';

    get descriptionClasses() {
        return `dialog-description ${this.className}`;
    }
}