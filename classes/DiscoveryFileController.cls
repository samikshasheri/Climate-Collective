public with sharing class DiscoveryFileController {

    @AuraEnabled(cacheable=true)
    public static String getFileUrl(Id recordId) {
        Discovery_Hub__c rec = [
            SELECT File__c
            FROM Discovery_Hub__c
            WHERE Id = :recordId
            LIMIT 1
        ];

        if (String.isBlank(rec.File__c)) {
            return null;
        }

        String url = rec.File__c;

        if (url.contains('airtable.com/') && !url.contains('/embed/')) {
            url = url.replace('airtable.com/', 'airtable.com/embed/');
        }

        return url;
    }
}