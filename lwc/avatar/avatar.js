import { LightningElement, api } from 'lwc';

export default class Avatar extends LightningElement {
    @api name = '';
    @api imageUrl = '';
    @api avatar = '';
    @api variant = '';
    @api imageVariant = '';

    connectedCallback() {
    }

    get initials() {
        if (!this.name) return '';
        return this.name
            .split(' ')
            .map(n => n[0])
            .join('')
            .toUpperCase()
            .substring(0, 2); 
    }

    get avatarClasses() {
        return `avatar ${this.variant}`
    }
    
   get avatarImage() {
    return (this.avatar ? `avatar-image ${this.avatar}` : 'avatar-image') + 
           `${this.imageVariant ? ` ${this.imageVariant}` : ''}`;
}

    get hasImage() {
        return !!(this.imageUrl && this.imageUrl.trim());
    }
}