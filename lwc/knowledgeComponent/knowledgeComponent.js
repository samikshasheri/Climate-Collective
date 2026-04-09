import { LightningElement, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

import getAllArticles from '@salesforce/apex/KnowledgeArticleController.getAllArticles';
import getAllTypesArticles from '@salesforce/apex/KnowledgeArticleController.getAllTypesArticles';
import getWhitepapersArticles from '@salesforce/apex/KnowledgeArticleController.getWhitepapersArticles';
import getReportsArticles from '@salesforce/apex/KnowledgeArticleController.getReportsArticles';
import getCaseStudiesArticles from '@salesforce/apex/KnowledgeArticleController.getCaseStudiesArticles';
import getGenericArticles from '@salesforce/apex/KnowledgeArticleController.getGenericArticles';
import isGuestUser from '@salesforce/user/isGuest';

export default class KnowledgeComponent extends NavigationMixin(LightningElement) {
    @track knowledgeArticles = [];
    @track pagedKnowledgeArticles = [];
    @track isLoading = false;
    @track searchKeyword = '';
    @track noResults = false;
    @track allKnowledgeArticles = [];
    // Pagination
    @track currentArticlePage = 1;
    @track totalArticlePages = 0;
    pageSize = 9;
    // Custom Dropdown
    @track selectedContentType = 'All';
    @track showTypeDropdown = false;
    @track contentTypeOptions = [
        { label: 'All Types', value: 'All' },
        { label: 'Articles', value: 'Articles' },
        { label: 'Reports', value: 'Reports' },
        { label: 'Case Studies', value: 'CaseStudies' },
        { label: 'Whitepapers', value: 'Whitepapers' },
        { label: 'Generic', value: 'Generic' }
    ];

    get isCommunityGuest() {
        return isGuestUser;
    }

    get showContentTypeFilter() {
        return !this.isCommunityGuest;
    }

    get showCategoryTag() {
        return !this.isCommunityGuest;
    }

    get selectedContentTypeLabel() {
        const opt = this.contentTypeOptions.find(o => o.value === this.selectedContentType);
        return opt ? opt.label : 'Select Type';
    }

    // NEW: Getter to check if articles exist
    get hasArticles() {
        return this.pagedKnowledgeArticles && this.pagedKnowledgeArticles.length > 0;
    }
    /*connectedCallback() {
        this.loadArticlesByType(this.selectedContentType);
    }*/

    toggleTypeDropdown(event) {
        event.stopPropagation();
        this.showTypeDropdown = !this.showTypeDropdown;
    }

    handleTypeSelect(event) {
        event.stopPropagation();
        const selected = event.currentTarget.dataset.value;
        this.selectedContentType = selected;
        this.showTypeDropdown = false;
        this.searchKeyword = '';
        this.loadArticlesByType(selected);
    }
    handleSearchChange(event) {
        const keyword = event.target.value.toLowerCase();
        this.searchKeyword = event.target.value;
        const searchValue = keyword.trim();

        if (!searchValue) {
            this.knowledgeArticles = [...this.allKnowledgeArticles];
            this.noResults = false;
        } else {
            this.knowledgeArticles = this.allKnowledgeArticles.filter(article =>
                article.title?.toLowerCase().includes(searchValue) ||
                article.summary?.toLowerCase().includes(searchValue) ||
                article.category?.toLowerCase().includes(searchValue)
            );
            this.noResults = this.knowledgeArticles.length === 0;
        }
        this.currentArticlePage = 1;
        this.totalArticlePages = Math.ceil(this.knowledgeArticles.length / this.pageSize);
        this.updatePagedArticles();
    }

    handleSearchClick() {
        const input = this.template.querySelector('.custom-search-input');
        if (input) input.focus();
    }

    loadArticlesByType(type) {
        this.isLoading = true;
        this.noResults = false;
        this.searchKeyword = '';
        let fetchPromise;
        switch (type) {
            case 'Articles':
                fetchPromise = getAllArticles();
                break;
            case 'Whitepapers':
                fetchPromise = getWhitepapersArticles();
                break;
            case 'CaseStudies':
                fetchPromise = getCaseStudiesArticles();
                break;
            case 'Reports':
                fetchPromise = getReportsArticles();
                break;
            case 'Generic':
                fetchPromise = getGenericArticles();
                break;
            default:
                fetchPromise = getAllTypesArticles({ isCommunityGuest: this.isCommunityGuest });
                break;
        }

        fetchPromise
            .then(result => {
                this.processArticleResults(result);
            })
            .catch(err => {
                this.noResults = true;
                this.allKnowledgeArticles = [];
                this.knowledgeArticles = [];
                this.pagedKnowledgeArticles = [];
                this.totalArticlePages = 0;
                this.currentArticlePage = 1;
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    processArticleResults(result) {
        // Category breakdown
        if (result && result.length > 0) {
            const categoryCount = {};
            result.forEach(a => {
                const cat = a.Category || 'Unknown';
                categoryCount[cat] = (categoryCount[cat] || 0) + 1;
            });

        }
        if (result && Array.isArray(result) && result.length > 0) {
            const mapped = result.map(a => ({
                id: a.Id,
                title: a.Title,
                summary: a.Summary,
                category: a.Category,
                urlName: a.UrlName
            }));
            this.allKnowledgeArticles = mapped;
            this.knowledgeArticles = [...mapped];
            this.noResults = false;
            this.currentArticlePage = 1;
            this.totalArticlePages = Math.ceil(mapped.length / this.pageSize);
            this.updatePagedArticles();
        } else {
            this.allKnowledgeArticles = [];
            this.knowledgeArticles = [];
            this.pagedKnowledgeArticles = [];
            this.totalArticlePages = 0;
            this.currentArticlePage = 1;
            this.noResults = true;
        }
    }

    updatePagedArticles() {
        const start = (this.currentArticlePage - 1) * this.pageSize;
        const end = start + this.pageSize;
        this.pagedKnowledgeArticles = this.knowledgeArticles.slice(start, end);

    }

    get isPrevArticleDisabled() {
        return this.currentArticlePage === 1;
    }

    get isNextArticleDisabled() {
        return this.currentArticlePage >= this.totalArticlePages;
    }

    prevArticlePage() {
        if (!this.isPrevArticleDisabled) {
            this.currentArticlePage--;
            this.updatePagedArticles();
        }
    }

    nextArticlePage() {
        if (!this.isNextArticleDisabled) {
            this.currentArticlePage++;
            this.updatePagedArticles();
        }
    }

    /*handleReadMoreClick(event) {
        event.stopPropagation();
        const id = event.currentTarget.dataset.id;
        this.navigateToArticle(id);
    }*/

    /*navigateToArticle(articleId) {
        const base = window.location.origin + window.location.pathname.split('/s')[0];
        const url = `${base}/s/article/${articleId}`;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url }
        });
    }*/

    handleReadMoreClick(event) {
    event.stopPropagation();
    const urlName = event.currentTarget.dataset.urlname;
    this.navigateToArticle(urlName);
    }

    /*navigateToArticle(urlName) {
    const base = window.location.origin + window.location.pathname.split('/s')[0];
    const url = `${base}/s/article/${urlName}`;
    this[NavigationMixin.Navigate]({
        type: 'standard__webPage',
        attributes: { url }
    });
    }*/

    navigateToArticle(urlName) {
    this[NavigationMixin.Navigate]({
        type: 'standard__knowledgeArticlePage',
        attributes: {
            urlName: urlName
        }
    });
}


    connectedCallback() {
        this.loadArticlesByType(this.selectedContentType);
        this.handleOutsideClick = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this.handleOutsideClick);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this.handleOutsideClick);
    }
    handleOutsideClick(event) {
        const clickedInsideDropdown =
            event.target.closest('.filter-block') ||
            event.target.closest('.filter-heading') ||
            event.target.closest('.dropdown-list');

        if (!clickedInsideDropdown) {
            this.showTypeDropdown = false;
        }
    }

}