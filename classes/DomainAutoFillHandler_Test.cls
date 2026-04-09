@IsTest
public class DomainAutoFillHandler_Test {

    @IsTest
    static void testPopulateDomains_basicMapping() {

        Domain__c d1 = new Domain__c(
            Domain_3__c = 'D3A',
            Domain_2__c = 'D2A',
            Domain_1__c = 'D1A'
        );

        Domain__c d2 = new Domain__c(
            Domain_3__c = 'D3B',
            Domain_2__c = 'D2B',
            Domain_1__c = 'D1B'
        );

        insert new List<Domain__c>{ d1, d2 };

        Role__c r1 = new Role__c();
        r1.Domain_3__c = 'D3A';

        Role__c r2 = new Role__c();
        r2.Domain_3__c = 'D3A; D3B'; 

        List<Role__c> roles = new List<Role__c>{ r1, r2 };

        Test.startTest();
        DomainAutoFillHandler.populateDomains(roles);
        Test.stopTest();

        System.assertEquals('D2A', r1.Domain_2__c, 'r1 Domain_2 should be filled');
        System.assertEquals('D1A', r1.Domain_1__c, 'r1 Domain_1 should be filled');

        System.assert(r2.Domain_2__c != null && r2.Domain_2__c.contains('D2A'), 'r2 Domain_2 should contain D2A');
        System.assert(r2.Domain_2__c != null && r2.Domain_2__c.contains('D2B'), 'r2 Domain_2 should contain D2B');

        System.assert(r2.Domain_1__c != null && r2.Domain_1__c.contains('D1A'), 'r2 Domain_1 should contain D1A');
        System.assert(r2.Domain_1__c != null && r2.Domain_1__c.contains('D1B'), 'r2 Domain_1 should contain D1B');
    }

    @IsTest
    static void testPopulateDomains_blankDomain3_returnsSafely() {

        Role__c r = new Role__c();
        r.Domain_3__c = null;

        Test.startTest();
        DomainAutoFillHandler.populateDomains(new List<Role__c>{ r });
        Test.stopTest();

        System.assertEquals(null, r.Domain_2__c);
        System.assertEquals(null, r.Domain_1__c);
    }
}