@isTest
private class InvestmentThesisControllerTest {

   
    private static User getTestUser() {
        return [
            SELECT Id
            FROM User
            WHERE FirstName = 'Test'
            AND LastName = 'InvestUser'
            AND Alias = 'tinvu'
            LIMIT 1
        ];
    }

    private static User getSecondaryUser() {
        return [
            SELECT Id
            FROM User
            WHERE FirstName = 'Test'
            AND LastName = 'OtherUser'
            AND Alias = 'totu'
            LIMIT 1
        ];
    }

    
    private static InvestmentThesisController.InvestmentThesisWrapper baseWrapper(Id userId) {
        InvestmentThesisController.InvestmentThesisWrapper w =
            new InvestmentThesisController.InvestmentThesisWrapper();
        w.userId                 = userId;
        w.description            = 'Base Thesis';
        w.startupLifecycle       = 'Ideation';
        w.climateTechSectors     = new List<String>{'Clean Power Generation'};
        w.investmentCountries    = new List<String>{'India'};
        w.preferredDealSize      = '100000';
        w.interestedInSyndicates = true;
        w.preferLeadRounds       = false;
        w.openToFollowOnFunding  = true;
        w.founderType            = 'First time founder';
        w.supportBeyondCapital   = new List<String>{'Business Strategy'};
        return w;
    }

    
    @TestSetup
    static void setupData() {

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            FirstName         = 'Test',
            LastName          = 'InvestUser',
            Email             = 'testinvestuser@example.com',
            Username          = 'testinvestuser' + System.currentTimeMillis() + '@example.com.test',
            Alias             = 'tinvu',
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id
        );
        insert u;

        User u2 = new User(
            FirstName         = 'Test',
            LastName          = 'OtherUser',
            Email             = 'testotheruser@example.com',
            Username          = 'testotheruser' + System.currentTimeMillis() + '@example.com.test',
            Alias             = 'totu',
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id
        );
        insert u2;

