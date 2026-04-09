import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

export default class CalendarRedirectButton extends NavigationMixin(LightningElement) {

    @api name;
    @api userId = null;

    get buttonName() {
        return this.name;
    }

    navigateToCalendar() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                // FIX 1: Put userId in the URL as a query param, not in state
                // FIX 2: Use your full Experience site path
                url: `/mosambi/s/calendar?c__userId=${this.userId}`
            }
        });
    }
}