import { LightningElement, wire, track } from 'lwc';
import getConnectionCounts from "@salesforce/apex/ProfileDetailsController.getConnectionCounts";
import getPrimaryRole from "@salesforce/apex/ProfileDetailsController.getPrimaryRole";
import userId from '@salesforce/user/Id';
import { getRecord } from 'lightning/uiRecordApi';
import NAME_FIELD from '@salesforce/schema/User.Name';
import PROFILE_PIC_FIELD from '@salesforce/schema/User.FullPhotoUrl';
import BANNER_FIELD from '@salesforce/schema/User.Banner_image__c';

const FIELDS = [NAME_FIELD, PROFILE_PIC_FIELD, BANNER_FIELD];

export default class AccountProfile extends LightningElement {
    userId = userId;
    name;
    photoUrl;
    bannerUrl;
    role;
    @track following;
    @track followers;

    @wire(getRecord, { recordId: '$userId', fields: FIELDS })
    userData({ error, data }) {
        if (data) {
            this.name = data.fields.Name.value;

            const customPhoto = data.fields.FullPhotoUrl.value;
            this.photoUrl = customPhoto ? customPhoto : null;

            this.bannerUrl = data.fields.Banner_image__c.value;
        } else if (error) {
           
        }
    }

    @wire(getPrimaryRole, { targetId: '$userId'})
    PrimaryRoledata({ error, data }) {
        if (data) {
            this.role = data.data;
        } else if (error) {
          showToast(this, {title: 'Error', message: error.message.body, variant: 'error'});
        }
    }

    @wire(getConnectionCounts,{userId:'$userId'})
    connectionsdata({ error, data}){
        if(data){
            this.following = data.data.following;
            this.followers = data.data.followers;
        } else if (error) {
            showToast(this, {title: 'Error', message: error.message.body, variant: 'error'});
        }
    }

    handleCardClick() {
        if (!this.userId) return;

        const currentPath = window.location.pathname;
        const currentUrl = window.location.href;
        let detailUrl;

        if (currentPath.includes('/s/')) {
            const baseUrl = currentUrl.split('/s/')[0];
            detailUrl = `${baseUrl}/s/detail/${this.userId}`;
        } else {
            detailUrl = `/detail/${this.userId}`;
        }

        window.location.href = detailUrl;
    }
}