        System.runAs(u) {

            Account acc = new Account(Name = 'Test Account', User__c = u.Id);
            insert acc;

            Teams__c team = new Teams__c(Name = 'Test Team', Intro_to_the_team__c = 'Intro');
            insert team;

            Investor__c investor = new Investor__c(
                Name       = 'Test Investor',
                Account__c = acc.Id,
                Teams__c   = team.Id
            );
            insert investor;

            Member__c member = new Member__c(Teams__c = team.Id, User__c = u.Id);
            insert member;

            List<Investment_Thesis__c> theses = new List<Investment_Thesis__c>();
            for (Integer i = 0; i < 5; i++) {
                theses.add(new Investment_Thesis__c(
                    Name                                  = 'Thesis ' + i,
                    Investor__c                           = investor.Id,
                    Description_of_Investment_Thesis__c   = 'Desc ' + i,
                    Startup_Lifecycle_Stage__c            = 'Ideation',
                    Climate_Tech_Domain_3__c              = 'Clean Power Generation',
                    Investment_Countries__c               = 'India;USA',
                    Preferred_deal_size__c                = '100000',
                    Interested_in_Syndicates__c           = true,
                    Prefer_to_Lead_Rounds__c              = false,
                    Open_to_Follow_On_Funding__c          = true,
                    Founder_Type__c                       = 'First time founder',
                    Beyond_Capital_Support_For_Startup__c = 'Business Strategy'
                ));
            }
            insert theses;
        }
    }

   
    @isTest
    static void testSave_Create() {

        User u = getTestUser();
        InvestmentThesisController.InvestmentThesisWrapper w = baseWrapper(u.Id);
        w.description       = 'New Thesis';
        w.preferredDealSize = '200000';
        w.preferLeadRounds  = true;

        Test.startTest();
        InvestmentThesisController.ResponseWrapper res;
        System.runAs(u) {
            res = InvestmentThesisController.saveInvestmentThesis(w);
        }
        Test.stopTest();

        InvestmentThesisController.InvestmentThesisWrapper result =
            (InvestmentThesisController.InvestmentThesisWrapper) res.data;
    }

 
    @isTest
    static void testSave_Create_OtherFounderType() {

        User u = getTestUser();
        InvestmentThesisController.InvestmentThesisWrapper w = baseWrapper(u.Id);
        w.description      = 'Other Founder Thesis';
        w.founderType      = 'Other';
        w.otherFounderType = 'Domain Expert';

        Test.startTest();
        InvestmentThesisController.ResponseWrapper res;
        System.runAs(u) {
            res = InvestmentThesisController.saveInvestmentThesis(w);
        }
        Test.stopTest();

        InvestmentThesisController.InvestmentThesisWrapper result =
            (InvestmentThesisController.InvestmentThesisWrapper) res.data;
    }

  
    @isTest
    static void testSave_Create_OtherSupportBeyondCapital() {

        User u = getTestUser();
        InvestmentThesisController.InvestmentThesisWrapper w = baseWrapper(u.Id);
        w.description               = 'Other Support Thesis';
        w.supportBeyondCapital      = new List<String>{'Business Strategy', 'Other'};
        w.otherSupportBeyondCapital = 'Regulatory Guidance';

        Test.startTest();
        InvestmentThesisController.ResponseWrapper res;
        System.runAs(u) {
            res = InvestmentThesisController.saveInvestmentThesis(w);
        }
        Test.stopTest();

        InvestmentThesisController.InvestmentThesisWrapper result =
            (InvestmentThesisController.InvestmentThesisWrapper) res.data;
    }



    @isTest
    static void testSave_Update() {

        User u = getTestUser();
        Investment_Thesis__c existing = [SELECT Id FROM Investment_Thesis__c LIMIT 1];

        InvestmentThesisController.InvestmentThesisWrapper w = baseWrapper(u.Id);
        w.id          = existing.Id;
        w.description = 'Updated Thesis';

        Test.startTest();
        InvestmentThesisController.ResponseWrapper res;
        System.runAs(u) {
            res = InvestmentThesisController.saveInvestmentThesis(w);
        }
        Test.stopTest();
    }

    
    @isTest
    static void testSave_Update_OtherFounderType() {

        User u = getTestUser();
        Investment_Thesis__c existing = [SELECT Id FROM Investment_Thesis__c LIMIT 1];

        InvestmentThesisController.InvestmentThesisWrapper w = baseWrapper(u.Id);
        w.id               = existing.Id;
        w.description      = 'Updated Other Founder';
        w.founderType      = 'Other';
        w.otherFounderType = 'Serial Entrepreneur';

        Test.startTest();
        InvestmentThesisController.ResponseWrapper res;
        System.runAs(u) {
            res = InvestmentThesisController.saveInvestmentThesis(w);
        }
        Test.stopTest();

        InvestmentThesisController.InvestmentThesisWrapper result =
            (InvestmentThesisController.InvestmentThesisWrapper) res.data;
    }

    
    @isTest
    static void testSave_NullRequest() {
        InvestmentThesisController.ResponseWrapper res =
            InvestmentThesisController.saveInvestmentThesis(null);
    }

    
    @isTest
    static void testSave_NullUser() {
        InvestmentThesisController.InvestmentThesisWrapper w =
            new InvestmentThesisController.InvestmentThesisWrapper();
        w.userId = null;

        InvestmentThesisController.ResponseWrapper res =
            InvestmentThesisController.saveInvestmentThesis(w);
    }

   
    @isTest
    static void testSave_Unauthorized() {

        User primaryUser   = getTestUser();
        User secondaryUser = getSecondaryUser();

        InvestmentThesisController.InvestmentThesisWrapper w = baseWrapper(primaryUser.Id);

        Test.startTest();
        InvestmentThesisController.ResponseWrapper res;
        System.runAs(secondaryUser) {
            res = InvestmentThesisController.saveInvestmentThesis(w);
        }
        Test.stopTest();
    }

   
    @isTest
    static void testGetInvestmentThesis_Success() {

        User u = getTestUser();

        Test.startTest();
        InvestmentThesisController.ResponseWrapper res =
            InvestmentThesisController.getInvestmentThesis(u.Id);
        Test.stopTest();

        List<InvestmentThesisController.InvestmentThesisWrapper> listData =
            (List<InvestmentThesisController.InvestmentThesisWrapper>) res.data;
    }

    
    @isTest
    static void testGetInvestmentThesis_BlankUser() {
        InvestmentThesisController.ResponseWrapper res =
            InvestmentThesisController.getInvestmentThesis('');
    }

    
    @isTest
    static void testGetInvestmentThesis_InvalidOrg() {
        User u2 = getSecondaryUser();

        Test.startTest();
        InvestmentThesisController.ResponseWrapper res =
            InvestmentThesisController.getInvestmentThesis(u2.Id);
        Test.stopTest();

    }

    
    @isTest
    static void testGetInvestmentThesis_NoTheses() {

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u3 = new User(
            FirstName         = 'Test',
            LastName          = 'NoThesisUser',
            Email             = 'testnothesisuser@example.com',
            Username          = 'testnothesisuser' + System.currentTimeMillis() + '@example.com.test',
            Alias             = 'tntu',
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id
        );
        insert u3;

        System.runAs(u3) {
            Account acc3 = new Account(Name = 'No Thesis Account', User__c = u3.Id);
            insert acc3;

            Teams__c team3 = new Teams__c(Name = 'No Thesis Team', Intro_to_the_team__c = 'X');
            insert team3;

            Investor__c inv3 = new Investor__c(
                Name       = 'No Thesis Investor',
                Account__c = acc3.Id,
                Teams__c   = team3.Id
            );
            insert inv3;
        }

        Test.startTest();
        InvestmentThesisController.ResponseWrapper res =
            InvestmentThesisController.getInvestmentThesis(u3.Id);
        Test.stopTest();

    }

    
    @isTest
    static void testPicklists() {

        InvestmentThesisController.ResponseWrapper res1 =
            InvestmentThesisController.getStartupLifecycleOptions();
        InvestmentThesisController.ResponseWrapper res2 =
            InvestmentThesisController.getFounderTypeOptions();
        InvestmentThesisController.ResponseWrapper res3 =
            InvestmentThesisController.getClimateTechOptions();
        InvestmentThesisController.ResponseWrapper res4 =
            InvestmentThesisController.getCountryOptions();
        InvestmentThesisController.ResponseWrapper res5 =
            InvestmentThesisController.getSupportOptions();

        List<Map<String, String>> options = (List<Map<String, String>>) res1.data;
    }

}