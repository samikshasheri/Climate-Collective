import { LightningElement, api } from 'lwc';

export default class Dialog extends LightningElement {
    @api isOpen = false;
    @api showCloseButton = false;
    @api closeOnOverlayClick = false;
    @api closeOnEscape = false;
    @api width = ''

    _isVisible = false;
    _isAnimating = false;
    _isClosing = false;
    _previousIsOpen = false;

    connectedCallback() {
        if (this.closeOnEscape) {
            this.handleEscapeKey = this.handleEscapeKey.bind(this);
            document.addEventListener('keydown', this.handleEscapeKey);
        }
    }

    disconnectedCallback() {
        if (this.closeOnEscape) {
            document.removeEventListener('keydown', this.handleEscapeKey);
        }
        this._unlockBody();
    }

    renderedCallback() {
        if (this.isOpen && !this._isVisible && !this._isAnimating) {
            this._isVisible = true;
            this._isAnimating = true;
            this._lockBody();
            setTimeout(() => {
                this._isAnimating = false;
            }, 200);
        }
        this.template.addEventListener("onselectclick", this.handleHeightChange.bind(this))
    }

    handleHeightChange(event) {
        const childHeight = event.detail.height;
        const dialog = this.template.querySelector(".dialog-content");
        const childRect = childHeight.getBoundingClientRect();
        const dialogRect = dialog.getBoundingClientRect();
        const relativeOffSet = childRect - dialogRect;
        const childComponent = this.template.querySelector("c-custom-select");
        childComponent.handleDropdownDirection(relativeOffSet);
    }

    handleEscapeKey(event) {
        if (event.key === 'Escape' && this.isOpen && !this._isClosing) {
            this.closeDialog();
        }
    }

    handleOverlayClick(event) {
        event.stopPropagation();
        event.preventDefault();

        if (this.closeOnOverlayClick === true &&
            event.target.classList.contains('dialog-overlay') &&
            !this._isClosing) {
            this.closeDialog();
        }
    }
    _lockBody() {
        this._scrollY = window.scrollY; 
        document.body.style.overflow = 'hidden';
    }
    _unlockBody() {
        document.body.style.overflow = '';
        window.scrollTo(0, this._scrollY || 0);
    }

    @api handleCloseClick() {
        if (!this._isClosing) {
            this.closeDialog();
        }
    }

    @api closeDialog() {
        if (this._isClosing) return;
        this._isClosing = true;
        setTimeout(() => {
            this._isVisible = false;
            this._isClosing = false;
            this.dispatchEvent(new CustomEvent('close', { bubbles: true, composed: true }));
            this._unlockBody();
        }, 200); 
    }

    @api
    open() {
        this.isOpen = true;
        this._isVisible = false;
        this._isClosing = false;
        this.dispatchEvent(new CustomEvent('open'));
    }

    @api
    close() {
        this.closeDialog();
    }

    get shouldRender() {
        return this.isOpen || this._isVisible;
    }

    get dialogClasses() {
        return 'dialog-container' +
            (this._isVisible && !this._isClosing ? ' open' : '') +
            (this._isClosing ? ' closing' : '');
    }

    get overlayClasses() {
        return 'dialog-overlay' +
            (this._isVisible && !this._isClosing ? ' open' : '') +
            (this._isClosing ? ' closing' : '');
    }

    get contentClasses() {
        return 'dialog-content ' + this.width +
            (this._isVisible && !this._isClosing ? ' open' : '') +
            (this._isClosing ? ' closing' : '');
    }
}