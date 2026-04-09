import { LightningElement, api, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

export default class ShareOptionsModal extends LightningElement {
    @api buttonLabel = 'Share';
    @api buttonVariant = 'secondary';
    @api previewText = 'Share this page link with others.';

    isOpen = false;
    currentUrl;

    // ✅ NEW: copied message state + text (customizable)
    copied = false;
    copiedMessage = 'Profile link copied to clipboard';

    @wire(CurrentPageReference)
    setPageRef(ref) {
        if (ref) {
            this.currentUrl = window.location.href;
        }
    }

    get url() {
        return this.currentUrl || window.location.href;
    }

    openDialog(event) {
        if (event) event.stopPropagation();
        this.isOpen = true;
        this.copied = false; // reset whenever modal opens
    }

    closeDialog() {
        this.isOpen = false;
        this.copied = false;
    }

    closeOnBackdrop() {
        this.close();
    }

    stopPropagation(event) {
        event.stopPropagation();
    }

    // ✅ UPDATED: copy link + show message
    async copyLink(event) {
        if (event) event.stopPropagation();

        try {
            await navigator.clipboard.writeText(this.url);
            this.showCopiedMessage();
        } catch (e) {
            // fallback if clipboard fails
            try {
                const ta = document.createElement('textarea');
                ta.value = this.url;
                ta.setAttribute('readonly', '');
                ta.style.position = 'fixed';
                ta.style.top = '-9999px';
                document.body.appendChild(ta);
                ta.select();
                document.execCommand('copy');
                document.body.removeChild(ta);

                this.showCopiedMessage();
            } catch (err) {
            }
        }
    }

    // ✅ NEW helper: show message for 2 sec (and close modal if you want)
    showCopiedMessage() {
        this.copied = true;

        // Optional: auto-close after showing message
        // If you want to keep modal open, comment out close() inside timeout.
        setTimeout(() => {
            this.copied = false;
            this.close(); // remove this line if you don't want auto close
        }, 2000);
    }

    shareX(event) {
        if (event) event.stopPropagation();
        const text = encodeURIComponent(document.title || 'Check this out');
        const url = encodeURIComponent(this.url);
        window.open(`https://twitter.com/intent/tweet?text=${text}&url=${url}`, '_blank');
        this.close();
    }

    shareLinkedIn(event) {
        if (event) event.stopPropagation();
        const url = encodeURIComponent(this.url);
        window.open(`https://www.linkedin.com/sharing/share-offsite/?url=${url}`, '_blank');
        this.close();
    }

    shareReddit(event) {
        if (event) event.stopPropagation();
        const url = encodeURIComponent(this.url);
        const title = encodeURIComponent(document.title || 'Check this out');
        window.open(`https://www.reddit.com/submit?url=${url}&title=${title}`, '_blank');
        this.close();
    }

    shareEmail(event) {
        if (event) event.stopPropagation();
        const title = encodeURIComponent(document.title || 'Check this out');
        const url = encodeURIComponent(this.url);
        window.location.href = `mailto:?subject=${title}&body=${title}%0A%0A${url}`;
        this.close();
    }
}