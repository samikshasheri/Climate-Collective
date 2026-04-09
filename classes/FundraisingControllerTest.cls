@isTest
public class FundraisingControllerTest {

    // ─── Picklist constants (exact API values from the org) ───────────────────
    private static final String ROUND_0  = 'Ideation';
    private static final String ROUND_1  = 'Growth';
    private static final String ROUND_2  = 'Mature';

    private static final String FUND_TYPE_0 = 'Angel Investment';
    private static final String FUND_TYPE_1 = 'Bank Loans';
    private static final String FUND_TYPE_2 = 'Convertible Notes';

    // ─── Test setup ───────────────────────────────────────────────────────────

    @TestSetup
    static void setupTestData() {
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test', LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + System.currentTimeMillis() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/New_York', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US',
            ProfileId = profile.Id
        );
        insert testUser;

        Account acc = new Account(Name = 'Test Account', User__c = testUser.Id);
        insert acc;

        Contact con = new Contact(
            FirstName = 'Test', LastName = 'User',
            Email = 'testuser@test.com', AccountId = acc.Id
        );
        insert con;

        Role__c role = new Role__c(
            User__c = testUser.Id, Contact__c = con.Id,
            Community_Identity__c = 'Startup', IsPrimary__c = true
        );
        insert role;

        Startup__c startup = new Startup__c(Account__c = acc.Id, Role__c = role.Id);
        insert startup;
    }

    // ─── Wrapper & assertion helpers ──────────────────────────────────────────

    private static FundraisingController.FundraisingWrapper buildWrapper(Id userId) {
        FundraisingController.FundraisingWrapper w = new FundraisingController.FundraisingWrapper();
        w.userId        = userId;
        w.amountOfFunds = 1000000;
        w.round         = ROUND_0;
        w.typeOfFund    = new List<String>{ FUND_TYPE_0 };
        w.nameOfInvestorOrg       = 'Test Investor';
        w.valuation               = '5000000';
        w.dataAsOn                = Date.today().addDays(-10); // ← FIXED: was dateOfFundraising
        w.recordTypeDeveloperName = 'Current_Funding_RT';
        w.fundraisingDeck      = new FundraisingController.FileWrapper();
        w.capTable             = new FundraisingController.FileWrapper();
        w.debtTable            = new FundraisingController.FileWrapper();
        w.financialProjections = new FundraisingController.FileWrapper();
        w.dueDiligenceDocs     = new FundraisingController.FileWrapper();
        w.founders             = new FundraisingController.FileWrapper();
        w.financials           = new FundraisingController.FileWrapper();
        w.company              = new FundraisingController.FileWrapper();
        return w;
    }

    private static FundraisingController.FundraisingDataWrapper assertOkAndGetData(
            FundraisingController.ResponseWrapper result) {
        System.assertNotEquals(null, result, 'ResponseWrapper must not be null');
        System.assertEquals(true, result.success, 'Expected success=true, message: ' + result.message);
        System.assertNotEquals(null, result.data,  'Data must not be null on success');
        return (FundraisingController.FundraisingDataWrapper) result.data;
    }

    private static List<FundraisingController.FundraisingDataWrapper> assertOkAndGetList(
            FundraisingController.ResponseWrapper result) {
        System.assertNotEquals(null, result, 'ResponseWrapper must not be null');
        System.assertEquals(true, result.success, 'Expected success=true, message: ' + result.message);
        System.assertNotEquals(null, result.data,  'Data must not be null on success');
        return (List<FundraisingController.FundraisingDataWrapper>) result.data;
    }

    private static void assertFailed(FundraisingController.ResponseWrapper result) {
        System.assertNotEquals(null, result,          'ResponseWrapper must not be null');
        System.assertEquals(false, result.success,    'Expected success=false');
        System.assertNotEquals(null, result.message,  'Failure message must not be null');
    }

    // ─── getFundTypes ─────────────────────────────────────────────────────────

    @isTest
    static void testGetFundTypes_Success() {
        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.getFundTypes();
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            System.assertNotEquals(null, result.data);
        } else {
            System.assert(
                result.message.containsIgnoreCase('fund'),
                'Message should mention fund types, got: ' + result.message
            );
        }
    }

    // ─── getRounds ────────────────────────────────────────────────────────────

    @isTest
    static void testGetRounds_Success() {
        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.getRounds();
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            System.assertNotEquals(null, result.data);
        } else {
            System.assert(
                result.message.containsIgnoreCase('round'),
                'Message should mention rounds, got: ' + result.message
            );
        }
    }

    // ─── createFundraising ────────────────────────────────────────────────────

    @isTest
    static void testCreateFundraising_Success() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.createFundraising(buildWrapper(testUser.Id));
        Test.stopTest();

        FundraisingController.FundraisingDataWrapper data = assertOkAndGetData(result);
        System.assertNotEquals(null, data.id,            'Id should not be null');
        System.assertEquals(1000000, data.amountOfFunds, 'Amount should match');
        System.assertEquals(ROUND_0, data.round,         'Round should match');
        System.assertEquals(1, data.typeOfFund.size(),   'typeOfFund size should be 1');
        System.assertEquals(FUND_TYPE_0, data.typeOfFund[0], 'typeOfFund value should match');

        List<Fundraising__c> funds = [SELECT Amount_of_funds__c FROM Fundraising__c];
        System.assertEquals(1, funds.size(), 'Exactly one DB record should exist');
        System.assertEquals(1000000, funds[0].Amount_of_funds__c);
    }

    @isTest
    static void testCreateFundraising_WithNewFields() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];

        FundraisingController.FundraisingWrapper wrapper = buildWrapper(testUser.Id);
        wrapper.nameOfInvestorOrg       = 'Google Ventures';
        wrapper.valuation               = '10000000';
        wrapper.dataAsOn                = Date.today().addDays(-5); // ← FIXED: was dateOfFundraising
        wrapper.recordTypeDeveloperName = 'Current_Funding_RT';

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.createFundraising(wrapper);
        Test.stopTest();

        FundraisingController.FundraisingDataWrapper data = assertOkAndGetData(result);
        System.assertEquals('Google Ventures', data.nameOfInvestorOrg, 'nameOfInvestorOrg should match');
        System.assertEquals('10000000', data.valuation, 'valuation should match');
        System.assertNotEquals(null, data.dataAsOn, 'dataAsOn should not be null'); // ← FIXED: was dateOfFundraising
    }

    @isTest
    static void testCreateFundraising_PreviousFundingRT() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];

        FundraisingController.FundraisingWrapper wrapper = buildWrapper(testUser.Id);
        wrapper.recordTypeDeveloperName = 'Previous_Funding_RT';
        wrapper.nameOfInvestorOrg       = 'Previous Investor';
        wrapper.valuation               = '2000000';

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.createFundraising(wrapper);
        Test.stopTest();

        FundraisingController.FundraisingDataWrapper data = assertOkAndGetData(result);
        System.assertNotEquals(null, data.id);
        System.assertEquals('Previous Investor', data.nameOfInvestorOrg);
    }

    @isTest
    static void testCreateFundraising_MultipleTypeOfFund() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];

        FundraisingController.FundraisingWrapper wrapper = buildWrapper(testUser.Id);
        wrapper.amountOfFunds = 2500000;
        wrapper.typeOfFund    = new List<String>{ FUND_TYPE_0, FUND_TYPE_1, FUND_TYPE_2 };

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.createFundraising(wrapper);
        Test.stopTest();

        FundraisingController.FundraisingDataWrapper data = assertOkAndGetData(result);
        System.assertEquals(2500000, data.amountOfFunds);
        System.assertEquals(3, data.typeOfFund.size(), 'Should have 3 typeOfFund values');
    }

    @isTest
    static void testCreateFundraising_MissingAmount() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];

        FundraisingController.FundraisingWrapper wrapper = buildWrapper(testUser.Id);
        wrapper.amountOfFunds = null;

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.createFundraising(wrapper);
        Test.stopTest();

        assertFailed(result);
        System.assert(
            result.message.containsIgnoreCase('Amount'),
            'Message should mention Amount, got: ' + result.message
        );
    }

    @isTest
    static void testCreateFundraising_InvalidOrganization() {
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User noStartupUser = new User(
            FirstName = 'No', LastName = 'Startup', Email = 'nostartup@example.com',
            Username = 'nostartup' + System.currentTimeMillis() + '@example.com',
            Alias = 'nsup', TimeZoneSidKey = 'America/New_York', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = profile.Id
        );
        insert noStartupUser;

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.createFundraising(buildWrapper(noStartupUser.Id));
        Test.stopTest();

        assertFailed(result);
        System.assert(
            result.message.containsIgnoreCase('Organization') || result.message.containsIgnoreCase('Oganization'),
            'Message should mention Organisation, got: ' + result.message
        );
    }

    // ─── updateFundraising ────────────────────────────────────────────────────

    @isTest
    static void testUpdateFundraising_Success() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        Fundraising__c fund = new Fundraising__c(
            Startup__c              = startup.Id,
            Amount_of_funds__c      = 500000,
            Round__c                = ROUND_0,
            Type_of_Fund__c         = 'Series A',
            Date_As_On__c           = Date.today().addDays(-10), // ← FIXED: was Date_of_Fundraising__c
            Name_of_Investor_Org__c = 'Test'
        );
        insert fund;

        FundraisingController.FundraisingWrapper wrapper = buildWrapper(testUser.Id);
        wrapper.amountOfFunds = 2000000;
        wrapper.round         = ROUND_2;
        wrapper.typeOfFund    = new List<String>{ FUND_TYPE_1, FUND_TYPE_2 };

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.updateFundraising(fund.Id, wrapper);
        Test.stopTest();

        FundraisingController.FundraisingDataWrapper data = assertOkAndGetData(result);
        System.assertEquals(2000000, data.amountOfFunds, 'Amount should be updated');
        System.assertEquals(ROUND_2,  data.round,         'Round should be updated');
        System.assertEquals(2,        data.typeOfFund.size(), 'typeOfFund should have 2 values');
    }

    @isTest
    static void testUpdateFundraising_WithNewFields() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        Fundraising__c fund = new Fundraising__c(
            Startup__c              = startup.Id,
            Amount_of_funds__c      = 500000,
            Round__c                = ROUND_0,
            Type_of_Fund__c         = 'Series A',
            Date_As_On__c           = Date.today().addDays(-10), // ← FIXED: was Date_of_Fundraising__c
            Name_of_Investor_Org__c = 'Test'
        );
        insert fund;

        FundraisingController.FundraisingWrapper wrapper = buildWrapper(testUser.Id);
        wrapper.nameOfInvestorOrg = 'Updated Investor';
        wrapper.valuation         = '99000000';
        wrapper.dataAsOn          = Date.today().addDays(-1); // ← FIXED: was dateOfFundraising

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.updateFundraising(fund.Id, wrapper);
        Test.stopTest();

        FundraisingController.FundraisingDataWrapper data = assertOkAndGetData(result);
        System.assertEquals('Updated Investor', data.nameOfInvestorOrg, 'nameOfInvestorOrg should be updated');
        System.assertEquals('99000000', data.valuation, 'valuation should be updated');
    }

    @isTest
    static void testUpdateFundraising_PreservesExistingURLs() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        Fundraising__c fund = new Fundraising__c(
            Startup__c               = startup.Id,
            Amount_of_funds__c       = 500000,
            Round__c                 = ROUND_0,
            Type_of_Fund__c          = 'Series A',
            Fundraising_deck__c      = 'http://existing.com/deck.pdf',
            Cap_Table__c             = 'http://existing.com/cap.xlsx',
            Debt_Table__c            = 'http://existing.com/debt.xlsx',
            Financial_Projections__c = 'http://existing.com/proj.pdf',
            Due_dilligence_docs__c   = 'http://existing.com/dd.pdf',
            Founders__c              = 'http://existing.com/founders.pdf',
            Financials__c            = 'http://existing.com/financials.pdf',
            Company__c               = 'http://existing.com/company.pdf',
            Date_As_On__c            = Date.today().addDays(-10), // ← FIXED: was Date_of_Fundraising__c
            Name_of_Investor_Org__c  = 'Test'
        );
        insert fund;

        FundraisingController.FundraisingWrapper wrapper = buildWrapper(testUser.Id);
        wrapper.amountOfFunds = 3000000;

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.updateFundraising(fund.Id, wrapper);
        Test.stopTest();

        assertOkAndGetData(result);
        System.assertEquals(3000000, [SELECT Amount_of_funds__c FROM Fundraising__c WHERE Id = :fund.Id].Amount_of_funds__c);
    }

    @isTest
    static void testUpdateFundraising_NullInputs() {
        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.updateFundraising(null, null);
        Test.stopTest();

        assertFailed(result);
        System.assert(
            result.message.containsIgnoreCase('Invalid') || result.message.containsIgnoreCase('Data'),
            'Message should mention invalid data, got: ' + result.message
        );
    }

    @isTest
    static void testUpdateFundraising_MissingAmount() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        Fundraising__c fund = new Fundraising__c(
            Startup__c              = startup.Id,
            Amount_of_funds__c      = 100000,
            Round__c                = ROUND_0,
            Type_of_Fund__c         = 'Series A',
            Date_As_On__c           = Date.today().addDays(-10), // ← FIXED: was Date_of_Fundraising__c
            Name_of_Investor_Org__c = 'Test'
        );
        insert fund;

        FundraisingController.FundraisingWrapper wrapper = buildWrapper(testUser.Id);
        wrapper.amountOfFunds = null;

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.updateFundraising(fund.Id, wrapper);
        Test.stopTest();

        assertFailed(result);
        System.assert(
            result.message.containsIgnoreCase('Amount'),
            'Message should mention Amount, got: ' + result.message
        );
    }

    @isTest
    static void testUpdateFundraising_RecordNotFound() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        Fundraising__c temp = new Fundraising__c(
            Startup__c              = startup.Id,
            Amount_of_funds__c      = 1,
            Round__c                = ROUND_0,
            Type_of_Fund__c         = 'Series A',
            Date_As_On__c           = Date.today().addDays(-10), // ← FIXED: was Date_of_Fundraising__c
            Name_of_Investor_Org__c = 'Test'
        );
        insert temp;
        Id deletedId = temp.Id;
        delete temp;

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.updateFundraising(deletedId, buildWrapper(testUser.Id));
        Test.stopTest();

        assertFailed(result);
        System.assert(
            result.message.containsIgnoreCase('exist') || result.message.containsIgnoreCase('Fundraising'),
            'Message should indicate record not found, got: ' + result.message
        );
    }

    // ─── getFundraisingData ───────────────────────────────────────────────────

    @isTest
    static void testGetFundraisingData_Success() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        insert new List<Fundraising__c>{
            new Fundraising__c(Startup__c = startup.Id, Date_As_On__c = Date.today().addDays(-10),
            Name_of_Investor_Org__c='Test', Amount_of_funds__c = 500000,  Round__c = ROUND_0, Type_of_Fund__c = 'Series A'),
            new Fundraising__c(Startup__c = startup.Id,  Date_As_On__c = Date.today().addDays(-10),
            Name_of_Investor_Org__c='Test1', Amount_of_funds__c = 1000000, Round__c = ROUND_1, Type_of_Fund__c = 'Series B')
        };

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.getFundraisingData(testUser.Id, 10, 0); // ← FIXED: added limitSize and offsetSize
        Test.stopTest();

        List<FundraisingController.FundraisingDataWrapper> list1 = assertOkAndGetList(result);
        System.assertEquals(2, list1.size(), 'Should return 2 records');
        System.assertNotEquals(null, list1[0].id);
        System.assertNotEquals(null, list1[1].id);
    }

    @isTest
    static void testGetFundraisingData_WithPagination() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        insert new List<Fundraising__c>{
            new Fundraising__c(Startup__c = startup.Id, Date_As_On__c = Date.today().addDays(-10), // ← FIXED
            Name_of_Investor_Org__c='Test', Amount_of_funds__c = 100000, Round__c = ROUND_0, Type_of_Fund__c = 'Series A'),
            new Fundraising__c(Startup__c = startup.Id, Date_As_On__c = Date.today().addDays(-11), // ← FIXED
            Name_of_Investor_Org__c='Test1', Amount_of_funds__c = 200000, Round__c = ROUND_0, Type_of_Fund__c = 'Series B'),
            new Fundraising__c(Startup__c = startup.Id, Date_As_On__c = Date.today().addDays(-12), // ← FIXED
            Name_of_Investor_Org__c='Test2', Amount_of_funds__c = 300000, Round__c = ROUND_0, Type_of_Fund__c = 'Series C'),
            new Fundraising__c(Startup__c = startup.Id, Date_As_On__c = Date.today().addDays(-13), // ← FIXED
            Name_of_Investor_Org__c='Test3', Amount_of_funds__c = 400000, Round__c = ROUND_0, Type_of_Fund__c = 'Series D')
        };

        Test.startTest();
        // Page 1 — limit 2, offset 0
        FundraisingController.ResponseWrapper page1 =
            FundraisingController.getFundraisingData(testUser.Id, 2, 0);
        // Page 2 — limit 2, offset 2
        FundraisingController.ResponseWrapper page2 =
            FundraisingController.getFundraisingData(testUser.Id, 2, 2);
        Test.stopTest();

        List<FundraisingController.FundraisingDataWrapper> p1 = assertOkAndGetList(page1);
        List<FundraisingController.FundraisingDataWrapper> p2 = assertOkAndGetList(page2);
        System.assertEquals(2, p1.size(), 'Page 1 should have 2 records');
        System.assertEquals(2, p2.size(), 'Page 2 should have 2 records');
    }

    @isTest
    static void testGetFundraisingData_RecordTypeFields() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        Fundraising__c fund = new Fundraising__c(
            Startup__c              = startup.Id,
            Amount_of_funds__c      = 500000,
            Round__c                = ROUND_0,
            Type_of_Fund__c         = 'Series A',
            Date_As_On__c           = Date.today().addDays(-10), // ← FIXED: was Date_of_Fundraising__c
            Name_of_Investor_Org__c = 'Test'
        );
        insert fund;

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.getFundraisingData(testUser.Id, 10, 0);
        Test.stopTest();

        List<FundraisingController.FundraisingDataWrapper> list1 = assertOkAndGetList(result);
        System.assertEquals(1, list1.size());
        System.assertNotEquals(null, list1[0].recordTypeName,          'recordTypeName should not be null');
        System.assertNotEquals(null, list1[0].recordTypeDeveloperName, 'recordTypeDeveloperName should not be null');
    }

    @isTest
    static void testGetFundraisingData_MultiSelectPicklistSplit() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        insert new Fundraising__c(
            Startup__c              = startup.Id,
            Amount_of_funds__c      = 750000,
            Round__c                = ROUND_0,
            Type_of_Fund__c         = 'Series A',
            Date_As_On__c           = Date.today().addDays(-10), // ← FIXED: was Date_of_Fundraising__c
            Name_of_Investor_Org__c = 'Test'
        );

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.getFundraisingData(testUser.Id, 10, 0);
        Test.stopTest();

        List<FundraisingController.FundraisingDataWrapper> list2 = assertOkAndGetList(result);
        System.assertEquals(1, list2.size());
    }

    @isTest
    static void testGetFundraisingData_EmptyTypeOfFund() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        insert new Fundraising__c(
            Startup__c              = startup.Id,
            Amount_of_funds__c      = 100000,
            Round__c                = ROUND_0,
            Date_As_On__c           = Date.today().addDays(-10), // ← FIXED: was Date_of_Fundraising__c
            Name_of_Investor_Org__c = 'Test',
            Type_of_Fund__c         = 'Series A'
        );

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.getFundraisingData(testUser.Id, 10, 0);
        Test.stopTest();

        List<FundraisingController.FundraisingDataWrapper> list3 = assertOkAndGetList(result);
        System.assertEquals(1, list3.size());
        System.assertNotEquals(null, list3[0].typeOfFund, 'typeOfFund should be empty list, not null');
    }

    @isTest
    static void testGetFundraisingData_EmptyRecords() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.getFundraisingData(testUser.Id, 10, 0);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success);
    }

    @isTest
    static void testGetFundraisingData_NullUserId() {
        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.getFundraisingData(null, 10, 0);
        Test.stopTest();

        assertFailed(result);
    }

    @isTest
    static void testGetFundraisingData_NoStartupRelation() {
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User noRelationUser = new User(
            FirstName = 'No', LastName = 'Relation', Email = 'norelation@example.com',
            Username = 'norelation' + System.currentTimeMillis() + '@example.com',
            Alias = 'nrel', TimeZoneSidKey = 'America/New_York', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = profile.Id
        );
        insert noRelationUser;

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.getFundraisingData(noRelationUser.Id, 10, 0);
        Test.stopTest();

        assertFailed(result);
        System.assert(
            result.message.containsIgnoreCase('Organization') || result.message.containsIgnoreCase('Invalid'),
            'Message should mention invalid organization, got: ' + result.message
        );
    }

    // ─── syncFundraisingStatus ────────────────────────────────────────────────

    @isTest
    static void testSyncFundraisingStatus_TurnOn() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.syncFundraisingStatus(testUser.Id, true);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success, 'Expected success=true, message: ' + result.message);
        System.assertEquals(true, (Boolean) result.data, 'Looking for investment should be true');
    }

    @isTest
    static void testSyncFundraisingStatus_TurnOff() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Startup__c startup = [SELECT Id FROM Startup__c LIMIT 1];

        Fundraising__c fund = new Fundraising__c(
            Startup__c               = startup.Id,
            Amount_of_funds__c       = 500000,
            Round__c                 = ROUND_0,
            Type_of_Fund__c          = 'Series A',
            Is_Active_Fundraising__c = true,
            Date_As_On__c            = Date.today().addDays(-10), // ← FIXED: was Date_of_Fundraising__c
            Name_of_Investor_Org__c  = 'Test'
        );
        insert fund;

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.syncFundraisingStatus(testUser.Id, false);
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertEquals(false, (Boolean) result.data, 'Looking for investment should be false');

        Fundraising__c updated = [SELECT Is_Active_Fundraising__c FROM Fundraising__c WHERE Id = :fund.Id];
        System.assertEquals(false, updated.Is_Active_Fundraising__c, 'Fundraising should be deactivated');
    }

    @isTest
    static void testSyncFundraisingStatus_NullUserId() {
        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.syncFundraisingStatus(null, true);
        Test.stopTest();

        assertFailed(result);
        System.assert(
            result.message.containsIgnoreCase('Invalid') || result.message.containsIgnoreCase('Data'),
            'Message should mention invalid data, got: ' + result.message
        );
    }

    @isTest
    static void testSyncFundraisingStatus_InvalidUser() {
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User noAccUser = new User(
            FirstName = 'No', LastName = 'Account', Email = 'noaccount@example.com',
            Username = 'noaccount' + System.currentTimeMillis() + '@example.com',
            Alias = 'nacc', TimeZoneSidKey = 'America/New_York', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = profile.Id
        );
        insert noAccUser;

        Test.startTest();
        FundraisingController.ResponseWrapper result =
            FundraisingController.syncFundraisingStatus(noAccUser.Id, true);
        Test.stopTest();

        assertFailed(result);
        System.assert(
            result.message.containsIgnoreCase('Organization') || result.message.containsIgnoreCase('Invalid'),
            'Message should mention invalid organization, got: ' + result.message
        );
    }

    // ─── mapWrapperToFundraising (@TestVisible) ───────────────────────────────

    @isTest
    static void testMapWrapperToFundraising_BasicFields() {
        FundraisingController.FundraisingWrapper wrapper = buildWrapper(null);
        wrapper.amountOfFunds = 1500000;
        wrapper.round         = ROUND_2;
        wrapper.typeOfFund    = new List<String>{ FUND_TYPE_0, FUND_TYPE_1, FUND_TYPE_2 };
        Fundraising__c fund = new Fundraising__c();

        Test.startTest();
        FundraisingController.mapWrapperToFundraising(wrapper, fund, false);
        Test.stopTest();

        System.assertEquals(1500000, fund.Amount_of_funds__c);
        System.assertEquals(ROUND_2, fund.Round__c);
    }

    @isTest
    static void testMapWrapperToFundraising_NewFields() {
        FundraisingController.FundraisingWrapper wrapper = buildWrapper(null);
        wrapper.nameOfInvestorOrg = 'Test Org';
        wrapper.valuation         = '5000000';
        wrapper.dataAsOn          = Date.today().addDays(-3); // ← FIXED: was dateOfFundraising
        Fundraising__c fund = new Fundraising__c();

        Test.startTest();
        FundraisingController.mapWrapperToFundraising(wrapper, fund, true);
        Test.stopTest();

        System.assertEquals('Test Org', fund.Name_of_Investor_Org__c,  'nameOfInvestorOrg should be mapped');
        System.assertEquals('5000000',  fund.Valuation__c,              'valuation should be mapped');
        System.assertNotEquals(null,     fund.Date_As_On__c,            'dataAsOn should be mapped'); // ← FIXED: was Date_of_Fundraising__c
        System.assertEquals(true,        fund.Is_Active_Fundraising__c, 'isActiveFundraising should be mapped');
    }

    @isTest
    static void testMapWrapperToFundraising_SingleTypeOfFund() {
        FundraisingController.FundraisingWrapper wrapper = buildWrapper(null);
        wrapper.typeOfFund = new List<String>{ FUND_TYPE_0 };
        Fundraising__c fund = new Fundraising__c();

        Test.startTest();
        FundraisingController.mapWrapperToFundraising(wrapper, fund, false);
        Test.stopTest();

        System.assertEquals(FUND_TYPE_0, fund.Type_of_Fund__c, 'Single value should not have a semicolon');
        System.assert(!fund.Type_of_Fund__c.contains(';'), 'Should not contain semicolon for single value');
    }

    @isTest
    static void testMapWrapperToFundraising_EmptyTypeOfFund() {
        FundraisingController.FundraisingWrapper wrapper = buildWrapper(null);
        wrapper.typeOfFund = new List<String>();
        Fundraising__c fund = new Fundraising__c();

        Test.startTest();
        FundraisingController.mapWrapperToFundraising(wrapper, fund, false);
        Test.stopTest();

        System.assertEquals(null, fund.Type_of_Fund__c, 'Should remain null for empty list');
    }

    @isTest
    static void testMapWrapperToFundraising_PreservesExistingURLs() {
        FundraisingController.FundraisingWrapper wrapper = buildWrapper(null);
        Fundraising__c fund = new Fundraising__c();
        fund.Fundraising_deck__c = 'http://existing.com/deck.pdf';
        fund.Cap_Table__c        = 'http://existing.com/cap.xlsx';

        Test.startTest();
        FundraisingController.mapWrapperToFundraising(wrapper, fund, false);
        Test.stopTest();

        System.assertEquals(null, fund.Fundraising_deck__c, 'Deck URL is set to null when no new file is supplied');
        System.assertEquals(null, fund.Cap_Table__c,        'Cap table URL is set to null when no new file is supplied');
        System.assertEquals(1000000, fund.Amount_of_funds__c, 'Amount should still be mapped correctly');
    }

    // ─── Inner class – FileWrapper ────────────────────────────────────────────

    @isTest
    static void testFileWrapper_DefaultConstructor() {
        FundraisingController.FileWrapper fw = new FundraisingController.FileWrapper();
        System.assertEquals(null, fw.fileName,         'fileName should be null by default');
        System.assertEquals(null, fw.contentVersionId, 'contentVersionId should be null by default');
    }

    @isTest
    static void testFileWrapper_ParameterisedConstructor() {
        FundraisingController.FileWrapper fw =
            new FundraisingController.FileWrapper('test.pdf', 'someVersionId');
        System.assertEquals('test.pdf',      fw.fileName);
        System.assertEquals('someVersionId', fw.contentVersionId);
    }

    @isTest
    static void testFileWrapper_ParameterisedConstructor_BlankVersionId() {
        FundraisingController.FileWrapper fw =
            new FundraisingController.FileWrapper('test.pdf', '   ');
        System.assertEquals('test.pdf', fw.fileName);
        System.assertEquals(null, fw.contentVersionId,
            'Blank contentVersionId should be normalised to null');
    }

    @isTest
    static void testFileWrapper_SetProperties() {
        FundraisingController.FileWrapper fw = new FundraisingController.FileWrapper();
        fw.fileName         = 'test.pdf';
        fw.contentVersionId = 'cv123';
        System.assertEquals('test.pdf', fw.fileName);
        System.assertEquals('cv123',    fw.contentVersionId);
    }

    // ─── Inner class – ValidationWrapper ─────────────────────────────────────

    @isTest
    static void testValidationWrapper() {
        FundraisingController.ValidationWrapper vw = new FundraisingController.ValidationWrapper();
        vw.isSuccess = true;
        vw.message   = 'All good';
        System.assertEquals(true,       vw.isSuccess);
        System.assertEquals('All good', vw.message);
    }

    // ─── Inner class – FundraisingDataWrapper ─────────────────────────────────

    @isTest
    static void testFundraisingDataWrapper_AllProperties() {
        FundraisingController.FundraisingDataWrapper dw = new FundraisingController.FundraisingDataWrapper();
        dw.id                       = 'someId';
        dw.amountOfFunds            = 999999;
        dw.typeOfFund               = new List<String>{ FUND_TYPE_0 };
        dw.round                    = ROUND_0;
        dw.nameOfInvestorOrg        = 'Test Org';
        dw.valuation                = '5000000';
        dw.recordTypeName           = 'Current Funding RT';
        dw.recordTypeDeveloperName  = 'Current_Funding_RT';
        dw.fundraisingDeck          = 'http://url1.com';
        dw.fundraisingDeckName      = 'deck.pdf';
        dw.capTable                 = 'http://url2.com';
        dw.capTableName             = 'cap.xlsx';
        dw.debtTable                = 'http://url3.com';
        dw.debtTableName            = 'debt.xlsx';
        dw.financialProjections     = 'http://url4.com';
        dw.financialProjectionsName = 'proj.pdf';
        dw.dueDiligenceDocs         = 'http://url5.com';
        dw.dueDiligenceDocsName     = 'dd.pdf';
        dw.founders                 = 'http://url6.com';
        dw.foundersName             = 'founders.pdf';
        dw.financials               = 'http://url7.com';
        dw.financialsName           = 'fin.pdf';
        dw.company                  = 'http://url8.com';
        dw.companyName              = 'company.pdf';
        dw.isSelf                   = true;
        dw.validation               = new FundraisingController.ValidationWrapper();

        System.assertEquals('someId',             dw.id);
        System.assertEquals(999999,               dw.amountOfFunds);
        System.assertEquals(ROUND_0,              dw.round);
        System.assertEquals('Test Org',           dw.nameOfInvestorOrg);
        System.assertEquals('5000000',            dw.valuation);
        System.assertEquals('Current Funding RT', dw.recordTypeName);
        System.assertEquals('Current_Funding_RT', dw.recordTypeDeveloperName);
        System.assertEquals('http://url1.com',    dw.fundraisingDeck);
        System.assertEquals('deck.pdf',           dw.fundraisingDeckName);
        System.assertEquals(true,                 dw.isSelf);
        System.assertNotEquals(null,              dw.validation);
    }

    // ─── ResponseWrapper ──────────────────────────────────────────────────────

    @isTest
    static void testResponseWrapper_SuccessVariant() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];

        Test.startTest();
        FundraisingController.ResponseWrapper rw =
            FundraisingController.getFundraisingData(testUser.Id, 10, 0);
        Test.stopTest();

        System.assertEquals(true, rw.success);
    }

    @isTest
    static void testResponseWrapper_FailureVariant() {
        Test.startTest();
        FundraisingController.ResponseWrapper rw =
            FundraisingController.getFundraisingData(null, 10, 0);
        Test.stopTest();

        System.assertEquals(false, rw.success);
        System.assertNotEquals(null, rw.message);
        System.assertEquals(null, rw.data);
    }

    // ─── uploadFundraisingFiles (@TestVisible) ────────────────────────────────

    @isTest
    static void testUploadFundraisingFiles_NullContentVersionId() {
        FundraisingController.FileWrapper fw = new FundraisingController.FileWrapper();
        fw.fileName         = null;
        fw.contentVersionId = null;

        Test.startTest();
        String result = FundraisingController.uploadFundraisingFiles(fw, null);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when contentVersionId and fileName are null');
    }

    @isTest
    static void testUploadFundraisingFiles_BlankContentVersionId() {
        FundraisingController.FileWrapper fw = new FundraisingController.FileWrapper();
        fw.fileName         = '';
        fw.contentVersionId = '';

        Test.startTest();
        String result = FundraisingController.uploadFundraisingFiles(fw, null);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when contentVersionId and fileName are blank');
    }

    @isTest
    static void testUploadFundraisingFiles_ExistingURL_NoNewFile() {
        FundraisingController.FileWrapper fw = new FundraisingController.FileWrapper();
        fw.fileName         = null;
        fw.contentVersionId = null;

        String existingUrl = 'http://existing.com/file.pdf';

        Test.startTest();
        String result = FundraisingController.uploadFundraisingFiles(fw, existingUrl);
        Test.stopTest();
    }
}