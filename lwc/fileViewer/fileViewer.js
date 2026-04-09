import { LightningElement } from 'lwc';
import getFileUrl from '@salesforce/apex/DiscoveryFileController.getFileUrl';

export default class FileViewer extends LightningElement {
    recordId;
    fileUrl;

    connectedCallback() {
        // ✅ Read recordId directly from URL
        const params = new URLSearchParams(window.location.search);
        this.recordId = params.get('recordId');


        if (this.recordId) {
            this.fetchFile();
        }
    }

    fetchFile() {
        getFileUrl({ recordId: this.recordId })
            .then(result => {
                this.fileUrl = result;
            })
            .catch(error => {
            });
    }
}