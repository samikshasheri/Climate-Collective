import { LightningElement, wire, api, track } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import IS_GUEST from '@salesforce/user/isGuest';

import getProjects from '@salesforce/apex/ServiceProviderProjectController.getProjects';
import getServiceProviderId from '@salesforce/apex/ServiceProviderProjectController.getServiceProviderId';
import getReviewsForProject from '@salesforce/apex/ServiceProviderProjectController.getReviewsForProject';

import { showToast, getRecordId, getCache, setCache, invalidateCache } from 'c/utility';

export default class ProjectsTab extends LightningElement {

    @track projects = [];
    @track isProjectModalOpen = false;
    @track isReviewModalOpen = false;

    userId = '';
    serviceProviderId = null;
    selectedProject = null;
    selectedReview = null;
    editingProject = null;
    projectDisplayLimits = {};
    isLoading = false;
    isGuestUser = IS_GUEST;

    limitSize = 4;
    offsetSize = 0;
    hasMore = false;
    totalServerCount = 0;
    localAddedCount = 0;
    buffer = [];

    _isSelf = false;

    /* -------------------------------------------------- */
    /* GETTERS                                             */
    /* -------------------------------------------------- */

    get pageSize() {
        return this.limitSize - 1;
    }

    get cacheKey() {
        return `projects:${this.userId}`;
    }

    @api
    set isSelf(value) {
        this._isSelf = value === true || value === 'true';
    }
    get isSelf() {
        return this._isSelf;
    }

    get isLoggedIn() {
        return !this.isGuestUser && !this.isSelf;
    }

    get hasProjects() {
        return this.projects.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.hasProjects;
    }
    @wire(CurrentPageReference)
    pageReference(currentPageReference) {
        if (currentPageReference) {
            this.userId = getRecordId(currentPageReference);
            if (this.userId && this.userId.length > 0) {
                this._fetchServiceProvider();
            }
        }
    }

    /* -------------------------------------------------- */
    /* DATA FETCHING                                       */
    /* -------------------------------------------------- */

    async _fetchServiceProvider() {
        this.isLoading = true;
        try {
            //this.serviceProviderId = await getServiceProviderId({ userId: this.userId });
            const res = await getServiceProviderId({ userId: this.userId });
            if (res.success) {
                this.serviceProviderId = res.data;
            } else {
                showToast(this, {
                    title: 'Error',
                    message: res.message,
                    variant: 'error'
                });
                return;
            }
            await this._fetchProjects();
        } catch (error) {
            showToast(this, {
                title: 'Error',
                message: error?.body?.message || 'Error loading service provider',
                variant: 'error'
            });
        } finally {
            this.isLoading = false;
        }
    }

    async _fetchProjects() {
        if (!this.serviceProviderId) return;
        const cached = getCache(this.cacheKey);
        if (cached) {
            this.projects = cached.projects;
            this.projectDisplayLimits = cached.projectDisplayLimits;
            this.totalServerCount = cached.pagination.totalServerCount;
            this.localAddedCount = cached.pagination.localAddedCount;
            this.hasMore = cached.pagination.hasMore;
            this.offsetSize = cached.pagination.offsetSize;
            return;
        }

        this.projects = [];
        this.offsetSize = 0;
        this.localAddedCount = 0;
        this.buffer = [];
        this.hasMore = false;
        this.totalServerCount = 0;
        this.projectDisplayLimits = {};
        await this._fetchPage();
    }

    async _fetchPage() {
        this.isLoading = true;
        try {
            // const data = await getProjects({
            //     serviceProviderId: this.serviceProviderId,
            //     limitSize: this.limitSize,
            //     offsetSize: this.offsetSize
            // });
            // this._handleProjectData(data, null);
            const res = await getProjects({
                serviceProviderId: this.serviceProviderId,
                limitSize: this.limitSize,
                offsetSize: this.offsetSize
            });

            if (res.success) {
                this._handleProjectData(res.data, null);
            } else {
                this._handleProjectData(null, { message: res.message });
            }
        } catch (error) {
            this._handleProjectData(null, error);
        } finally {
            this.isLoading = false;
        }
    }

    _handleProjectData(data, error) {
        if (data != null) {
            const batch = data.map(project => this._enrichProject(project));
            const serverHasMore = batch.length === this.limitSize;
            const toShow = serverHasMore ? batch.slice(0, this.pageSize) : batch;

            if (serverHasMore) {
                this.buffer = batch.slice(this.pageSize);
            }

            this.projects = [...this.projects, ...toShow];
            this.totalServerCount = (this.projects.length - this.localAddedCount) + (serverHasMore ? 1 : 0);
            this.hasMore = this._computeHasMore();
            this._updateCache();
        } else if (error != null) {
            showToast(this, {
                title: 'Error',
                message: error?.body?.message || error?.message || 'Server error',
                variant: 'error'
            });
        }
    }

    _computeHasMore() {
        const serverFetchedCount = this.projects.length - this.localAddedCount;
        const serverStillHasMore = this.totalServerCount > serverFetchedCount;
        const bufferHasRecords = this.buffer.length > 0;
        return serverStillHasMore || bufferHasRecords;
    }

    _updateCache() {
        setCache(this.cacheKey, {
            projects: this.projects,
            projectDisplayLimits: this.projectDisplayLimits,
            pagination: {
                totalServerCount: this.totalServerCount,
                localAddedCount: this.localAddedCount,
                hasMore: this.hasMore,
                offsetSize: this.offsetSize
            }
        });
    }

    /* -------------------------------------------------- */
    /* PAGINATION                                          */
    /* -------------------------------------------------- */

