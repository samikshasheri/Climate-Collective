import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export function showToast(component, { title, message, variant }) {
    const toastEvent = new ShowToastEvent({
        title,
        message,
        variant,
        mode: 'dismissable'
    })

    component.dispatchEvent(toastEvent);
}