import { LightningElement, api } from 'lwc';

export default class LabelWrapper extends LightningElement {
    /** HTML "for" attribute to link label with input */
    @api forid = '';

    /** Disabled state (applies muted style) */
    @api disabled = false;

    /** Variant: default | secondary | small | large */
    @api variant = 'default';

    /** Optional extra CSS classes */
    @api className = '';

    @api required = false;

    get computedClass() {
        let baseClass = 'label';
        // variant-based classes
        if (this.variant) {
            baseClass += ` label-${this.variant}`;
        }
        // disabled styling
        if (this.disabled) {
            baseClass += ' label-disabled';
        }
        // any extra custom classes
        if (this.className) {
            baseClass += ` ${this.className}`;
        }
        return baseClass;
    }
}