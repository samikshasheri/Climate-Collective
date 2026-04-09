import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getTheoryOfChangeData from '@salesforce/apex/TheoryOfChangeController.getTheoryOfChangeData';
import { CurrentPageReference } from 'lightning/navigation';
import { showToast } from 'c/utility';

export default class TheoryOfChangeTab extends LightningElement {

    userId;
    wiredResult;
    selectedRecords = null;
    isModalOpen = false;
    _isSelf = false;
    record = null;


    @wire(CurrentPageReference)
    getPageRef(pageRef) {
        if (pageRef && pageRef.attributes && pageRef.attributes.recordId) {
            this.userId = pageRef.attributes.recordId;
        }
    }

    @wire(getTheoryOfChangeData, { userId: '$userId' })
    wiredRecords(result) {
        this.wiredResult = result;
        const { data, error } = result;
        if (data) {
            if (data.success == true && data.data != null) {
                const batch = data.data;
                this.record = data.data[0];
            } else if (!data.success) {
                showToast(this, { title: 'Error', message: data.data.message, variant: 'error' });
            }
        } else if (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    get hasRecord() {
        return this.record != null
    }

    @api
    set isSelf(value) {
        return this._isSelf = value === true || value === 'true';
    }

    get isSelf() {
        return this._isSelf
    }
    get showOtherActivities() {
    return this.record &&
        Array.isArray(this.record.typeOfActivities) &&
        this.record.typeOfActivities.includes('Other');
}
    get viewTypeOfActivities() {
        if (!this.record || !this.record.typeOfActivities || this.record.typeOfActivities.length === 0) {
            return null;
        }
        return this.record.typeOfActivities.join(', ');
    }

    get viewCountriesOfOperation() {
        if (!this.record || !this.record.countriesOfOperation || this.record.countriesOfOperation.length === 0) {
            return null;
        }
        return this.record.countriesOfOperation.join(', ');
    }


    openModal() {
        if (this.record != null) {
            showToast(this, { title: 'Info', message: 'Only one Theory of Change is allowed per Foundation.', variant: 'info' });
            return;
        }
        this.isModalOpen = true;
        this.selectedRecords = null;
    }

    handleEdit(event) {
        const id = event.currentTarget.dataset.id;
        this.selectedRecords = this.record
        this.isModalOpen = true;
    }

    async handleSave() {
        await refreshApex(this.wiredResult);
        this.handleClose();
    }

    handleClose() {
        this.isModalOpen = false;
        this.selectedRecords = null;
    }
}