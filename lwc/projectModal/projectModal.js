import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createProject from '@salesforce/apex/ServiceProviderProjectController.createProject';
import updateProject from '@salesforce/apex/ServiceProviderProjectController.updateProject';

import { validateForm } from 'c/utility';

export default class ProjectModal extends LightningElement {
    @api isOpen;
    @api serviceProviderId;

    _editingProject;
    @track formData = {
        id: null,
        title: '',
        description: '',
        caseStudies: null,
        references: null,
        projectCompleted: false
    };

    @track isSaving = false;
    isLoading = false;

    // Use @api setter to detect changes from parent
    @api
    get editingProject() {
        return this._editingProject;
    }
    set editingProject(value) {

        this._editingProject = value;

        // Populate form when editing project is set
        if (value && value.id) {
            this.populateForm(value);
        } else if (!value) {
            // Reset form when editing project is cleared
            this.resetForm();
        }
    }

    populateForm(project) {

        console.log('Setting checkbox to:', project.projectCompleted);

        // Create new form data object
        this.formData = {
            id: project.id,
            title: project.title || '',
            description: project.description || '',
            caseStudies: null,
            references: project.references || '',
            projectCompleted: Boolean(project.projectCompleted)
        };
    }

    handleInputChange(event) {
        const { field, value, checked } = event.detail;
        const finalValue =
            typeof checked === 'boolean' ? checked : value;
        this.formData = {
            ...this.formData,
            [field]: finalValue
        };
    }

    handleFile(event) {
        const file = event.detail.value;
        const elementName = event.detail.field;
        const fileName = file.name;
        const contentVersionId = file.contentVersionId;
        this.formData = { ...this.formData, [elementName]: { fileName: fileName, contentVersionId: contentVersionId } };
    }

    removeCaseStudy(event) {
        const index = Number(event.target.dataset.index);
        this.formData = {
            ...this.formData,
            caseStudies: this.formData.caseStudies.filter((_, i) => i !== index)
        };
    }

    addReference() {
        this.formData = {
            ...this.formData,
            references: [...this.formData.references, '']
        };
    }

    removeReference(event) {
        const index = Number(event.target.dataset.index);
        this.formData = {
            ...this.formData,
            references: this.formData.references.filter((_, i) => i !== index)
        };
    }

    prepareFileWrapper(fileData) {
        // If it's already a FileWrapper object, keep it
        if (fileData && fileData.contentVersionId) return fileData;

        // If it's a URL string from existing record, return null (no upload)
        if (typeof fileData === 'string' && fileData.startsWith('http')) return null;

        return null;
    }

    async handleSave() {
        try {
            this.isSaving = true;

            // Validate Service Provider ID for new projects
            if (!this.isEditMode && !this.serviceProviderId) {
                throw new Error('Service Provider ID is missing. Please refresh the page.');
            }
            console.log('formData ', JSON.stringify(this.formData));

            const validation = validateForm(
                this.formData,
                {
                    required: ['title', 'description'],
                    fieldValidators: {
                        title: { type: 'TEXT' },
                        description: { type: 'LONG_TEXT' },
                        references: { type: 'TEXT' }
                    },
                    fileValidators: [{ field: 'caseStudies', allowedExtensions: ['pdf', 'docx', 'xlsx', 'xls', 'ppt', 'pptx']  }]
                },
                this.template,
            );

            console.log('validation ', JSON.stringify(validation));
            if (!validation.isValid) return;

            let result;
            console.log('isEdit', this.isEditMode)
            this.isLoading = true

            // if (this.isEditMode == true) {
            //     console.log('entered edit mode')
            //     const updateInput = {
            //         id: this.formData.id,
            //         title: this.formData.title,
            //         description: this.formData.description,
            //         caseStudies: this.prepareFileWrapper(this.formData.caseStudies),
            //         references: this.formData.references,
            //         projectCompleted: !!this.formData.projectCompleted
            //     };

            //     result = await updateProject({ input: updateInput });
            //     this.showToast('Success', 'Project has been updated successfully', 'success');
            // } else {
            //     // Create new project
            //     const createInput = {
            //         title: this.formData.title.trim(),
            //         description: this.formData.description.trim(),
            //         caseStudies: this.prepareFileWrapper(this.formData.caseStudies),
            //         references: this.formData.references,
            //         projectCompleted: !!this.formData.projectCompleted
            //     };

            //     result = await createProject({
            //         serviceProviderId: this.serviceProviderId,
            //         input: createInput
            //     });
            //     this.showToast('Success', 'Project has been created successfully', 'success');
            // }
            if (this.isEditMode == true) {
                const updateInput = {
                    id: this.formData.id,
                    title: this.formData.title,
                    description: this.formData.description,
                    caseStudies: this.prepareFileWrapper(this.formData.caseStudies),
                    references: this.formData.references,
                    projectCompleted: !!this.formData.projectCompleted
                };

                result = await updateProject({ input: updateInput });

                if (result.success) {
                    this.showToast('Success', 'Project has been updated successfully', 'success');
                } else {
                    this.showToast('Error', result.message, 'error');
                    return;
                }

            } else {
                const createInput = {
                    title: this.formData.title.trim(),
                    description: this.formData.description.trim(),
                    caseStudies: this.prepareFileWrapper(this.formData.caseStudies),
                    references: this.formData.references,
                    projectCompleted: !!this.formData.projectCompleted
                };

                result = await createProject({
                    serviceProviderId: this.serviceProviderId,
                    input: createInput
                });

                if (result.success) {
                    this.showToast('Success', 'Project has been created successfully', 'success');
                } else {
                    this.showToast('Error', result.message, 'error');
                    return;
                }
            }

            this.closeDialog();

            // Dispatch save event with the result
            this.dispatchEvent(new CustomEvent('save', {
                detail: result.data,
                bubbles: true,
                composed: true
            }));

            this.resetForm();

        } catch (error) {
            let errorMessage = 'An unexpected error occurred';
            if (error.body.message) {
                errorMessage = error.body.message;
            } else if (error.message) {
                errorMessage = error.message;
            }
            console.error('Error saving project:', error);
            this.showToast('Error', errorMessage, 'error');
        } finally {
            this.isSaving = false;
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }

    handleClose() {
        this.resetForm();
        this.dispatchEvent(new CustomEvent('close', {
            bubbles: true,
            composed: true
        }));
    }

    closeDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) {
            dialog.close();
        }
    }

    resetForm() {
        console.log('Resetting form');
        this.formData = {
            id: null,
            title: '',
            description: '',
            caseStudies: null,
            references: '',
            projectCompleted: false
        };
        this.isSaving = false;
    }

    get isEditMode() {
        const editMode = this.formData.id != null && this.formData.id !== '';
        console.log('isEditMode:', editMode, 'formData.id:', this.formData.id);
        return editMode;
    }

    get canRemoveCaseStudy() {
        return this.formData.caseStudies.length > 1;
    }

    get canRemoveReference() {
        return this.formData.references.length > 1;
    }

    get modalTitle() {
        if (this.isSaving) {
            return this.isEditMode ? 'Updating...' : 'Creating...';
        }
        return this.isEditMode ? 'Update Project' : 'Create Project';
    }
}