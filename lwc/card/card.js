import { LightningElement, api } from 'lwc';
export default class Card extends LightningElement {
    footer = '';
    get cardFooter() {
        return 'card-'+footer;
    }

    @api className = '';

    get cardContent() {
        return 'card-content ' + this.className;
    }
   
}