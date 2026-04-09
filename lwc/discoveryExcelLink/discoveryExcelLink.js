import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';

const FIELDS = [
    'Discovery_Hub__c.Name',
    'Discovery_Hub__c.File__c'
];

export default class DiscoveryExcelLink extends LightningElement {
    @api recordId;

    discoveryName;
    fileUrl;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredRecord({ data, error }) {
        if (data) {
            this.discoveryName = data.fields.Name.value;
            this.fileUrl = data.fields.File__c?.value;
        } else if (error) {
            console.error(error);
        }
    }

    handleClick(event) {
        event.preventDefault();
        if (this.fileUrl) {
            window.open(this.fileUrl, '_blank');
        }
    }

    get hasFile() {
        return this.discoveryName && this.fileUrl;
    }
}