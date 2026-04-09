import { LightningElement, api } from 'lwc';

export default class Badge extends LightningElement {
    @api variant = 'default';
    @api className = '';

    get computedClass() {
        const variantClass = this.getVariantClass(this.variant);

        // merge class lists (equivalent to cn())
        return `badge ${variantClass} ${this.className}`.trim();
    }

    getVariantClass(variant) {
        switch (variant) {
            case 'secondary':
                return 'badge-secondary';
            case 'destructive':
                return 'badge-destructive';
            case 'outline':
                return 'badge-outline';
            default:
                return 'badge-default';
        }
    }

}