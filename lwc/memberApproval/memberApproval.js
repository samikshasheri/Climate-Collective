import { LightningElement, track, api } from 'lwc';
import fetchOrganizationRequests from '@salesforce/apex/LinkOrganizationController.fetchOrganizationRequest';
import statusUpdate from '@salesforce/apex/LinkOrganizationController.statusUpdate';

export default class MemberApproval extends LightningElement {

    // ─── State ──────────────────────────────────────────────────────────────
    @track isModalOpen       = false;
    @track isLoading         = false;
    @track hasError          = false;
    @track errorMessage      = '';
    @track approvalRequests  = [];
    @track showToast         = false;
    @track toastMessage      = '';
    @track toastType         = 'success';

    communityBaseUrl = '';
    comments = {};
    _toastTimer;

    // ─── Computed ────────────────────────────────────────────────────────────
    get isEmpty()    { return !this.isLoading && !this.hasError && this.approvalRequests.length === 0; }
    get hasRequests(){ return !this.isLoading && !this.hasError && this.approvalRequests.length > 0; }
    get toastClass() { return `toast-notification toast-${this.toastType}`; }
    get isSuccess()  { return this.toastType === 'success'; }

    // ─── Lifecycle ───────────────────────────────────────────────────────────
    connectedCallback() {
        this.communityBaseUrl = window.location.origin;
    }

    // ─── Public API — called by parent (organizationPage) ───────────────────
    @api
    openModal() {
        this.isModalOpen = true;
        this.loadApprovals();
    }

    // ─── Modal Controls ──────────────────────────────────────────────────────
    closeModal() {
        this.isModalOpen = false;
    }

    handleOverlayClick(event) {
        if (event.target === event.currentTarget) {
            this.closeModal();
        }
    }

    // ─── Data Loading ────────────────────────────────────────────────────────
    async loadApprovals() {
        this.isLoading    = true;
        this.hasError     = false;
        this.errorMessage = '';

        try {
            const raw = await fetchOrganizationRequests();
            if(!raw.success) {
                return showToast(this, {title: 'Error', message: raw.message, variant: 'error'});
                return;
            }
            this.approvalRequests = this._enrichRequests(raw.data);
        } catch (error) {
            this.hasError     = true;
            this.errorMessage = error?.body?.message || 'Failed to load approval requests.';
        } finally {
            this.isLoading = false;
        }
    }

    _enrichRequests(raw = []) {
            return raw.map(req => {
                const enriched = {
                    approvalId:     req.Id,
                    requesterName:  req.UserName__c || req.Name,
                    requesterEmail: req.Email__c    || '',
                    requesterTitle: req.memberType__c || '',
                    requesterDept:  '',
                    imageUrl:       req.User__r?.SmallPhotoUrl || null,
                    profileUrl:     req.Mosambi_Profile__c || `${this.communityBaseUrl}/s/profile/${req.User__c}`,
                    emailHref:      `mailto:${req.Email__c || ''}`,
                    submittedDate:  req.Approval_Requested_Date__c,
                    initials:       this._getInitials(req.UserName__c || req.Name),
                    formattedDate:  this._formatDate(req.Approval_Requested_Date__c),
                    isProcessing:       false,
                    isApprovingRecord:  false,  // ← NEW
                    isRejectingRecord:  false   // ← NEW
                };
                return enriched;
            });
        }

    _getInitials(name = '') {
        return name.split(' ')
                   .map(n => n[0])
                   .slice(0, 2)
                   .join('')
                   .toUpperCase();
    }

    _formatDate(dateStr) {
        if (!dateStr) return '';
        // Salesforce Date fields return "YYYY-MM-DD"
        // Appending T00:00:00 forces LOCAL time parsing instead of UTC
        const d = new Date(dateStr + 'T00:00:00');
        if (isNaN(d.getTime())) {
            return dateStr; // fallback: show raw value if parsing fails
        }
        return d.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
    }

    // ─── Comment Handling ────────────────────────────────────────────────────
    handleCommentChange(event) {
        const approvalId = event.target.dataset.id;
        this.comments[approvalId] = event.target.value;
    }

    // ─── Approve / Reject ────────────────────────────────────────────────────
    handleApprove(event) {
        const approvalId = event.currentTarget.dataset.id;
        this._submitDecision(approvalId, 'Approve');
    }

    handleReject(event) {
        const approvalId = event.currentTarget.dataset.id;
        this._submitDecision(approvalId, 'Reject');
    }

    async _submitDecision(approvalId, action) {
        this._setProcessing(approvalId,action, true);
 
        try {
            const newStatus = action === 'Approve' ? 'Accepted' : 'Rejected';
            const comment   = this.comments[approvalId] || '';
 
            const result = await statusUpdate({
                memberId  : approvalId,
                newStatus : newStatus,
                comments  : comment
            });
 
            const verb = action === 'Approve' ? 'approved' : 'rejected';
            const toastType = action === 'Approve' ? 'success' : 'error';
            this._showToast(`Request successfully ${verb}.`, toastType);
 
            this.approvalRequests = this.approvalRequests.filter(r => r.approvalId !== approvalId);
 
            this._notifyParent(this.approvalRequests.length);
 
            if (this.approvalRequests.length === 0) {
                setTimeout(() => this.closeModal(), 1200);
            }
 
        } catch (error) { 
            this._setProcessing(approvalId,action, false);
            this._showToast(error?.body?.message || 'An error occurred. Please try again.', 'error');
        }
    }

    // ─── Notify parent of count change ──────────────────────────────────────
    _notifyParent(count) {
        this.dispatchEvent(new CustomEvent('requestsupdate', {
            detail: { count },
            bubbles: false
        }));
    }

    _setProcessing(approvalId, action, state) {
        this.approvalRequests = this.approvalRequests.map(r => {
            if (r.approvalId !== approvalId) return { ...r };
            return {
                ...r,
                isProcessing:      state,
                isApprovingRecord: action === 'Approve' && state,
                isRejectingRecord: action === 'Reject'  && state
            };
        });
    }

    // ─── Toast ───────────────────────────────────────────────────────────────
    _showToast(message, type = 'success') {
        clearTimeout(this._toastTimer);
        this.toastMessage = message;
        this.toastType    = type;
        this.showToast    = true;
        this._toastTimer  = setTimeout(() => { this.showToast = false; }, 4000);
    }
}