public with sharing class faqSection {

    @AuraEnabled(cacheable=true)
    public static String getImageUrl(Id contentDocumentId) {

        ContentDocumentLink cdl = [
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE ContentDocumentId = :contentDocumentId
            LIMIT 1
        ];

        return '/sfsites/c/file-asset/' + cdl.ContentDocumentId + '?v=1';
    }
}