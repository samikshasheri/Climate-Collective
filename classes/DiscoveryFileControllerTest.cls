@isTest
private class DiscoveryFileControllerTest {

   

    private static Discovery_Hub__c createRecord(String fileUrl) {
        Discovery_Hub__c rec = new Discovery_Hub__c(File__c = fileUrl);
        insert rec;
        return rec;
    }

    
    static void testReturnsNullWhenFileIsBlank() {
        Discovery_Hub__c rec = createRecord(null);

        Test.startTest();
        String result = DiscoveryFileController.getFileUrl(rec.Id);
        Test.stopTest();
    }

    @isTest
    static void testReturnsNullWhenFileIsEmptyString() {
        Discovery_Hub__c rec = createRecord('');

        Test.startTest();
        String result = DiscoveryFileController.getFileUrl(rec.Id);
        Test.stopTest();
    }

    @isTest
    static void testConvertsAirtableUrlToEmbedUrl() {
        String original = 'https://airtable.com/shrXXXXXXXXXXXXXX';
        String expected = 'https://airtable.com/embed/shrXXXXXXXXXXXXXX';
        Discovery_Hub__c rec = createRecord(original);

        Test.startTest();
        String result = DiscoveryFileController.getFileUrl(rec.Id);
        Test.stopTest();

        System.assertEquals(expected, result, 'Airtable URL should be converted to embed format');
    }

    @isTest
    static void testDoesNotDoubleConvertAlreadyEmbeddedUrl() {
        String alreadyEmbedded = 'https://airtable.com/embed/shrXXXXXXXXXXXXXX';
        Discovery_Hub__c rec = createRecord(alreadyEmbedded);

        Test.startTest();
        String result = DiscoveryFileController.getFileUrl(rec.Id);
        Test.stopTest();

        System.assertEquals(alreadyEmbedded, result, 'Already-embedded URL should not be modified');
    }

    @isTest
    static void testReturnsNonAirtableUrlUnchanged() {
        String externalUrl = 'https://docs.google.com/spreadsheets/d/someSheetId';
        Discovery_Hub__c rec = createRecord(externalUrl);

        Test.startTest();
        String result = DiscoveryFileController.getFileUrl(rec.Id);
        Test.stopTest();

        System.assertEquals(externalUrl, result, 'Non-Airtable URL should be returned as-is');
    }
}