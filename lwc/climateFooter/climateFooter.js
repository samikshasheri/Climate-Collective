import { LightningElement, wire } from 'lwc';
import FOOTER_ASSETS from '@salesforce/resourceUrl/FooterAssets';
import { NavigationMixin } from 'lightning/navigation';
import getFooterSettings from '@salesforce/apex/ClimateFooterController.getFooterSettings';
import { showToast } from 'c/utility';

export default class ClimateFooter extends NavigationMixin(LightningElement) {
    logoUrl = FOOTER_ASSETS + '/logo.svg';
    instagramIcon = FOOTER_ASSETS + '/instagram.svg';
    linkedinIcon = FOOTER_ASSETS + '/linkedin.svg';

    orgName = 'Climate Collective Network';
    currentYear = new Date().getFullYear();

    email = '';
    instagram = '';
    linkedin = '';
    address = '';

    @wire(getFooterSettings)
    wiredFooterSettings({ data, error }) {
        if (data && data.success && data.data) {
            this.email = data.data.email || '';
            this.instagram = data.data.instagram || '';
            this.linkedin = data.data.linkedin || '';
            this.address = data.data.address || '';
        } else if (error) {
            showToast(this, { title: "Error", message: error.body.message, variant: 'error' });
        }
    }

    get emailHref() {
        return this.email ? `mailto:${this.email}` : 'javascript:void(0);';
    }

    get addressLines() {
        return this.address ? this.address.split('\n') : [];
    }

    goToContactSupport() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: '/contactsupport'
            }
        });
    }
}