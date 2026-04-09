import { LightningElement, api, track, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { NavigationMixin } from 'lightning/navigation';
import getTeam from '@salesforce/apex/TeamsController.getTeam';
import getTeamMembers from '@salesforce/apex/TeamMemberController.getTeamMembers';
import getEmployeeNumber from '@salesforce/apex/TeamsController.getEmployeeNumber';
import updateTeam from '@salesforce/apex/TeamsController.updateTeam';
import { CurrentPageReference } from 'lightning/navigation';

import { createOptions, showToast, validateForm, validateInput } from 'c/utility';


export default class TeamsTab extends NavigationMixin(LightningElement) {
    @api recordId;
    @track members = [];

    @track team = {};
    @track isModalOpen = false;
    @track editingMember = null;
    @track isEditingTeamInfo = false;
    @track teamIntro = '';
    @track employeeRanges = [];
    wiredTeamDetails;
    formData = {};
    _isSelf = false;
    isLoading = false;
    wiredTeamMembers = null;
    limitSize = 5;
    offsetSize = 0;
    hasMore = false;
    totalServerCount = 0;
    // ─── Pending requests count (updated by child modal event) ───────────
    @track pendingRequestsCount = 0;

    get pageSize() {
        return this.limitSize - 1;
    }

    @api
    set userEditAccess(value) {
        return this._userEditAccess = value === true || value === 'true';
    }
    get userEditAccess() {
        return this._userEditAccess;
    }

    //Self setter and getter membership approval
    @api
    set isSelf(value) {
        this._isSelf = value === true || value === 'true';
    }
    get isSelf() { return this._isSelf; }

    @wire(CurrentPageReference)
    getPageRef(pageRef) {
        if (pageRef && pageRef.attributes && pageRef.attributes.recordId) {
            this.recordId = pageRef.attributes.recordId;
        }
    }

    @wire(getTeam, { userId: '$recordId' })
    wiredTeam(result) {
        this.wiredTeamDetails = result;
        const { data, error } = result;
        try {
            if (data) {
                if (data.success && data.data != null) {
                    this.team = data.data;
                } else if (!data.success) {
                    showToast(this, { title: 'Error', message: data.message, variant: 'error' });
                }
            } else if (error) {
                showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
            }
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    @wire(getTeamMembers, { userId: '$recordId', limitSize: '$limitSize', offsetSize: '$offsetSize' })
    wiredMembers(result) {
        this.wiredTeamMembers = result;
        const { data, error } = result;
        if (data) {
            if (data.success && data.data != null) {
                const batch = data.data;
                this.hasMore = batch.length === this.limitSize;
                const toShow = this.hasMore ? batch.slice(0, this.pageSize) : batch;
                this.members = [...this.members, ...toShow];
                this.totalServerCount = this.members.length + (this.hasMore ? 1 : 0);
            } else if (!data.success) {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' })
            }
        } else if (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    @wire(getEmployeeNumber)
    wiredEmployees({ data, error }) {
        if (data) {
            if (data.success && data.data != null) {
                this.employeeRanges = createOptions(data.data);
            } else if (!data.success) {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } else if (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
        }
    }

    async loadMore() {
        this.offsetSize += this.pageSize;
        await refreshApex(this.wiredTeamMembers);
    }

    toggleEditTeamInfo(event) {
    event.preventDefault();
    this.isEditingTeamInfo = !this.isEditingTeamInfo;
    this.formData = { 
        introToTeam: this.team.introToTeam, 
        employeesOnTeam: this.team.employeesOnTeam 
    };
}

    handleTeamIntroChange(event) {
        const { field, value } = event.detail;
        this.formData = { ...this.formData, [field]: value };
    }

    handleEmployeeRangeChange(event) {
        this.formData = { ...this.formData, employeesOnTeam: event.detail.value };
    }

    handleCardClick(event) {
        event.preventDefault();
        const profileUrl = event.currentTarget.dataset.url;
        if (!profileUrl) return;
        window.open(profileUrl, '_blank');
    }

    cancelEditTeamInfo(event) {
    event.preventDefault();
    this.isEditingTeamInfo = false;
    this.formData = {}; 
}

    async saveTeamInfo(event) {
    event.preventDefault();
    
    const validation = validateForm(
        this.formData,
        {
            required: ['introToTeam', 'employeesOnTeam'],
            fieldValidators: {
                introToTeam: { type: 'LONG_TEXT' },
            },
        },
        this.template,
    );

    if (!validation.isValid) return;

    const payload = {
        introToTeam: this.formData.introToTeam,
        employeesOnTeam: this.formData.employeesOnTeam
    };
    const id = event.currentTarget.dataset.id;

    try {
        this.isLoading = true;
        const result = await updateTeam({ teamId: id, wrapper: payload });
        if (result && result.success) {
            this.team = { ...this.team, ...payload };
            await refreshApex(this.wiredTeamDetails);
            showToast(this, { title: 'Success', message: 'Team information saved successfully.', variant: 'success' });
            this.isEditingTeamInfo = false;
            this.formData = {};
        } else if (!result.success) {
            showToast(this, { title: 'Error', message: result.message, variant: 'error' });
        }
    } catch (error) {
        showToast(this, { title: 'Error', message: error.body.message, variant: 'error' });
    } finally {
        this.isLoading = false;
    }
}

    // ─── Open Member Approval Modal ────────────────────────────────────
    handleOpenApprovals() {
        const modal = this.template.querySelector('c-member-approval');
        if (modal) modal.openModal();
    }

    // ─── Handle count update from child modal ──────────────────────────
    handleRequestsUpdate(event) {
        this.pendingRequestsCount = event.detail.count;
    }
}