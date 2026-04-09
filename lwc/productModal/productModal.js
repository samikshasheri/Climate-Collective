import { LightningElement, api, track, wire } from 'lwc';
import getBusinessModel from '@salesforce/apex/ProductController.getBusinessModel';
import saveProduct from '@salesforce/apex/ProductController.saveProduct';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import { showToast, createOptions, validateForm, validateInput } from 'c/utility';

export default class ProductModal extends LightningElement {
    @api isOpen = false;
    isEdit = false;
    @api recordId = '';
    isLoading = false;
    _pendingFiles = {};

    @track formData = {
        id: null,
        name: '',
        businessModel: '',
        productOnMarket: false,
        periodOfLaunch: '',
        keyFeatures: '',
        useCases: '',
        introductoryOfProduct: '',
        caseStudies: '',
        customerTestimonials: '',
        description: '',
        competitors: ''
    };

    businessModelOptions = [];

    /* ---------------- PICKLIST ---------------- */
    @wire(getBusinessModel)
    wiredBusinessModels({ data, error }) {
        if (data) {
            if (data.success) {
                const models = data.getBusinessModel || [];
                this.businessModelOptions = createOptions(models);
            } else {
                showToast(this, { title: 'Error', message: data.message, variant: 'error' });
            }
        } else if (error) {
            showToast(this, { title: 'Error', message: error?.body?.message || 'Server error', variant: 'error' });
        }
    }

    @api
    set initialProduct(value) {
        if (value) {
            this.formData = {
                ...this.getEmptyForm(),
                ...value,
                productOnMarket: value.isLive
            };
          
            this._pendingFiles = {};
            this.isEdit = true;
        } else {
            this.formData = this.getEmptyForm();
            this._pendingFiles = {};
            this.isEdit = false;
        }
    }

    get initialProduct() {
        return null;
    }

    getEmptyForm() {
        return {
            id: null,
            name: '',
            businessModel: '',
            productOnMarket: false,
            periodOfLaunch: '',
            keyFeatures: '',
            useCases: '',
            introductoryOfProduct: '',
            caseStudies: '',
            customerTestimonials: '',
            description: '',
            competitors: ''
        };
    }

    get modalTitle() {
        return this.formData.id ? 'Edit Product' : 'Add Product';
    }

    /* ---------------- INPUT HANDLERS ---------------- */
    handleChange(event) {
        const field = event.detail.field;
        const value = event.detail.value;

        this.formData = { ...this.formData, [field]: value };

        if (field === 'productOnMarket' && value === false) {
            this.formData = { ...this.formData, periodOfLaunch: '' };
        }

        const validationResult = validateInput(field, value);
        if (!validationResult.isValid) {
            this.setError(validationResult.errorMessage);
        } else {
            this.clearError();
        }
    }

    get isLaunchDateDisabled() {
        return !this.formData.productOnMarket;
    }

    handleSelect(event) {
        const { field, value } = event.detail;
        this.formData = { ...this.formData, [field]: value };
    }

    handleFileChange(event) {
        const file = event.detail.value;
        const elementName = event.detail.field;
        const fileEntry = { fileName: file.name, contentVersionId: file.contentVersionId };

        // Persist in cache so file survives any re-renders.
        this._pendingFiles = { ...this._pendingFiles, [elementName]: fileEntry };
        this.formData = { ...this.formData, [elementName]: fileEntry };
    }

    prepareFileWrapper(fileData) {
        if (fileData && fileData.contentVersionId) return fileData;
        if (typeof fileData === 'string' && fileData.startsWith('http')) return null;
        return null;
    }

    async handleSubmit(event) {
        event.preventDefault();

        const validation = validateForm(
            this.formData,
            {
                required: ['name', 'keyFeatures', 'description'],
                conditionalRequired: [
                    {
                        field: 'introductoryOfProduct',
                        type: 'file',
                        when: (data) => data.id === null || data.id === undefined,
                        message: 'Introductory Product file is required'
                    },
                    {
                        field: 'caseStudies',
                        type: 'file',
                        when: (data) => data.id === null || data.id === undefined,
                        message: 'Case Studies file is required'
                    }
                ],
                fieldValidators: {
                    name: { type: 'TEXT' },
                    businessModel: { type: 'TEXT' },
                    periodOfLaunch: { type: 'DATE' },
                    keyFeatures: { type: 'LONG_TEXT' },
                    useCases: { type: 'LONG_TEXT' },
                    customerTestimonials: { type: 'LONG_TEXT' },
                    description: { type: 'LONG_TEXT' },
                    competitors: { type: 'LONG_TEXT' },
                },
                startDateValidation: [{
                    field: 'periodOfLaunch',
                    message: 'Launch date cannot be in the future'
                }],
                fileValidators: [
                    { introductoryOfProduct: ['jpg', 'png', 'mp4'] },
                    { caseStudies: ['pdf', 'doc', 'docx'] }
                ]
            },
            this.template,
        );

        if (!validation.isValid) return;

        const missing = [];
        if (!this.formData.name) missing.push('Product Name');
        if (!this.formData.keyFeatures) missing.push('Key Features');
        if (!this.formData.description) missing.push('Description');

        if (missing.length) {
            showToast(this, { title: 'Error', message: `Missing fields: ${missing.join(', ')}`, variant: 'error' });
            return;
        }

        const wrapper = {
            id: this.formData.id,
            name: this.formData.name,
            businessModels: this.formData.businessModel,
            productOnMarket: this.formData.productOnMarket,
            periodOfLaunch: this.formData.periodOfLaunch ? new Date(this.formData.periodOfLaunch) : null,
            keyFeatures: this.formData.keyFeatures,
            useCases: this.formData.useCases,
            introductoryOfProduct: this.prepareFileWrapper(this.formData.introductoryOfProduct),
            caseStudies: this.prepareFileWrapper(this.formData.caseStudies),
            customerTestimonials: this.formData.customerTestimonials,
            description: this.formData.description,
            competitors: this.formData.competitors,
            userId: this.recordId
        };

        this.isLoading = true;

        try {
            const response = await saveProduct({ wrapper: wrapper });

            if (response && response.success) {
                this._pendingFiles = {};
                showToast(this, { title: 'Success', message: 'Product saved successfully', variant: 'success' });
                this.dispatchEvent(new CustomEvent('save', { detail: response }));
                this.closeDialog();
                this.formData = this.getEmptyForm();
            } else {
                showToast(this, {
                    title: 'Error',
                    message: response?.message || 'An error occurred',
                    variant: 'error'
                });
            }
        } catch (e) {
            showToast(this, { title: 'Error', message: e.body?.message || e.message, variant: 'error' });
        } finally {
            this.isLoading = false;
        }
    }

    closeDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) dialog.close();
    }

    handleCancel() {
        this.resetForm();
        this.isOpen = false;
        this.isEdit = false;
        this._pendingFiles = {};
        this.dispatchEvent(new CustomEvent('close'));
    }

    resetForm() {
        this.formData = this.getEmptyForm();
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}