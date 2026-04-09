import { LightningElement, api } from 'lwc';

export default class DialogFooter extends LightningElement {
    @api className = '';

    get footerClasses() {
        return `dialog-footer ${this.className}`;
    }
}