import { LightningElement, api, track } from 'lwc';

import createPartner from '@salesforce/apex/ActivePartnersController.createPartner';
import updatePartner from '@salesforce/apex/ActivePartnersController.updatePartner';

import { showToast, validateForm } from 'c/utility';

export default class ActivePartnersModal extends LightningElement {

    @api isOpen = false;
    isLoading = false;

    @track formData = {
        id: null,
        name: '',
        logo: null
    };

    @api recordId = ''

    @api
    set initialPartner(value) {
        if (value) {
            this.formData = {
                ...this.getEmptyForm(),
                ...value
            };
        } else {
            this.formData = this.getEmptyForm();
        }
    }

    get initialPartner() {
        return null;
    }

    get isEdit() {
        return !!this.initialPartner;
    }

    get modalTitle() {
        return this.formData.id ? 'Edit Active Partner' : 'Add Active Partner';
    }

    handleChange(event) {
        const { field, value } = event.detail;
        this.formData = {
            ...this.formData,
            [field]: value
        };
    }

    handleFile(event) {
        const file = event.detail.value;
        const elementName = event.detail.field;
        const fileName = file.name;
        const contentVersionId = file.contentVersionId;
        this.formData = { ...this.formData, [elementName]: { fileName: fileName, contentVersionId: contentVersionId } };
    }

    prepareFileWrapper(fileData) {
        // If it's already a FileWrapper object, keep it
        if (fileData && fileData.contentVersionId) return fileData;

        // If it's a URL string from existing record, return null (no upload)
        if (typeof fileData === 'string' && fileData.startsWith('http')) return null;

        return null;
    }

    async handleSubmit(event) {
        event.preventDefault();

        const validation = validateForm(
            this.formData,
            {
                required: [
                    'name',
                    'logo'
                ],
                fieldValidators: {
                    name: { type: 'TEXT' },
                },
                fileValidators: [{ logo: ['jpg', 'png', 'jpeg'] }]
            },
            this.template,
        );

        if (!validation.isValid) return;
        try {

            const logo = this.prepareFileWrapper(this.formData.logo);
            let response;

            this.isLoading = true;
            if (!this.formData.id) {
                response = await createPartner({ userId: this.recordId, name: this.formData.name, logo: logo })
            } else {
                response = await updatePartner({ userId: this.recordId, partnerId: this.formData.id, name: this.formData.name, logo: logo })
            }

            this.closeDialog();
            this.formData = this.getEmptyForm();

            showToast(this, { title: 'Success', message: 'Partner saved successfully', variant: 'success' })
            this.dispatchEvent(
                new CustomEvent('save', {
                    detail: response
                })
            );
        } catch (error) {
            showToast(this, { title: 'Error', message: error.body.message, variant: 'error' })
        } finally {
            this.isLoading = false;
        }
    }

    closeDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    handleCancel() {
        this.isOpen = false;
        this.formData = this.getEmptyForm();
        this.dispatchClose();
    }

    dispatchClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    getEmptyForm() {
        return {
            id: null,
            name: '',
            logo: null
        };
    }
}