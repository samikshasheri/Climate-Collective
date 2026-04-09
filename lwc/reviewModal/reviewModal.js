import { LightningElement, api, track } from 'lwc';
import createReview from '@salesforce/apex/ServiceProviderProjectController.createReview';
import updateReview from '@salesforce/apex/ServiceProviderProjectController.updateReview';
import { showToast, validateForm } from 'c/utility';

export default class ReviewModal extends LightningElement {
    @api isOpen;
    @api projectId;
    @api projectTitle = '';
    @api editingReview = null;
    @api userId = null;

    @track formData = {
        authorName: '',
        rating: null,
        reviewText: ''
    };
    isLoading = false;

    @track isSaving = false;
    hasInitialized = false;
    stars = [1, 2, 3, 4, 5];

    get headerTitle() {
        return this.editingReview ? 'Edit Review' : 'Add Review';
    }

    get isSaveDisabled() {
        return !this.formData.reviewText.trim() ||
            this.isSaving;
    }

    renderedCallback() {
        // Only initialize once when modal opens
        if (!this.isOpen) {
            this.hasInitialized = false;
            return;
        }

        if (this.hasInitialized) {
            return;
        }

        // Populate form if editing
        if (this.editingReview) {

            this.formData = {
                authorName: this.editingReview.authorName || '',
                rating: this.editingReview.rating || 5,
                reviewText: this.editingReview.reviewText || ''
            };

        } else {
            this.resetForm();
        }

        this.hasInitialized = true;
    }

    handleAuthorChange(event) {
        this.formData = {
            ...this.formData,
            authorName: event.target.value
        };
    }

    handleRatingChange(event) {
        let value = parseInt(event.target.value, 10);

        if (isNaN(value)) {
            value = null;
        } else if (value < 1) {
            value = 1;
        } else if (value > 5) {
            value = 5;
        }
        this.formData = {
            ...this.formData,
            rating: parseInt(event.detail.value, 10)
        };
    }

    handleReviewTextChange(event) {
        this.formData = {
            ...this.formData,
            reviewText: event.target.value
        };
    }

    handleStarClick(event) {
        const rating = parseInt(event.currentTarget.dataset.value, 10);
        this.formData = {
            ...this.formData,
            rating: rating
        };
    }

    async handleSave() {
        if (this.isSaving) {
            return;
        }

        const validation = validateForm(
            this.formData,
            {
                required: ['rating', 'reviewText'],
                fieldValidators: {
                    rating: { type: 'NUMBER' },
                    reviewText: { type: 'LONG_TEXT' }
                },
            },
            this.template
        )

        if (!validation.isValid) {
            return;
        }

        if (!this.formData.rating || this.formData.rating < 1 || this.formData.rating > 5) {
            this.displayToast('Validation Error', 'Rating must be between 1 and 5', 'error');
            return;
        }
        this.isSaving = true;

        try {
            // Validate required fields
            if (!this.projectId && !this.editingReview) {
                throw new Error('Project ID is required');
            }

            // Create input object
            const reviewInput = {
                authorName: this.formData.authorName,
                rating: this.formData.rating,
                reviewText: this.formData.reviewText
            };


            let result;
            this.isLoading = true

            // if (this.editingReview && this.editingReview.id) {
            //     // Update existing review
            //     result = await updateReview({
            //         userId: this.userId,
            //         reviewId: this.editingReview.id,
            //         input: reviewInput
            //     });
            //     this.displayToast('Success', 'Review updated successfully', 'success');
            // } else {
            //     // Create new review
            //     result = await createReview({
            //         userId: this.userId,
            //         projectId: this.projectId,
            //         input: reviewInput
            //     });
            //     this.displayToast('Success', 'Review added successfully', 'success');
            // }

            // this.closeDialog();

            // // Reset form
            // this.resetForm();

            // // Dispatch save event with the review data
            // this.dispatchEvent(new CustomEvent('save', {
            //     detail: result,
            //     bubbles: true,
            //     composed: true
            // }));
            if (this.editingReview && this.editingReview.id) {
                result = await updateReview({
                    userId: this.userId,
                    reviewId: this.editingReview.id,
                    input: reviewInput
                });

                if (result.success) {
                    this.displayToast('Success', 'Review updated successfully', 'success');
                } else {
                    this.displayToast('Error', result.message, 'error');
                    return;
                }
            } else {
                result = await createReview({
                    userId: this.userId,
                    projectId: this.projectId,
                    input: reviewInput
                });

                if (result.success) {
                    this.displayToast('Success', 'Review added successfully', 'success');
                } else {
                    this.displayToast('Error', result.message, 'error');
                    return;
                }
            }

            this.closeDialog();
            this.resetForm();

            this.dispatchEvent(new CustomEvent('save', {
                detail: result.data,
                bubbles: true,
                composed: true
            }));

        } catch (error) {

            let errorMessage = 'Failed to save review';

            if (error.message) {
                errorMessage = error.message;
            } else if (error.body) {
                if (error.body.message) {
                    errorMessage = error.body.message;
                } else if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                    errorMessage = error.body.pageErrors[0].message;
                }
            }

            this.displayToast('Error', errorMessage, 'error');

        } finally {
            this.isSaving = false;
            this.isLoading = false
        }
    }

    closeDialog() {
        const dialog = this.template.querySelector('c-dialog');
        if (dialog) {
            dialog.close();
        }
    }

    handleClose() {
        if (!this.isSaving) {
            this.hasInitialized = false;
            this.resetForm();
            this.dispatchEvent(new CustomEvent('close', {
                bubbles: true,
                composed: true
            }));
        }
    }

    resetForm() {
        this.formData = {
            authorName: '',
            rating: null,
            reviewText: ''
        };
    }

    displayToast(title, message, variant) {
        showToast(this, {
            title: title,
            message: message,
            variant: variant,
        })
    }
}