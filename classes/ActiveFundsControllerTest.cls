@isTest
private class ActiveFundsControllerTest {

    private static ContactPointAddress makeCPA(Id fundId, String countryName, String countryCode) {
        ContactPointAddress cpa = new ContactPointAddress();
        cpa.Name            = countryName;
        cpa.Active_Funds__c = fundId;
        cpa.Country         = countryName;
        cpa.CountryCode     = countryCode;
        return cpa;
    }

    @TestSetup
    static void setupTestData() {

        List<Investment_Thesis__c> thesisList = new List<Investment_Thesis__c>();
        for (Integer i = 0; i < 3; i++) {
            thesisList.add(new Investment_Thesis__c(
                Name = 'Test Thesis ' + i,
                Climate_Tech_Domain_3__c='Clean Power Generation',
                Startup_Lifecycle_Stage__c ='Ideation'
            ));
        }
        insert thesisList;

        List<Active_Funds__c> fundsList = new List<Active_Funds__c>();
        for (Integer i = 0; i < 3; i++) {
            fundsList.add(new Active_Funds__c(
                Investment_Thesis__c = thesisList[i].Id,
                Fund_Description__c  = 'Test Fund ' + i,
                Startup_Lifecycle_Stage__c = 'Ideation',
                Deal_Type__c = 'Equity and debt',
                Preferred_Deal_Size__c = '100000',
                Focus_of_fund_Domain_3__c = 'Clean Power Generation',
                Requirements_list__c = 'Requirements'
            ));
        }
        insert fundsList;

        List<ContactPointAddress> cpaList = new List<ContactPointAddress>();
        for (Active_Funds__c f : fundsList) {
            cpaList.add(makeCPA(f.Id, 'India', 'IN'));
            cpaList.add(makeCPA(f.Id, 'Algeria', 'DZ'));
        }
        insert cpaList;
    }


