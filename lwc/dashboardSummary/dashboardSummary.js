import { LightningElement, track, wire } from 'lwc';
import getDashboardData from '@salesforce/apex/DashboardController.getDashboardData';

export default class DashboardSummary extends LightningElement {
    @track summary = {};
    @track animatedValues = {
        activeMembers: 0,
        gmv: 0,
        knowledgeItems: 0,
        upcomingEvents: 0
    };

    formattedActiveMembers = '';
    formattedGMV = '';
    formattedKnowledgeItems = '';
    formattedUpcomingEvents = '';

    @wire(getDashboardData)
    wiredSummary({ error, data }) {
        if (data) {
            this.summary = data;
            this.animateNumbers();
        } else if (error) {
           
        }
    }

    animateNumbers() {
        Object.keys(this.summary).forEach(key => {
            const targetValue = parseFloat(this.summary[key]) || 0;
            let start = 0;
            const duration = 1000;
            const steps = 60;
            const increment = targetValue / steps;
            const interval = setInterval(() => {
                start += increment;
                if (start >= targetValue) {
                    start = targetValue;
                    clearInterval(interval);
                }
                this.animatedValues = {
                    ...this.animatedValues,
                    [key]: Math.round(start * 10) / 10
                };
                this.updateFormattedValues();
            }, duration / steps);
        });
    }

    updateFormattedValues() {
        this.formattedActiveMembers = this.formatNumber(this.animatedValues.activeMembers, 'K');
        this.formattedGMV = this.formatNumber(this.animatedValues.gmv, 'M');
        this.formattedKnowledgeItems = this.formatNumber(this.animatedValues.knowledgeItems, 'K');
        this.formattedUpcomingEvents = this.formatNumber(this.animatedValues.upcomingEvents);
    }

    formatNumber(value, type) {
        if (type === 'K' && value >= 1000) return (value / 1000).toFixed(1) + 'K';
        if (type === 'M') return  value.toFixed(1) + 'M';
        return Math.round(value);
    }
}