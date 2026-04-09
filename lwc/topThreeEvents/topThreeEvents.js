import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getTopThreeEventsByUserRole from '@salesforce/apex/EventsController.getTopThreeEventsByUserRole';

export default class TopThreeEvents extends NavigationMixin(LightningElement) {
    events = [];
    error;
    isLoading = true;

    @wire(getTopThreeEventsByUserRole)
    wiredEvents({ error, data }) {
        this.isLoading = false;
        if (data) {
            this.events = data.map(event => ({
                ...event,
                hasRegistrationUrl: Boolean(event.registrationUrl),
                fallbackRegistrationUrl: `/s/register-now?eventId=${event.id}&banner=${encodeURIComponent(event.bannerImageUrl || '')}`
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.events = [];
        }
    }

    get hasEvents() {
        return this.events && this.events.length > 0;
    }

    navigateToAllEvents() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: '/events'
            }
        });
    }
       handleCardClick(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'Mosambi_Events_Detail__c',
                actionName: 'view'
            }
        });
    }

    stopPropagation(event) {
        event.stopPropagation();
    }
}