    async loadMore() {
        if (this.buffer.length > 0) {
            const next = this.buffer.splice(0, this.pageSize);
            this.projects = [...this.projects, ...next];
            this.hasMore = this._computeHasMore();
            this._updateCache();
        } else {
            this.offsetSize = this.projects.length - this.localAddedCount;
            await this._fetchPage();
        }
    }

    /* -------------------------------------------------- */
    /* PROJECT ENRICHMENT                                  */
    /* -------------------------------------------------- */

    _enrichProject(project) {
        const reviews = project.reviews || [];
        return {
            ...project,
            reviews,
            displayedReviews: this._getDisplayedReviews({ ...project, reviews }),
            hasMoreReviews: reviews.length > 3,
            hasReviews: reviews.length > 0,
            expandText: this._getExpandText({ ...project, reviews })
        };
    }

    /* -------------------------------------------------- */
    /* REVIEWS                                             */
    /* -------------------------------------------------- */

    async _refreshProjectReviews(projectId) {
        try {
            //const reviews = await getReviewsForProject({ projectId });
            const res = await getReviewsForProject({ projectId });
            if (!res.success) {
                showToast(this, {
                    title: 'Error',
                    message: res.message,
                    variant: 'error'
                });
                return;
            }
            const reviews = res.data;
            this.projects = this.projects.map(p => {
                if (p.id !== projectId) return p;
                return {
                    ...p,
                    reviews,
                    displayedReviews: this._getDisplayedReviews({ ...p, reviews }),
                    hasMoreReviews: reviews.length > 3,
                    hasReviews: reviews.length > 0,
                    expandText: this._getExpandText({ ...p, reviews })
                };
            });
            invalidateCache(`project-${projectId}`);
            this._updateCache();
        } catch (error) {
            showToast(this, {
                title: 'Error',
                message: error?.body?.message || 'Error refreshing reviews',
                variant: 'error'
            });
        }
    }

    _getDisplayedReviews(project) {
        if (!project.reviews || project.reviews.length === 0) return [];
        const limit = this.projectDisplayLimits[project.id] || 3;
        return project.reviews.slice(0, limit);
    }

    _getExpandText(project) {
        if (!project.reviews || project.reviews.length <= 3) return '';
        const limit = this.projectDisplayLimits[project.id] || 3;
        return limit >= project.reviews.length ? 'Show Less' : 'View More';
    }

    toggleExpand(event) {
        const projectId = event.currentTarget.dataset.id;
        const project = this.projects.find(p => p.id === projectId);
        const currentLimit = this.projectDisplayLimits[projectId] || 3;
        const totalReviews = project.reviews.length;
        const newLimit = currentLimit >= totalReviews ? 3 : currentLimit + 3;

        this.projectDisplayLimits = { ...this.projectDisplayLimits, [projectId]: newLimit };

        this.projects = this.projects.map(p => {
            if (p.id !== projectId) return p;
            return {
                ...p,
                displayedReviews: this._getDisplayedReviews(p),
                hasMoreReviews: newLimit < p.reviews.length,
                expandText: this._getExpandText(p)
            };
        });

        this._updateCache();
    }

    /* -------------------------------------------------- */
    /* MODAL — PROJECT                                     */
    /* -------------------------------------------------- */

    openCreateModal() {
        if (!this.serviceProviderId) return;
        this.editingProject = null;
        this.isProjectModalOpen = true;
    }

    handleEdit(event) {
        const projectId = event.currentTarget.dataset.id;
        const found = this.projects.find(p => p.id === projectId);
        if (!found) return;
        this.editingProject = {
            id: found.id,
            title: found.title,
            description: found.description,
            caseStudies: found.caseStudies || '',
            caseStudiesFileName: found.caseStudiesFileName || '',
            references: found.references || '',
            projectCompleted: found.projectCompleted
        };
        this.isProjectModalOpen = true;
    }

    handleSave(event) {
        const savedProject = event.detail;

        if (this.editingProject) {
            // Edit — patch in place, invalidate single-project cache
            invalidateCache(`project-${savedProject.id}`);
            this.projects = this.projects.map(p => {
                if (p.id !== savedProject.id) return p;
                return {
                    ...p,
                    ...savedProject,
                    reviews: p.reviews,
                    displayedReviews: this._getDisplayedReviews({ ...p, ...savedProject }),
                    hasMoreReviews: p.reviews.length > 3,
                    hasReviews: p.reviews.length > 0,
                    expandText: this._getExpandText({ ...p, ...savedProject })
                };
            });
        } else {
            // Create — prepend to list, bump local count
            const newProject = this._enrichProject({ ...savedProject, reviews: [] });
            this.localAddedCount += 1;
            this.projects = [newProject, ...this.projects];
        }

        this._updateCache();
        this.handleCloseModal();
    }

    handleCloseModal() {
        this.isProjectModalOpen = false;
        this.editingProject = null;
    }

    /* -------------------------------------------------- */
    /* MODAL — REVIEW                                      */
    /* -------------------------------------------------- */

    openReviewModal(event) {
        const projectId = event.currentTarget.dataset.id;
        this.selectedProject = this.projects.find(p => p.id === projectId);
        this.selectedReview = null;
        this.isReviewModalOpen = true;
    }

    handleEditReview(event) {
        const projectId = event.currentTarget.dataset.projectId;
        const reviewId = event.currentTarget.dataset.reviewId;
        this.selectedProject = this.projects.find(p => p.id === projectId);
        this.selectedReview = this.selectedProject?.reviews.find(r => r.id === reviewId) || null;
        this.isReviewModalOpen = true;
    }

    async handleSaveReview() {
        await this._refreshProjectReviews(this.selectedProject.id);
        this.handleCloseReviewModal();
    }

    handleCloseReviewModal() {
        this.isReviewModalOpen = false;
        this.selectedProject = null;
        this.selectedReview = null;
    }
}