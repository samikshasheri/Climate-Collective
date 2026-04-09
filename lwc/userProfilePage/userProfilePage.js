import { LightningElement, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation'

import isOrganization from '@salesforce/apex/ProfileDetailsController.isOrganization'

import { showToast, getRecordId } from 'c/utility';

export default class UserProfilePage extends LightningElement {
    recordId = '';
    isOrg = false;
    isLoading = true;

    @wire(CurrentPageReference)
    wiredPageReference(currentPageReference) {
        this.recordId = getRecordId(currentPageReference);
    }

    @wire(isOrganization, { userId: '$recordId' })
    wiredOrg(result) {
        const { data, error } = result;
        if (data !== null && data !== undefined) {
            if (data.data != null && data.success) {
                this.isOrg = data.data;
                this.isLoading = false;
            } else if(!data.success) {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } else if (error) {
            this.isLoading = false;
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }
}