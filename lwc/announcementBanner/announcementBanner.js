import { LightningElement,wire } from 'lwc';

import isOrganization from '@salesforce/apex/AccelerationProgramController.isOrganization';

export default class AnnouncementBanner extends LightningElement {

    isOrg = false;

    @wire(isOrganization)
    wiredOrganization({data,error}){
        if(data){
            this.isOrg = data;
        }
        else if(error){
            
        }
    }

    // Modal 1
    isRecordModalOpen = false;

    // Modal 2
    isEventFormOpen = false;

    // Modal 3
    isCollabFormOpen = false;


    openRecordModal() {
        this.isRecordModalOpen = true;
    }

    closeRecordModal() {
        this.isRecordModalOpen = false;
    }

    closeEventForm() {
        this.isEventFormOpen = false;
    }

    closeCollabForm() {
        this.isCollabFormOpen = false;
    }

    handleRecordSelection(event) {
        const selection = event.detail;

        this.isRecordModalOpen = false; 

        if (selection === "Active") {
            this.isEventFormOpen = true;   
        } else if (selection === "Collab") 
            this.isCollabFormOpen = true; 
        }
    }