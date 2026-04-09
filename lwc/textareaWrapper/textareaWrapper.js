import { LightningElement, api } from 'lwc';
import { validateInput } from 'c/utility';

export default class TextareaWrapper extends LightningElement {
    @api value = '';
    @api placeholder = '';
    @api disabled = false;
    @api maxLength;
    @api rows = 3;
    @api className = '';
    @api name = '';
    @api required = false;
    @api variant = ''

    // Validation properties
    @api validateOnBlur = false;
    @api validateOnChange = false;
    @api customValidationType = null;

    // Internal validation state
    errorMessage = '';
    hasError = false;

    /** Compute dynamic CSS class for textarea */
    get computedClass() {
        let classes = 'textarea-wrapper';

        if (this.disabled) {
            classes += ' disabled';
        }

        if (this.hasError) {
            classes += ' error';
        }

        if (this.className) {
            classes += ' ' + this.className;
        }

        if (this.variant) {
            classes += ' ' + this.variant;
        }

        return classes;
    }

    get showError() {
        return this.hasError && this.errorMessage;
    }

    /**
     * Handle textarea input/change event
     */

    get remaining() {
        if (this.maxLength) {
            return this.maxLength - this.value.length;
        }
        return 0;
    }
    handleChange(event) {

        const detailValue = event.target.value;
        this.value = detailValue;

        this.hasError = false;
        this.errorMessage = '';

        let validationResult = { isValid: true, errorMessage: '', sanitizedValue: null };

        // Validate text input if validateOnChange is enabled
        if (this.validateOnChange) {
            const customValidation = this.customValidationType ? this.customValidationType : 'LONG_TEXT'
            validationResult = validateInput(
                this.name,
                detailValue,
                customValidation
            );

            if (!validationResult.isValid) {
                this.hasError = true;
                this.errorMessage = validationResult.errorMessage;
            }
        }

        if (this.maxLength) {

            this.remaining = this.maxLength - detailValue.length;
            if (this.remaining = 0) {
                this.value = detailValue.substring(0, this.maxLength);
                this.dispatchEvent(
                    new CustomEvent('change', {
                        detail: {
                            value: detailValue,
                            field: this.name,
                            type: 'LONG_TEXT',
                            isValid: validationResult.isValid,
                            errorMessage: validationResult.errorMessage,
                            sanitizedValue: validationResult.sanitizedValue || detailValue
                        },
                        bubbles: true,
                        composed: true
                    })
                );
                return;
            }
        }
        // Dispatch change event with validation results
        this.dispatchEvent(
            new CustomEvent('change', {
                detail: {
                    value: detailValue,
                    field: this.name,
                    type: 'LONG_TEXT',
                    isValid: validationResult.isValid,
                    errorMessage: validationResult.errorMessage,
                    sanitizedValue: validationResult.sanitizedValue || detailValue
                },
                bubbles: true,
                composed: true
            })
        );
    }

    /**
     * Handle textarea blur event
     */
    handleBlur(event) {
        if (!this.validateOnBlur) {
            return;
        }

        const value = event.target.value;
        const customValidation = this.customValidationType ? this.customValidationType : 'LONG_TEXT'

        // Perform validation
        const validationResult = validateInput(
            this.name,
            value,
            customValidation
        );

        // Update error state
        this.hasError = !validationResult.isValid;
        this.errorMessage = validationResult.errorMessage;

        // Dispatch blur event with validation results
        this.dispatchEvent(
            new CustomEvent('blur', {
                detail: {
                    field: this.name,
                    value: value,
                    isValid: validationResult.isValid,
                    errorMessage: validationResult.errorMessage
                },
                bubbles: true,
                composed: true
            })
        );
    }

    /**
     * Handle textarea focus event
     */
    handleFocus() {
        // Don't clear error on focus - keep it visible until user starts typing

        this.dispatchEvent(
            new CustomEvent('focus', {
                detail: {
                    field: this.name
                },
                bubbles: true,
                composed: true
            })
        );
    }

    /**
     * Public method to manually validate the textarea
     * Can be called by parent components
     * 
     * @returns {Object} - { isValid: boolean, errorMessage: string }
     */
    @api
    validate() {
        const validationResult = validateInput(
            this.name,
            this.value,
            this.customValidationType
        );

        this.hasError = !validationResult.isValid;
        this.errorMessage = validationResult.errorMessage;

        return validationResult;
    }

    /**
     * Public method to clear validation errors
     */
    @api
    clearError() {
        this.hasError = false;
        this.errorMessage = '';
    }

    /**
     * Public method to set custom error
     * Useful for server-side validation errors
     */
    @api
    setError(message) {
        this.hasError = true;
        this.errorMessage = message;
    }

    /**
     * Public method to get current value
     */
    @api
    getValue() {
        return this.value;
    }
}