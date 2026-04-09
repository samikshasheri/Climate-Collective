import { LightningElement, api } from 'lwc';

export default class ButtonComponent extends LightningElement {
    // Variant & size
    @api variant = 'default'; 
    @api size = 'default';  

    // Standard button props
    @api disabled = false;
    @api type = 'button';

    // Optional custom event
    @api useCustomEvent = false;

    // Dynamic data to pass in custom event
    @api detailData = {};

    // Compute final class based on variant and size
    get computedClass() {
        const base = 'btn-base';
        const variants = {
            default: 'btn-default',
            destructive: 'btn-destructive',
            outline: 'btn-outline',
            secondary: 'btn-secondary',
            ghost: 'btn-ghost',
            link: 'btn-link',
            cc: 'btn-cc'
        };
        const sizes = {
            default: 'btn-default-size',
            sm: 'btn-sm',
            lg: 'btn-lg',
            icon: 'btn-icon'
        };
        return `${base} ${variants[this.variant] || variants.default} ${sizes[this.size] || sizes.default}`;
    }

    handleClick(event) {
            this.dispatchEvent(new CustomEvent('onclick', {
                detail: {
                    originalEvent: event,
                    ...this.detailData
                },
                bubbles: true,    
                composed: true    
            }));
        // }
    }
}