import { LightningElement, api } from 'lwc';
import { validateInput, validateFile } from 'c/utility';

export default class InputWrapper extends LightningElement {
    @api type = 'text';
    @api placeholder = '';
    @api value = '';
    @api disabled = false;
    @api name = '';
    @api fieldAttr = '';
    @api variant = 'input-wrapper';
    @api inputSize = '';
    @api accept = '';
    @api required = false;
    @api checked = false;

    // Validation properties
    @api validateOnBlur = false;
    @api validateOnChange = false;
    @api customValidationType = null;

    // Internal validation state
    errorMessage = '';
    hasError = false;

    get inputClasses() {
        const isDate = this.type === 'date' || this.type === 'datetime-local' || this.type === 'time';
        const dateClass = isDate ? 'date-input' : '';
        const baseClasses = `base ${this.variant} ${this.inputSize} ${dateClass}`;

        if (this.hasError) {
        return `${baseClasses} error`;
        }

        return baseClasses;
    }

    get acceptedFileFormat() {
        return this.accept ? this.accept.split(',') : ''
    }

    get isFile() {
        return this.type === 'file';
    }

    get inputType() {
        return this.type === 'number' ? 'text' : this.type;
    }

    storedFile = null;

    get fileLabel() {


        return this.storedFile
            ? this.storedFile.name
            : 'No File Chosen';
    }

    get filePlaceholderClass() {
        return this.hasError ? 'error' : '';
    }

    get showError() {
        return this.hasError && this.errorMessage;
    }

    openFileDialog(event) {
        event.preventDefault();
        const input = this.template.querySelector(`lightning-file-upload`);
        input.click();
    }

    handleFileChange(event) {
        console.log('file ', JSON.stringify(event.detail.files))

        const file = event.detail.files[0];

        if (!file) {
            return;
        }

        // Store file only when selected
        this.storedFile = file;

        this.hasError = false;
        this.errorMessage = '';

        this.dispatchEvent(
            new CustomEvent('change', {
                detail: {
                    field: this.name,
                    type: 'file',
                    value: file
                },
                bubbles: true,
                composed: true
            })
        );
    }

    /**
     * Handle input change event
     */
    handleChange(event) {
        let detailValue;
        let validationResult = { isValid: true, errorMessage: '', sanitizedValue: null };

        // Clear previous errors when user starts typing
        this.hasError = false;
        this.errorMessage = '';

        // Handle different input types
        if (this.type === 'file') {
            const file = event.target.files[0];
            detailValue = file;

            // Validate file if present
            if (file) {
                const allowedTypes = this.accept ? this.accept.split(',').map(t => t.trim()) : [];
                validationResult = validateFile(file, allowedTypes, 3);

                if (!validationResult.isValid) {
                    this.hasError = true;
                    this.errorMessage = validationResult.errorMessage;
                }
            }
        } else if (this.type === 'checkbox') {
            detailValue = event.target.checked;
        } else if (this.type === 'number' && this.validateOnChange) {
            detailValue = event.target.value;
            this.value = detailValue;
            const validation = this.customValidationType ? this.customValidationType : 'NUMBER'

            validationResult = validateInput(
                this.name,
                detailValue,
                validation
            );

            if (!validationResult.isValid) {
                this.hasError = true;
                this.errorMessage = validationResult.errorMessage;
            }
        } else {
            detailValue = event.target.value;
            this.value = detailValue;
            if (this.validateOnChange && this.type !== 'date' && this.type !== 'checkbox') {
                validationResult = validateInput(
                    this.name,
                    detailValue,
                    this.customValidationType
                );

                if (!validationResult.isValid) {
                    this.hasError = true;
                    this.errorMessage = validationResult.errorMessage;
                }
            }
        }

        // Dispatch change event with validation results
        this.dispatchEvent(
            new CustomEvent('change', {
                detail: {
                    value: detailValue,
                    field: this.name,
                    type: this.type,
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
     * Handle input blur event
     */
    handleBlur(event) {
        if (!this.validateOnBlur || this.type === 'file' || this.type === 'checkbox' || this.type === 'date') {
            return;
        }

        const value = event.target.value;

        // Perform validation
        const validationResult = validateInput(
            this.name,
            value,
            this.customValidationType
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
     * Handle input focus event
     */
    handleFocus() {
        // Clear error on focus
        this.hasError = false;
        this.errorMessage = '';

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
     * Public method to manually validate the input
     * @returns {Object} - { isValid: boolean, errorMessage: string }
     */
    @api
    validate() {
        // Date and checkbox fields always pass — no internal validation
        if (this.type === 'checkbox' || this.type === 'date') {
            this.hasError = false;
            this.errorMessage = '';
            return { isValid: true, errorMessage: '' };
        }

        // File validation
        if (this.type === 'file') {
            const fileInput = this.template.querySelector('input[type="file"]');
            const file = fileInput?.files[0];

            if (file) {
                const allowedTypes = this.accept ? this.accept.split(',').map(t => t.trim()) : [];
                const validationResult = validateFile(file, allowedTypes, 10);

                this.hasError = !validationResult.isValid;
                this.errorMessage = validationResult.errorMessage;

                return validationResult;
            }

            return { isValid: true, errorMessage: '' };
        }

        // Text input validation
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