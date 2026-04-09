export function getRecordId(currentPageReference) {
    if (!currentPageReference) return null;

    if (currentPageReference.attributes && currentPageReference.attributes.recordId) {
        return currentPageReference.attributes.recordId;
    }
}