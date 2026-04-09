import { LightningElement, track, api } from 'lwc';

import { showToast } from 'c/utility'
export default class InvestmentThesis extends LightningElement {
    @track formData = {
        investmentThesis: '',
        lifecycle: '',
        domains: [],
        countries: [],
        dealSize: '',
        inSyndicate: '',
        leadRounds: '',
        founderType: '',
            otherFounderType: '',   // ← ADD THIS

        followOn: ''
    };

    activeFundCount = 1;

    @track activeFunds = [
        this.createEmptyFund()
    ];

    yesNoOptions = [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' }
    ];

    lifecycleOptions = [
        { label: 'Seed', value: 'Seed' },
        { label: 'Series A', value: 'Series A' },
        { label: 'Growth', value: 'Growth' },
        { label: 'Late Stage', value: 'Late Stage' }
    ];

    founderOptions = [
        { label: 'First-time Founder', value: 'First-time' },
        { label: 'Serial Entrepreneur', value: 'Serial' },
        { label: 'Other', value: 'Other' }   
    ];

    domainOptions = [
        { label: 'Energy', value: 'Energy' },
        { label: 'Mobility', value: 'Mobility' },
        { label: 'AgriTech', value: 'AgriTech' },
        { label: 'Circular Economy', value: 'Circular Economy' }
    ];

    countryOptions = [
        { label: 'India', value: 'India' },
        { label: 'USA', value: 'USA' },
        { label: 'UK', value: 'UK' },
        { label: 'Germany', value: 'Germany' }
    ];

    get showLeadRound() {
        return this.formData.inSyndicate === 'Yes';
    }
    get isOtherFounderType() {
    return this.formData.founderType === 'Other';
}

    createEmptyFund() {
        return {
            id: Date.now().toString(),
            description: '',
            size: '',
            avgCheque: '',
            requirements: {
                fileName: '',
                fileType: '',
                base64file: ''
            },
            lifecycle: '',
            domains: [],
            countries: [],
            dealSize: '',
            geoFocus: '',
            inviteInvestors: '',
            dealType: '',
            applyLink: ''
        };
    }

    handleChange(event) {
        const field = event.target.dataset.field;
        this.formData[field] = event.detail?.value || event.target.value;
    }

  handleSelect(event) {
    const field = event.target.dataset.field;
    const value = event.detail.value;

    this.formData = { ...this.formData, [field]: value };

    // Clear the specify field if user picks a non-Other founder type
    if (field === 'founderType' && value !== 'Other') {
        this.formData = { ...this.formData, otherFounderType: '' };
    }
}

    handleMultiSelect(event) {
        const field = event.target.dataset.field;
        this.formData[field] = event.detail.value;
    }

    handleFundChange(event) {
        const index = event.target.dataset.index;
        const field = event.target.dataset.field;
        this.activeFunds[index][field] = event.detail?.value || event.target.value;
    }

    handleFundSelect(event) {
        const index = event.target.dataset.index;
        const field = event.target.dataset.field;
        this.activeFunds[index][field] = event.detail.value;
    }

    handleFundFile(event) {
        const file = event.target.files;
        const reader = new FileReader();
        reader.onload = (e) => {
            const base64file = reader.result.split(',')[1];
            const fileName = file.fileName;
            const fileType = file.fileType;

            this.activeFunds.requirements = { base64file, fileName, fileType };

        }
    }

    handleFundMultiSelect(event) {
        const index = event.target.dataset.index;
        const field = event.target.dataset.field;
        this.activeFunds[index][field] = event.detail.value;
    }

    handleBack() {
        this.dispatchEvent(new CustomEvent('back'))
    }

    handleAddFund() {
        this.activeFunds = [...this.activeFunds, this.createEmptyFund()];
        this.activeFundCount += 1;
    }
@api handleThesis() {
    const { investmentThesis, lifecycle, domains, inSyndicate, founderType, otherFounderType } = this.formData;

    if (!investmentThesis.length || !lifecycle.length || !domains.length || !inSyndicate.length) {
        showToast(this, { title: 'Error', message: 'Please fill all the required details', variant: 'error' });
        return false;
    }

    // If "Other" is selected, the specify field is also required
    if (founderType === 'Other' && !otherFounderType?.trim().length) {
        showToast(this, { title: 'Error', message: 'Please specify the other founder type', variant: 'error' });
        return false;
    }

    const activeFundsRequired = this.activeFunds.every(fund =>
        fund.description?.length &&
        fund.lifecycle?.length &&
        fund.countries?.length &&
        fund.applyLink?.length &&
        fund.dealSize?.length &&
        fund.domains?.length &&
        fund.requirements?.base64file?.length
    );

    if (!activeFundsRequired) {
        showToast(this, { title: 'Error', message: 'Please fill all the required details', variant: 'error' });
    }

    return activeFundsRequired;
}

    handleContinue() {
        const payload = {
            ...this.formData,
            activeFunds: this.activeFunds
        };
        this.dispatchEvent(new CustomEvent('continue', { detail: { stepData: payload } }));
    }
}