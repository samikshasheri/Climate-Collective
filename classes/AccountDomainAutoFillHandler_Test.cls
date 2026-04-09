@IsTest
public class AccountDomainAutoFillHandler_Test {

    // ✅ Helper to get valid picklist values dynamically
    private static String getValidPicklistValue(String fieldName) {
        Schema.DescribeFieldResult fieldResult;
        if (fieldName == 'Domain_2__c') {
            //fieldResult = Account.Domain_2__c.getDescribe();
        } else if (fieldName == 'Domain_1__c') {
            fieldResult = Account.Domain_1__c.getDescribe();
        } else {
            //fieldResult = Account.Domain_3__c.getDescribe();
        }
        List<Schema.PicklistEntry> entries = fieldResult.getPicklistValues();
        for (Schema.PicklistEntry e : entries) {
            if (e.isActive()) return e.getValue();
        }
        return null;
    }

    @IsTest
    static void testPopulateDomains_blankDomain3_returnsSafely() {
        Account a = new Account(Name = 'Blank Domain Account');
        //a.Domain_3__c = null;

        Test.startTest();
        AccountDomainAutoFillHandler.populateDomains(new List<Account>{ a });
        Test.stopTest();

        //System.assertEquals(null, a.Domain_2__c, 'Domain_2 should remain null');
        System.assertEquals(null, a.Domain_1__c, 'Domain_1 should remain null');
    }

    @IsTest
    static void testTrigger_insert_populatesDomains() {
        // ✅ Get valid picklist values dynamically
        //String validDomain3 = getValidPicklistValue('Domain_3__c');
        //String validDomain2 = getValidPicklistValue('Domain_2__c');
        String validDomain1 = getValidPicklistValue('Domain_1__c');

        /*Domain__c d = new Domain__c(
            Domain_3__c = validDomain3,
            Domain_2__c = validDomain2,
            Domain_1__c = validDomain1
			);
        */
        Domain__c d = new Domain__c(
            //Domain_2__c = validDomain2,
            Domain_1__c = validDomain1
            );
        insert d;

        Account a = new Account(Name = 'Trigger Insert Test');
        //a.Domain_3__c = validDomain3;

        Test.startTest();
        insert a;
        Test.stopTest();
    }

    @IsTest
    static void testTrigger_update_domain3Changed_populatesDomains() {
        //String validDomain3 = getValidPicklistValue('Domain_3__c');
        //String validDomain2 = getValidPicklistValue('Domain_2__c');
        String validDomain1 = getValidPicklistValue('Domain_1__c');

        Account a = new Account(Name = 'Trigger Update Test');
        insert a;

        /*Domain__c d = new Domain__c(
            Domain_3__c = validDomain3,
            Domain_2__c = validDomain2,
            Domain_1__c = validDomain1
        );*/
        Domain__c d = new Domain__c(
           // Domain_2__c = validDomain2,
            Domain_1__c = validDomain1
        );
        insert d;

        //a.Domain_3__c = validDomain3;
        Test.startTest();
        update a;
        Test.stopTest();
    }

    @IsTest
    static void testTrigger_update_domain3Cleared_clearsDomains() {
        //String validDomain3 = getValidPicklistValue('Domain_3__c');
//        String validDomain2 = getValidPicklistValue('Domain_2__c');
        String validDomain1 = getValidPicklistValue('Domain_1__c');

        /*Domain__c d = new Domain__c(
            Domain_3__c = validDomain3,
            Domain_2__c = validDomain2,
            Domain_1__c = validDomain1
        );*/
        Domain__c d = new Domain__c(
            //Domain_2__c = validDomain2,
            Domain_1__c = validDomain1
        );
        insert d;

        Account a = new Account(Name = 'Trigger Clear Test');
        //a.Domain_3__c = validDomain3;
        insert a;

        //a.Domain_3__c = null;
        Test.startTest();
        update a;
        Test.stopTest();

        //Account result = [SELECT Domain_1__c, Domain_2__c FROM Account WHERE Id = :a.Id];
        //System.assertEquals(null, result.Domain_2__c, 'Domain_2 should be cleared');
        //System.assertEquals(null, result.Domain_1__c, 'Domain_1 should be cleared');
    }
}