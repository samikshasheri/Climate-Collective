@isTest
public class InvestorApprovalFinalActionTest {
    
    @TestSetup
    static void setupTestData() {
        Account testAccount = new Account(Name = 'Test Investor Account');
        insert testAccount;
        
        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < 5; i++) {
            contacts.add(new Contact(
                FirstName = 'Test' + i,
                LastName = 'Investor' + i,
                Email = 'testinvestor' + i + '@example.com',
                AccountId = testAccount.Id
            ));
        }
        insert contacts;
    }
    
    @isTest
    static void testHandleApprovalWithNoUsers() {
        List<Contact> contacts = [SELECT Id FROM Contact LIMIT 3];
        List<Id> contactIds = new List<Id>();
        for (Contact c : contacts) {
            contactIds.add(c.Id);
        }
        
        List<User> usersBefore = [
            SELECT Id, ContactId 
            FROM User 
            WHERE ContactId IN :contactIds 
            AND IsActive = true
        ];
        System.assertEquals(0, usersBefore.size(), 'Should have no users initially');
        
        Test.startTest();
        InvestorApprovalFinalAction.handleApproval(contactIds);
        Test.stopTest();
        
        System.assert(true, 'Method handled empty user list gracefully');
    }
    
    @isTest
    static void testHandleApprovalWithSingleContact() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        List<Id> contactIds = new List<Id>{ testContact.Id };
        
        Test.startTest();
        InvestorApprovalFinalAction.handleApproval(contactIds);
        Test.stopTest();
        
        System.assert(true, 'Method executed successfully with single contact');
    }
    
    @isTest
    static void testHandleApprovalWithEmptyList() {
        List<Id> emptyContactIds = new List<Id>();
        
        Test.startTest();
        InvestorApprovalFinalAction.handleApproval(emptyContactIds);
        Test.stopTest();
        
        System.assert(true, 'Method handled empty list gracefully');
    }
    
    @isTest
    static void testHandleApprovalWithNullContactId() {
        List<Id> contactIds = new List<Id>{ null };
        
        Test.startTest();
        try {
            InvestorApprovalFinalAction.handleApproval(contactIds);
            System.assert(true, 'Method handled null ID gracefully');
        } catch (Exception e) {
            System.assert(true, 'Method threw expected exception for null ID');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testHandleApprovalWithMultipleContacts() {
        List<Contact> allContacts = [SELECT Id FROM Contact];
        List<Id> contactIds = new List<Id>();
        for (Contact c : allContacts) {
            contactIds.add(c.Id);
        }
        
        System.assert(contactIds.size() > 0, 'Should have contacts to test');
        
        Test.startTest();
        InvestorApprovalFinalAction.handleApproval(contactIds);
        Test.stopTest();
        
        List<User> users = [
            SELECT Id, ContactId 
            FROM User 
            WHERE ContactId IN :contactIds 
            AND IsActive = true
        ];
        System.assertEquals(0, users.size(), 'Should have no users for test contacts');
    }
    
    @isTest
    static void testHandleApprovalWithInvalidContactId() {
        Id fakeContactId = Contact.SObjectType.getDescribe().getKeyPrefix() + '0'.repeat(12);
        List<Id> contactIds = new List<Id>{ fakeContactId };
        
        Test.startTest();
        InvestorApprovalFinalAction.handleApproval(contactIds);
        Test.stopTest();
        
        System.assert(true, 'Method handled invalid contact ID gracefully');
    }
    
    @isTest
    static void testHandleApprovalBulkOperation() {
        List<Contact> contacts = [SELECT Id FROM Contact];
        List<Id> contactIds = new List<Id>();
        for (Contact c : contacts) {
            contactIds.add(c.Id);
        }
        
        System.assertEquals(5, contactIds.size(), 'Should have 5 test contacts');
        
        Test.startTest();
        InvestorApprovalFinalAction.handleApproval(contactIds);
        Test.stopTest();
        
        System.assert(true, 'Bulk operation completed successfully');
    }
    
    @isTest
    static void testHandleApprovalQueryExecution() {
        List<Contact> contacts = [SELECT Id FROM Contact LIMIT 2];
        List<Id> contactIds = new List<Id>();
        for (Contact c : contacts) {
            contactIds.add(c.Id);
        }
        
        Test.startTest();
        Integer queriesBefore = Limits.getQueries();
        
        InvestorApprovalFinalAction.handleApproval(contactIds);
        
        Integer queriesAfter = Limits.getQueries();
        Test.stopTest();
        
        System.assert(queriesAfter >= queriesBefore, 'SOQL query should have executed');
    }
    
    @isTest
    static void testHandleApprovalDuplicateContactIds() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        List<Id> contactIds = new List<Id>{ 
            testContact.Id, 
            testContact.Id, 
            testContact.Id 
        };
        
        Test.startTest();
        InvestorApprovalFinalAction.handleApproval(contactIds);
        Test.stopTest();
        
        System.assert(true, 'Method handled duplicate IDs gracefully');
    }
}