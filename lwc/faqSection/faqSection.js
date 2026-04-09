import { LightningElement, track, wire } from 'lwc';
import faqImage from '@salesforce/resourceUrl/faqsection';

export default class FAQ_section extends LightningElement {

    imageUrl = faqImage;

    // ===== FAQ DATA =====
    @track faqList = [
        {
            id: 1,
            question: "How to Sign Up for the Climate Collective Portal?",
            answer:
                "The Climate Collective Portal provides a unified space for startups, investors, corporates, NGOs, researchers, and students to collaborate and access climate-focused programs, marketplace listings, community groups, and support services.",
            open: false
        },
        {
            id: 2,
            question: "What Information AgentForce Can Access?",
            answer:
                "AgentForce provides Climate Collective support agents with a unified, role-aware workspace that displays only the information required to assist users efficiently and securely.",
            open: false
        },
        {
            id: 3,
            question: "How to Search for Climate Schemes or Policies?",
            answer:
                "The Climate Collective Portal provides a centralized Discover page where users can easily search and explore climate-related schemes, policies, and government programs.",
            open: false
        },
        {
            id: 4,
            question: "How to Submit a Support Request?",
            answer:
                "This article explains how to raise a support case when you need help.",
            open: false
        }
    ];

    // ===== TOGGLE FAQ =====
    toggleFAQ(event) {
        const id = Number(event.currentTarget.dataset.id);

        this.faqList = this.faqList.map(faq => ({
            ...faq,
            open: faq.id === id ? !faq.open : false
        }));
    }

    // ===== COMPUTED CLASSES =====
    get faqListProcessed() {
        return this.faqList.map(faq => ({
            ...faq,
            cardClass: faq.open ? 'faq-card active' : 'faq-card',
            chevronClass: faq.open ? 'chevron rotate' : 'chevron'
        }));
    }
}