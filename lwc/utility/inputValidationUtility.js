/**
 * Validation Configuration Object
 * Defines allowed characters and patterns for different field types
 */
const VALIDATION_CONFIG = {
    // Basic text fields (names, titles, short descriptions)
    TEXT: {
        pattern: /^[a-zA-Z0-9\s\-'".,:;!?()&@#$%+=/\[\]{}*<>_\\|~`^]+$/,
        maxLength: 255,
        errorMessage: 'Field contains invalid characters. Allowed: letters, numbers, and common punctuation.',
        description: 'Allows alphanumeric characters and common punctuation'
    },

    // Name fields (person names, company names, foundation names)
    NAME: {
        pattern: /^[a-zA-Z0-9\s\-'".,:;&()]+$/,
        maxLength: 255,
        errorMessage: 'Name contains invalid characters. Allowed: letters, numbers, spaces, hyphens, apostrophes, quotes, periods, commas, colons, semicolons, ampersands, and parentheses.',
        description: 'Allows names with international characters and common punctuation'
    },

    // Long text/textarea fields (descriptions, about us, vision, mission, objectives)
    LONG_TEXT: {
        pattern: /^[a-zA-Z0-9\s\-'".,:;!?()&@#$%+=/\[\]{}*_\\|~`^\n\r]+$/,
        maxLength: 32000,
        errorMessage: 'Description contains invalid characters. Allowed: letters, numbers, common punctuation, and line breaks.',
        description: 'Allows extensive text with newlines and common punctuation'
    },

    // Email addresses
    EMAIL: {
        pattern: /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/,
        maxLength: 255,
        errorMessage: 'Please enter a valid email address (e.g., user@example.com).',
        description: 'Standard email format validation'
    },

    // URL fields (website, social media)
    URL: {
        pattern: /^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$/,
        maxLength: 1000,
        errorMessage: 'Please enter a valid URL starting with http:// or https://',
        description: 'Validates HTTP/HTTPS URLs'
    },

    // Phone numbers
    PHONE: {
        pattern: /^[0-9\s\-+().ext]+$/,
        maxLength: 40,
        errorMessage: 'Phone number contains invalid characters. Allowed: numbers, spaces, hyphens, parentheses, plus sign, period, and "ext".',
        description: 'International phone number format'
    },

    // Numbers (including decimals)
    NUMBER: {
        pattern: /^\d*\.?\d+$/,
        maxLength: 18,
        errorMessage: 'Please enter a valid positive number.',
        description: 'Numeric values including decimals and negatives'
    },

    RANGE_NUMBER: {
        pattern: /^\s*\d*\.?\d+\s*(?:-\s*\d*\.?\d+)?\s*$/,
        maxLength: 50,
        errorMessage: 'Enter a valid positive number or range (e.g., 50000 or 56342 - 896520).',
        description: 'Supports only positive numbers and valid ranges (min - max)'
    },

    // Zip/Postal codes
    POSTAL_CODE: {
        pattern: /^[a-zA-Z0-9\s\-]+$/,
        maxLength: 20,
        errorMessage: 'Postal code contains invalid characters. Allowed: letters, numbers, spaces, and hyphens.',
        description: 'International postal codes'
    },

    // Alphanumeric only (no special characters)
    ALPHANUMERIC: {
        pattern: /^[a-zA-Z0-9]+$/,
        maxLength: 255,
        errorMessage: 'Field must contain only letters and numbers.',
        description: 'Strictly alphanumeric'
    },

    // Date fields (YYYY-MM-DD)
    DATE: {
        pattern: /^\d{4}-\d{2}-\d{2}$/,
        maxLength: 10,
        errorMessage: 'Please enter a valid date in YYYY-MM-DD format.',
        description: 'ISO date format'
    },

    MONTH: {
        pattern: /^\d{4}-(0[1-9]|1[0-2])$/,
        maxLength: 7,
        errorMessage: 'Please enter a valid month in YYYY-MM format (e.g., 2024-01).',
        description: 'ISO month format with validation (months 01-12)'
    },

    TIME: {
        pattern: /^([01]\d|2[0-3]):([0-5]\d)$/,
        maxLength: 5,
        errorMessage: 'Please enter a valid time in HH:MM (24-hour) format.',
        description: '24-hour time format (HH:MM)'
    },

    GST: {
        pattern: /^[A-Z0-9]{15}$/,
        maxLength: 15,
        errorMessage: 'Field must contain only captial letters and numbers and must be 15 Characters.',
        description: '15 digits alphanumeric characters'
    }
};

/**
 * Dangerous patterns that should NEVER be allowed in any field
 * These patterns indicate potential XSS, SQL injection, or script injection attempts
 */
const XSS_PATTERNS = [
    /<script[\s\S]*?>[\s\S]*?<\/script>/gi,
    /<script/gi,
    /<\/script>/gi,

    /on\w+\s*=/gi,
    /javascript:/gi,
    /vbscript:/gi,
    /data:text\/html/gi,

    /<iframe/gi,
    /<object/gi,
    /<embed/gi,
    /<link/gi,

    /expression\s*\(/gi,
    /@import/gi,

    /<!--/g,
    /-->/g,

    /\x00/g
];




// SQL injection structure patterns (NOT normal words)
const SQL_INJECTION_PATTERNS = [

    /* ====== Core Query Structures ====== */

    /\bSELECT\s+[\s\S]+?\s+FROM\s+/gi,
    /\bUNION\s+ALL?\s*SELECT\b/gi,
    /\bINSERT\s+INTO\b/gi,
    /\bDELETE\s+FROM\b/gi,
    /\bUPDATE\s+\w+\s+SET\b/gi,
    /\bDROP\s+(TABLE|DATABASE)\b/gi,
    /\bALTER\s+TABLE\b/gi,
    /\bTRUNCATE\s+TABLE\b/gi,
    /\bEXEC(\s+|\()|\bEXECUTE\b/gi,
    /\bMERGE\s+INTO\b/gi,

    /* ====== Conditional Injection ====== */

    /['"`]\s*(OR|AND)\s+[\s\S]+?(=|LIKE|>|<|IN|BETWEEN)/gi,
    /\b(OR|AND)\s+\d+\s*=\s*\d+/gi,
    /\b(OR|AND)\s+['"`].+?['"`]/gi,

    /* ====== Boolean-Based Injection ====== */

    /\b(OR|AND)\s+\w+\s*(=|LIKE|>|<)\s*['"`]?\w+/gi,

    /* ====== Comment Injection ====== */

    /--/g,
    /#\s*$/gm,
    /\/\*[\s\S]*?\*\//g,

    /* ====== Stacked Queries ====== */

    /;\s*(SELECT|INSERT|DELETE|UPDATE|DROP|ALTER|TRUNCATE|EXEC)/gi,

    /* ====== Information Schema / Metadata Attacks ====== */

    /\bINFORMATION_SCHEMA\b/gi,
    /\bSYSOBJECTS\b/gi,
    /\bSYSCOLUMNS\b/gi,
    /\bXP_CMDSHELL\b/gi,

    /* ====== Time-Based Injection ====== */

    /\bSLEEP\s*\(/gi,
    /\bWAITFOR\s+DELAY\b/gi,
    /\bBENCHMARK\s*\(/gi,

    /* ====== Encoded / Obfuscated ====== */

    /\bCHAR\s*\(/gi,
    /\bNCHAR\s*\(/gi,
    /\bCAST\s*\(/gi,
    /\bCONVERT\s*\(/gi,

    /* ====== Common Bypass Patterns ====== */

    /\bIS\s+NULL\b/gi,
    /\bIS\s+NOT\s+NULL\b/gi,
    /\bLIKE\s+['"`]?%/gi
];



/**
 * Field type mapping based on common field names
 * Maps field names to validation rules
 */
const FIELD_TYPE_MAP = {
    // Email fields
    email: 'EMAIL',
    emailId: 'EMAIL',
    companyEmailId: 'EMAIL',
    contactEmail: 'EMAIL',

    // URL fields
    website: 'URL',
    websiteLink: 'URL',
    socialLink: 'URL',
    socialMedia: 'URL',
    linkedin: 'URL',
    url: 'URL',

    // Name fields
    foundationName: 'NAME',
    name: 'NAME',
    firstName: 'NAME',
    lastName: 'NAME',
    contactName: 'NAME',
    companyName: 'NAME',
    currentCompany: 'NAME',
    organizationName: 'NAME',
    designation: 'NAME',
    title: 'NAME',

    // Long text fields
    description: 'LONG_TEXT',
    aboutUs: 'LONG_TEXT',
    vision: 'LONG_TEXT',
    mission: 'LONG_TEXT',
    objectives: 'LONG_TEXT',
    jobDescription: 'LONG_TEXT',
    educationDetails: 'LONG_TEXT',
    businessModelPitch: 'LONG_TEXT',
    oneLinePitch: 'LONG_TEXT',

    // Phone fields
    phone: 'PHONE',
    phoneNumber: 'PHONE',
    mobile: 'PHONE',

    // Postal code fields
    pincode: 'POSTAL_CODE',
    postalCode: 'POSTAL_CODE',
    zipCode: 'POSTAL_CODE',
    zip: 'POSTAL_CODE',

    // Address fields (more permissive)
    street: 'TEXT',
    address: 'TEXT',
    city: 'NAME',
    state: 'NAME',
    country: 'NAME',

    // Date fields
    incorporationYear: 'DATE',
    startDate: 'DATE',
    endDate: 'DATE',

    // Referral and other text fields
    referral: 'TEXT',
    beneficiaries: 'TEXT',
    partners: 'TEXT',

    // Skills and tags (comma-separated)
    skills: 'TEXT',
    tags: 'TEXT'
};

/**
 * Main Validation Function
 * 
 * @param {string} fieldName - Name of the field being validated
 * @param {string} value - Value to validate
 * @param {string} fieldType - Optional explicit field type override
 * @returns {Object} - { isValid: boolean, errorMessage: string, sanitizedValue: string }
 */
export function validateInput(fieldName, value, fieldType = null) {
    // Return valid for empty values (required validation handled separately)
    if (!value || (typeof value == "string" && value.trim() === '')) {
        return {
            isValid: true,
            errorMessage: '',
            sanitizedValue: value
        };
    }
    const stringValue = String(value).trim();

    // Convert to string and trim


    // First, check for dangerous patterns (XSS, injection attempts)
    const dangerousPatternCheck = checkDangerousPatterns(stringValue);
    if (!dangerousPatternCheck.isValid) {
        return dangerousPatternCheck;
    }

    // Determine validation rule to use

    const validationType = fieldType || FIELD_TYPE_MAP[fieldName] || 'TEXT';
    const validationRule = VALIDATION_CONFIG[validationType];


    // Check length
    if (stringValue.length > validationRule.maxLength) {
        return {
            isValid: false,
            errorMessage: `Maximum length of ${validationRule.maxLength} characters exceeded. Current length: ${stringValue.length}`,
            sanitizedValue: stringValue
        };
    }

    if (!validationRule.pattern.test(stringValue)) {  // Check against pattern
        return {
            isValid: false,
            errorMessage: validationRule.errorMessage,
            sanitizedValue: stringValue
        };
    } else if (validationType == 'RANGE_NUMBER') {
        const result = validateRange(stringValue);

        if (!result) {
            return {
                isValid: false,
                errorMessage: 'Invalid range: The first number must be less than the second number',
                sanitizedValue: stringValue
            }
        }
    }

    // All checks passed
    return {
        isValid: true,
        errorMessage: '',
        sanitizedValue: stringValue
    };
}

/**
 * Check for dangerous patterns (XSS and injection attempts)
 * 
 * @param {string} value - Value to check
 * @returns {Object} - { isValid: boolean, errorMessage: string }
 */
function checkDangerousPatterns(value) {

    // XSS patterns
    for (const pattern of XSS_PATTERNS) {
        if (pattern.test(value)) {
            return {
                isValid: false,
                errorMessage: 'Input contains potentially malicious HTML or script content.',
                sanitizedValue: value
            };
        }
    }

    // SQL injection structure patterns
    for (const pattern of SQL_INJECTION_PATTERNS) {
        if (pattern.test(value)) {
            return {
                isValid: false,
                errorMessage: 'SQL-like query patterns are not allowed in this field.',
                sanitizedValue: value
            };
        }
    }

    return {
        isValid: true,
        errorMessage: '',
        sanitizedValue: value
    };
}


/**
 * Validate multiple fields at once
 * Useful for form-level validation
 * 
 * @param {Object} formData - Object containing field names and values
 * @returns {Object} - { isValid: boolean, errors: Object<fieldName, errorMessage> }
 */
export function validateForm(formData, rules = {}, template, options = {}) {
    const errors = {};

    const {
        required = [],
        conditionalRequired = [],
        fieldValidators = {},
        dateFields = [],
        fileValidators = [],
        startDateValidation = [],
        timeValidation = [],
        lastDateValidation = [],
    } = rules;

    const isEmpty = (value) => {
        if (value === undefined || value === null) return true;
        if (typeof value === 'string' && value.trim() === '') return true;
        if (Array.isArray(value) && value.length === 0) return true;
        return false;
    };

    /* ---------------- REQUIRED FIELDS ---------------- */
    required.forEach(field => {
        if (isEmpty(formData[field])) {

            errors[field] = 'This field is required';
        }
    });

    /* ------------ CONDITIONAL REQUIRED --------------- */
    conditionalRequired.forEach(({ field, when, message }) => {
        if (when(formData) && isEmpty(formData[field])) {
            errors[field] = message || 'This field is required';
        }
    });

    /* ---------------- FIELD VALIDATION ---------------- */
    Object.entries(fieldValidators).forEach(([field, config]) => {
        const value = formData[field];
        if (isEmpty(value)) return;

        const result = validateInput(field, value, config.type);
        if (!result.isValid) {
            errors[field] = result.errorMessage;
        }
    });

    /* ---------------- DATE VALIDATION ---------------- */
    if (dateFields.length > 0) {
        dateFields.forEach(({ errorField, start, end, message }) => {
            const endDate = typeof end === 'string' ? formData[end] : end;
            const startDate = typeof start === 'string' ? formData[start] : start;


            const result = validateDate(startDate,
                endDate,
                message ? message : '');
            if (!result.isValid) {
                errors[errorField] = result.errorMessage;
            }
        })
    }

    /* ---------------- FILE VALIDATION ---------------- */
    fileValidators.forEach(({ field, allowedExtensions }) => {
        const file = formData[field];
        if (!file || !file.fileName) return;

        const ext = file.fileName.split('.').pop().toLowerCase();
        if (!allowedExtensions.includes(ext)) {
            errors[field] =
                `Invalid file type. Allowed: ${allowedExtensions.join(', ')}`;
        }
    });

    // if (startDateValidation) {
    startDateValidation.forEach(({ field, message }) => {
        const value = formData[field];
        const result = validateStartDate(value, message);
        if (!result.isValid) {
            errors[field] = result.errorMessage;
        }
    })

    timeValidation.forEach(({ start, end, field, startDate, endDate }) => {
        const endTime = typeof end === 'string' ? formData[end] : end;
        const startTime = typeof start === 'string' ? formData[start] : start;
        const startDateValue = typeof startDate === 'string' ? formData[startDate] : start;
        const endDateValue = typeof endDate === 'string' ? formData[endDate] : start;
        const result = validateTimeRange(startTime, endTime, startDateValue, endDateValue);
        if (!result.isValid) {
            errors[field] = result.errorMessage;
        }
    })

    lastDateValidation.forEach(({ lastDate, message, field }) => {
        const result = validatePastDate(formData[lastDate], message);
        if (!result.isValid) {
            errors[field] = result.errorMessage;
        }
    })

    /* ---------------- APPLY ERRORS TO UI ---------------- */
    if (template && Object.keys(errors).length > 0) {
        applyErrorsToInputs(template, errors);
    }

    return {
        isValid: Object.keys(errors).length === 0,
        errors
    };
}

/* ================= UI ERROR HANDLING ================= */

function applyErrorsToInputs(template, errors) {
    const elements = template.querySelectorAll(
        'c-input-wrapper, c-textarea-wrapper, c-multi-select-dropdown, c-custom-select'
    );

    let firstErrorElement = null;
    const length = elements.length;

    for (let i = 0; i < length; i++) {
        if (elements[i].clearError) elements[i].clearError();
        if (elements[i].name && elements[i].name in errors) {
            if (elements[i].setError) {
                elements[i].setError(errors[elements[i].name]);
            }

            // Capture only the FIRST error element for scrolling
            if (!firstErrorElement) {
                firstErrorElement = elements[i];
            }

        }
    }

    if (firstErrorElement) {
        firstErrorElement.scrollIntoView({ behavior: 'smooth', block: 'center' })
    }
}

/**
 * Sanitize HTML to prevent XSS
 * This should be used when you absolutely need to allow some HTML (rare cases)
 * 
 * @param {string} html - HTML string to sanitize
 * @returns {string} - Sanitized HTML
 */
export function sanitizeHTML(html) {
    const div = document.createElement('div');
    div.textContent = html;
    return div.innerHTML;
}

/**
 * Escape special characters for safe display
 * Use this when displaying user input back to the page
 * 
 * @param {string} text - Text to escape
 * @returns {string} - Escaped text
 */
export function escapeHTML(text) {
    if (!text) return text;

    const map = {
        '&': '&amp;',
        '<': '&lt;',
        '>': '&gt;',
        '"': '&quot;',
        "'": '&#x27;',
        '/': '&#x2F;'
    };

    return String(text).replace(/[&<>"'\/]/g, (char) => map[char]);
}

/**
 * Get validation info for a specific field
 * Useful for displaying help text or validation rules to users
 * 
 * @param {string} fieldName - Name of the field
 * @returns {Object} - Validation configuration for the field
 */
export function getValidationInfo(fieldName) {
    const validationType = FIELD_TYPE_MAP[fieldName] || 'TEXT';
    return VALIDATION_CONFIG[validationType];
}

/**
 * Custom validation for file inputs
 * Validates file type and size
 * 
 * @param {File} file - File object from input
 * @param {Array} allowedTypes - Array of allowed MIME types
 * @param {number} maxSizeMB - Maximum file size in MB
 * @returns {Object} - { isValid: boolean, errorMessage: string }
 */
export function validateFile(file, allowedTypes = [], maxSizeMB = 3) {
    if (!file) {
        return { isValid: true, errorMessage: '' };
    }

    // Check file type
    if (allowedTypes.length > 0 && !allowedTypes.includes(file.type)) {
        return {
            isValid: false,
            errorMessage: `Invalid file type. Allowed types: ${allowedTypes.join(', ')}`
        };
    }

    // Check file size
    const maxSizeBytes = maxSizeMB * 1024 * 1024;
    if (file.size > maxSizeBytes) {
        return {
            isValid: false,
            errorMessage: `File size exceeds ${maxSizeMB}MB limit. Current size: ${(file.size / 1024 / 1024).toFixed(2)}MB`
        };
    }

    // Check filename for malicious patterns
    const filename = file.name;
    const filenameCheck = checkDangerousPatterns(filename);
    if (!filenameCheck.isValid) {
        return {
            isValid: false,
            errorMessage: 'Filename contains invalid characters.'
        };
    }

    return { isValid: true, errorMessage: '' };
}

function validateRange(value) {
    if (!value) return true;

    const matches = value.match(/\d*\.?\d+/g);

    if (!matches) return false;

    // Single number
    if (matches.length === 1) {
        return true;
    }

    // Range case
    if (matches.length === 2) {
        const start = parseFloat(matches[0]);
        const end = parseFloat(matches[1]);

        return start <= end; // Ensure valid range
    }

    return false;
}

export function validateDate(startDate, endDate, message = '') {

    if (!startDate && endDate) {

        return { isValid: false, errorMessage: message.trim().length > 0 ? message : 'Please select a Start Date before entering an End Date' };
    }


    let start;
    if (startDate) {

        if (/^\d{4}-\d{2}$/.test(startDate)) {
            start = new Date(`${startDate}-01`)

        } else {
            start = new Date(startDate)
        }

    }
    if (endDate == null) {
        return { isValid: true, errorMessage: '' };
    }

    let end;
    if (/^\d{4}-\d{2}$/.test(endDate)) {
        end = new Date(`${endDate}-01`)
    } else {
        end = new Date(endDate)

    }


    if (start && end && (start > end)) {

        return {
            isValid: false,
            errorMessage: message.trim().length > 0 ? message : 'Start Date cannot be greater than End Date'
        };
    }

    return { isValid: true, errorMessage: '' };

}

export function validateStartDate(startDate, message = '') {

    if (!startDate) return { isValid: true, errorMessage: '' };

    const inputDate = new Date(startDate);

    const today = new Date();

    if (inputDate > today) {
        return {
            isValid: false,
            errorMessage: message.trim().length > 0 ? message : 'Start Date cannot be in the future'
        }
    }

    return {
        isValid: true,
        errorMessage: ''
    }
}

function validateTimeRange(startTime, endTime, startDate = null, endDate = null) {
    if (!startTime || !endTime) {
        return { isValid: true, errorMessage: '' };
    }
    
    const timePattern = /^([01]\d|2[0-3]):([0-5]\d)$/;

    // Format validation
    if (!timePattern.test(startTime)) {
        return {
            isValid: false,
            errorMessage: 'Start time is not in valid HH:MM format'
        };
    }

    if (!timePattern.test(endTime)) {
        return {
            isValid: false,
            errorMessage: 'End time is not in valid HH:MM format'
        }
    }

    const now = new Date();

    const today = now.toISOString().split('T')[0];

    const startDateTime = new Date(`${startDate ? startDate : today}T${startTime}:00`);
    const endDateTime = new Date(`${endDate ? endDate : today}T${endTime}:00`);

    // Check if in past
    if (startDateTime < now) {
        return {
            isValid: false,
            errorMessage: 'Start time cannot be in the past'
        }
    }

    if (endDateTime < now) {
        return {
            isValid: false,
            errorMessage: 'End time cannot be in the past'
        }
    }

    // Check if end is before start
    if (endDateTime <= startDateTime) {
        return {
            isValid: false,
            errorMessage: 'End time must be later than start time'
        }
    }

    return {
        isValid: true,
        errorMessage: ''
    };
}

function validatePastDate(lastDate, message = null) {

    if (!lastDate) return { isValid: true, errorMessage: '' };

    const today = new Date();
    const date = new Date(lastDate);
    const todayMonth  = today.getMonth() + 1;
    const todayDate = today.getDate();
    const todayYear = today.getFullYear();
    const dateMonth  = date.getMonth() + 1;
    const dateDate = date.getDate();
    const dateYear = date.getFullYear();

    if ((todayDate > dateDate) && (todayMonth >= dateMonth) && (todayYear >= dateYear)) {
        return {
            isValid: false,
            errorMessage: message.trim().length > 0 ? message : 'Last Date cannot be in the future'
        }
    }

    return {
        isValid: true,
        errorMessage: ''
    }
}

/**
 * Export all functions for use in LWC
 */
export default {
    validateInput,
    validateForm,
    sanitizeHTML,
    escapeHTML,
    getValidationInfo,
    validateFile,
    validateDate,
    validateStartDate,
    VALIDATION_CONFIG,
    FIELD_TYPE_MAP
};