    @isTest
    static void testGetActiveFund_Success() {

        List<Investment_Thesis__c> thesisList =
            [SELECT Id FROM Investment_Thesis__c LIMIT 3];

        List<Id> thesisIds = new List<Id>();
        for (Investment_Thesis__c t : thesisList) {
            thesisIds.add(t.Id);
        }

        Test.startTest();
        ActiveFundsController.ResponseWrapper response =
            ActiveFundsController.getActiveFund(thesisIds);
        Test.stopTest();

        System.assertEquals(true, response.success);

        List<ActiveFundsController.ActiveFundsWrapper> results =
            (List<ActiveFundsController.ActiveFundsWrapper>) response.data;

        System.assertEquals(3, results.size());
    }
    @isTest
    static void testGetActiveFund_NoCountries() {

        Investment_Thesis__c thesis =
            [SELECT Id FROM Investment_Thesis__c LIMIT 1];

        Active_Funds__c fund = new Active_Funds__c(
            Investment_Thesis__c = thesis.Id,
            Fund_Description__c = 'No Country Fund',
            Startup_Lifecycle_Stage__c = 'Ideation',
            Deal_Type__c = 'Equity and debt',
            Preferred_Deal_Size__c = '5000',
            Focus_of_fund_Domain_3__c = 'Clean Power Generation',
            Requirements_list__c = 'Test',
            Inviting_other_investors__c = false
        );
        insert fund;

        Test.startTest();
        ActiveFundsController.ResponseWrapper response =
            ActiveFundsController.getActiveFund(
                new List<Id>{ thesis.Id }
            );
        Test.stopTest();

        List<ActiveFundsController.ActiveFundsWrapper> results =
            (List<ActiveFundsController.ActiveFundsWrapper>) response.data;

        System.assertNotEquals(null, results);
    }
    @isTest
    static void testGetDealType() {

        Test.startTest();
        ActiveFundsController.ResponseWrapper response =
            ActiveFundsController.getDealType();
        Test.stopTest();

        System.assertEquals(true, response.success);

        List<String> dealTypes =
            (List<String>) response.data;

        System.assertNotEquals(null, dealTypes);
    }
    
    
    @isTest
	static void testGetActiveFund_EmptyList() {

    Test.startTest();
    ActiveFundsController.ResponseWrapper response =
        ActiveFundsController.getActiveFund(new List<Id>());
    Test.stopTest();

    System.assertEquals(true, response.success);
    System.assertEquals(null, response.data, 'data should be null when no funds found');
    System.assertEquals('No funds found', response.message);
}
    @isTest
	static void testSaveActiveFund_UpdateExisting() {

    Active_Funds__c existingFund = [
        SELECT Id,
               Investment_Thesis__c,
               Focus_of_fund_Domain_3__c,
               Requirements_list__c,
               Startup_Lifecycle_Stage__c,
               Preferred_Deal_Size__c,
               Deal_Type__c,
               Inviting_other_investors__c
               
        FROM Active_Funds__c
        LIMIT 1
    ];

    ActiveFundsController.ActiveFundsWrapper wrapper =
        new ActiveFundsController.ActiveFundsWrapper();

    wrapper.id = existingFund.Id;                 
    wrapper.parentId = existingFund.Investment_Thesis__c;

    wrapper.fundDescription = 'Updated Fund Desc';

    wrapper.requirements = existingFund.Requirements_list__c;
    wrapper.startupLifecycle = existingFund.Startup_Lifecycle_Stage__c;
    wrapper.preferredDealSize = existingFund.Preferred_Deal_Size__c;
    wrapper.dealType = existingFund.Deal_Type__c;

    wrapper.invitingOtherInvestors = existingFund.Inviting_other_investors__c;

    wrapper.fundFocus = new List<String>{
        existingFund.Focus_of_fund_Domain_3__c
    };

    wrapper.investmentCountries = new List<String>{ 'IN', 'DZ' };

    Test.startTest();
    ActiveFundsController.ResponseWrapper response =
        ActiveFundsController.saveActiveFund(wrapper);
    Test.stopTest();

    System.assertEquals(true, response.success, response.message);

    Active_Funds__c afterFund = [
        SELECT Fund_Description__c
        FROM Active_Funds__c
        WHERE Id = :existingFund.Id
    ];

    System.assertEquals('Updated Fund Desc', afterFund.Fund_Description__c);
}
    @isTest
	static void testSaveActiveFund_Countries_InsertAndDeleteCovered() {

    Active_Funds__c f = [
        SELECT Id, Investment_Thesis__c,
               Focus_of_fund_Domain_3__c,
               Requirements_list__c,
               Startup_Lifecycle_Stage__c,
               Preferred_Deal_Size__c,
               Deal_Type__c
        FROM Active_Funds__c
        LIMIT 1
    ];

    ActiveFundsController.ActiveFundsWrapper w = new ActiveFundsController.ActiveFundsWrapper();
    w.id = f.Id;
    w.parentId = f.Investment_Thesis__c;

    w.requirements = f.Requirements_list__c;
    w.startupLifecycle = f.Startup_Lifecycle_Stage__c;
    w.preferredDealSize = f.Preferred_Deal_Size__c;
    w.dealType = f.Deal_Type__c;

    w.fundDescription = 'Coverage update';
    w.fundFocus = new List<String>{ f.Focus_of_fund_Domain_3__c };

    w.invitingOtherInvestors = true;

    w.investmentCountries = new List<String>{ 'IN', 'US' };

    Test.startTest();
    ActiveFundsController.ResponseWrapper resp = ActiveFundsController.saveActiveFund(w);
    Test.stopTest();

    System.assertEquals(true, resp.success, resp.message);

    Set<String> codesAfter = new Set<String>();
    for (ContactPointAddress cpa : [
        SELECT CountryCode
        FROM ContactPointAddress
        WHERE Active_Funds__c = :f.Id
    ]) {
        if (String.isNotBlank(cpa.CountryCode)) codesAfter.add(cpa.CountryCode.trim());
    }
    System.assert(codesAfter.contains('IN'));
    System.assert(codesAfter.contains('US'));
    System.assert(!codesAfter.contains('DZ'));
}
    
    
}