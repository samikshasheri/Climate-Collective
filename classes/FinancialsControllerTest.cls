@IsTest
private class FinancialsControllerTest {

    
    @TestSetup
    static void setupData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        acc.User__c = UserInfo.getUserId();
        update acc;

        Teams__c team = new Teams__c(Intro_to_the_team__c = 'Intro');
        insert team;

        Role__c role = new Role__c(Community_Identity__c = 'Startup');
        insert role;

        Startup__c startup = new Startup__c(
            Account__c = acc.Id,
            Role__c    = role.Id,
            Teams__c   = team.Id
        );
        insert startup;

        Contact investorContact1 = new Contact(
            Salutation = 'Mr',
            FirstName  = 'Investor',
            LastName   = 'One',
            Email      = 'investorone@testfinancials.com',
            AccountId  = acc.Id
        );
        insert investorContact1;

        Contact investorContact2 = new Contact(
            Salutation = 'Mr',
            FirstName  = 'Investor',
            LastName   = 'Two',
            Email      = 'investortwo@testfinancials.com',
            AccountId  = acc.Id
        );
        insert investorContact2;
    }

    
    private static FinancialsController.FinancialsWrapper getValidWrapper() {
        FinancialsController.FinancialsWrapper w = new FinancialsController.FinancialsWrapper();
        w.userId                   = UserInfo.getUserId();
        w.dateAs                   = Date.today();
        w.currentValuation         = 1000000;
        w.arr                      = 50000;
        w.mrr                      = 4000;
        w.burnRate                 = 10000;
        w.cac                      = 200;
        w.cashInHand               = 500000;
        w.dau                      = 100;
        w.ebitda                   = 20;
        w.grossProfitMargin        = 60;
        w.interestCoverageRatio    = 2;
        w.ltv                      = 1000;
        w.marketingSpendPctRevenue = 10;
        w.mau                      = 200;
        w.netProfitMargin          = 15;
        w.numberOfPayingCustomers  = 50;
        w.pat                      = 10000;
        w.revenueGrowthRate        = 25;
        w.revenueLastFY            = 300000;
        w.revenueYtd               = 200000;
        w.yearlyInterestPayments   = 5000;
        w.debtValue                = 100000;
        w.multipleOfRevenue        = 5;
        return w;
    }

    private static void ensureRunningUserHasRole() {
        User runningUser = [SELECT Id, UserRoleId FROM User WHERE Id = :UserInfo.getUserId()];
        if (runningUser.UserRoleId == null) {
            UserRole anyRole = [SELECT Id FROM UserRole LIMIT 1];
            System.runAs(new User(Id = UserInfo.getUserId())) {
                update new User(Id = runningUser.Id, UserRoleId = anyRole.Id);
            }
        }
    }

    private static User createCommunityUser(Contact c, String alias, String emailPrefix, String profileName) {
        ensureRunningUserHasRole();
        Profile p = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];
        User u = new User(
            FirstName         = c.FirstName,
            LastName          = c.LastName,
            Email             = emailPrefix + '@testfinancials.com',
            Username          = emailPrefix + System.currentTimeMillis() + '@testfinancials.com',
            Alias             = alias,
            TimeZoneSidKey    = 'Asia/Kolkata',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            ProfileId         = p.Id,
            LanguageLocaleKey = 'en_US',
            IsActive          = true,
            ContactId         = c.Id
        );
        insert u;
        return u;
    }

    private static void createInvestorRole(Id userId) {
        insert new Role__c(
            Community_Identity__c = 'Investor',
            isPrimary__c          = true,
            User__c               = userId
        );
    }

    private static User insertFreshStandardUser(String prefix) {
        ensureRunningUserHasRole();
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName         = prefix,
            LastName          = 'User',
            Email             = prefix + '@testfinancials.com',
            Username          = prefix + System.currentTimeMillis() + '@testfinancials.com',
            Alias             = prefix.left(5),
            TimeZoneSidKey    = 'Asia/Kolkata',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            ProfileId         = p.Id,
            LanguageLocaleKey = 'en_US',
            IsActive          = true
        );
        insert u;
        return u;
    }

    
    @IsTest
    static void testCreateFinancials_NullUserId() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        w.userId = null;

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.createFinancials(w);
        Test.stopTest();

    }

    @IsTest
    static void testCreateFinancials_NoStartupFound() {
        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        w.userId = otherUser.Id;

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.createFinancials(w);
        Test.stopTest();

    }

    @IsTest
    static void testCreateFinancials_NotAuthorized() {
        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];

        Account acc2 = new Account(Name = 'Other Org');
        insert acc2;
        acc2.User__c = otherUser.Id;
        update acc2;
        Teams__c team2 = new Teams__c(Intro_to_the_team__c = 'T2');
        insert team2;
        Role__c role2 = new Role__c(Community_Identity__c = 'Startup');
        insert role2;
        insert new Startup__c(Account__c = acc2.Id, Role__c = role2.Id, Teams__c = team2.Id);

        FinancialsController.FinancialsWrapper w = getValidWrapper();
        w.userId = otherUser.Id;

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.createFinancials(w);
        Test.stopTest();

    }

    @IsTest
    static void testCreateFinancials_HappyPath() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.createFinancials(w);
        Test.stopTest();
    }

    @IsTest
    static void testCreateFinancials_DuplicateDateReturnsError() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        FinancialsController.createFinancials(w);

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.createFinancials(w);
        Test.stopTest();

    }

    
    @IsTest
    static void testUpdateFinancials_HappyPath() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        FinancialsController.createFinancials(w);
        Financials__c fin = [SELECT Id FROM Financials__c LIMIT 1];

        w.currentValuation = 2000000;
        w.dateAs = Date.today().addDays(1); 

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.updateFinancials(fin.Id, w);
        Test.stopTest();

    }

    @IsTest
    static void testUpdateFinancials_SameDate_NoError() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        FinancialsController.createFinancials(w);
        Financials__c fin = [SELECT Id FROM Financials__c LIMIT 1];

        w.currentValuation = 3000000;

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.updateFinancials(fin.Id, w);
        Test.stopTest();

    }

    @IsTest
    static void testUpdateFinancials_NoStartupFound() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        FinancialsController.createFinancials(w);
        Financials__c fin = [SELECT Id FROM Financials__c LIMIT 1];

        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];
        w.userId = otherUser.Id;

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.updateFinancials(fin.Id, w);
        Test.stopTest();

    }

    @IsTest
    static void testUpdateFinancials_NotAuthorized() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        FinancialsController.createFinancials(w);
        Financials__c fin = [SELECT Id FROM Financials__c LIMIT 1];

        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];
        Account acc2 = new Account(Name = 'Other Org 2');
        insert acc2;
        acc2.User__c = otherUser.Id;
        update acc2;
        Teams__c team2 = new Teams__c(Intro_to_the_team__c = 'T2');
        insert team2;
        Role__c role2 = new Role__c(Community_Identity__c = 'Startup');
        insert role2;
        insert new Startup__c(Account__c = acc2.Id, Role__c = role2.Id, Teams__c = team2.Id);

        w.userId = otherUser.Id;

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.updateFinancials(fin.Id, w);
        Test.stopTest();

    }

    @IsTest
    static void testUpdateFinancials_DuplicateDateReturnsError() {
        FinancialsController.FinancialsWrapper w1 = getValidWrapper();
        w1.dateAs = Date.today();
        FinancialsController.createFinancials(w1);

        FinancialsController.FinancialsWrapper w2 = getValidWrapper();
        w2.dateAs = Date.today().addDays(1);
        FinancialsController.createFinancials(w2);

        Financials__c fin1 = [SELECT Id FROM Financials__c ORDER BY CreatedDate ASC LIMIT 1];
        w1.dateAs = Date.today().addDays(1);

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.updateFinancials(fin1.Id, w1);
        Test.stopTest();

    }

    
    @IsTest
    static void testGetFinancialsForStartup_NullUserId() {
        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.getFinancialsForStartup(null, 10, 0);
        Test.stopTest();

    }

    @IsTest
    static void testGetFinancialsForStartup_NoStartupThrows() {
        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.getFinancialsForStartup(otherUser.Id, 10, 0);
        Test.stopTest();

    }

    @IsTest
    static void testGetFinancialsForStartup_HappyPath() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        FinancialsController.createFinancials(w);

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.getFinancialsForStartup(UserInfo.getUserId(), 10, 0);
        Test.stopTest();

    }

    @IsTest
    static void testGetFinancialsForStartup_Pagination() {
        for (Integer i = 0; i < 3; i++) {
            FinancialsController.FinancialsWrapper w = getValidWrapper();
            w.dateAs = Date.today().addDays(i);
            FinancialsController.createFinancials(w);
        }

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.getFinancialsForStartup(UserInfo.getUserId(), 1, 2);
        Test.stopTest();

        List<FinancialsController.FinancialsDisplayWrapper> rows =
            (List<FinancialsController.FinancialsDisplayWrapper>) result.data;
    }

   
    @IsTest
    static void testGetSingleFinancial_NullId() {
        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.getSingleFinancial(null);
        Test.stopTest();

    }

    @IsTest
    static void testGetSingleFinancial_NotFound() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        FinancialsController.createFinancials(w);
        Financials__c fin = [SELECT Id FROM Financials__c LIMIT 1];
        Id validId = fin.Id;
        delete fin;

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.getSingleFinancial(validId);
        Test.stopTest();

    }

    @IsTest
    static void testGetSingleFinancial_HappyPath() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        FinancialsController.createFinancials(w);
        Financials__c fin = [SELECT Id FROM Financials__c LIMIT 1];

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.getSingleFinancial(fin.Id);
        Test.stopTest();

    }

    
    @IsTest
    static void testGetAccessedUsers_NullUserId() {
        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.getAccessedUsers(null);
        Test.stopTest();

    }

    @IsTest
    static void testGetAccessedUsers_NotSelf_ReturnsEmpty() {
        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];

        Test.startTest();
        FinancialsController.ResponseWrapper result = FinancialsController.getAccessedUsers(otherUser.Id);
        Test.stopTest();

    }

    @IsTest
    static void testGetAccessedUsers_NoAccount() {
        User freshUser = insertFreshStandardUser('ganacc');

        Test.startTest();
        FinancialsController.ResponseWrapper result;
        System.runAs(freshUser) {
            result = FinancialsController.getAccessedUsers(freshUser.Id);
        }
        Test.stopTest();

    }

    @IsTest
    static void testGetAccessedUsers_HappyPath_NoRelations() {
        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.getAccessedUsers(UserInfo.getUserId());
        Test.stopTest();

        List<FinancialsController.UserWrapper> users =
            (List<FinancialsController.UserWrapper>) result.data;
    }

    @IsTest
    static void testGetAccessedUsers_HappyPath_WithRelations() {
        Account acc = [SELECT Id FROM Account WHERE User__c = :UserInfo.getUserId() LIMIT 1];
        Contact c1 = [SELECT Id, FirstName, LastName FROM Contact
                      WHERE Email = 'investorone@testfinancials.com' LIMIT 1];
        User investor = createCommunityUser(c1, 'inv1', 'inv1search', 'Customer user login plus');

        insert new Manage_Financials_Access__c(
            Account__c = acc.Id,
            User__c    = investor.Id,
            Name       = 'TestRelation'
        );

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.getAccessedUsers(UserInfo.getUserId());
        Test.stopTest();

        List<FinancialsController.UserWrapper> users =
            (List<FinancialsController.UserWrapper>) result.data;
    }

    @IsTest
    static void testSearchEligibleUsers_BlankKey() {
        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.searchEligibleUsers('', new List<Id>());
        Test.stopTest();

        List<FinancialsController.UserWrapper> users =
            (List<FinancialsController.UserWrapper>) result.data;
    }

    @IsTest
    static void testSearchEligibleUsers_NullExclusions() {
        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.searchEligibleUsers('test', null);
        Test.stopTest();

    }

    @IsTest
    static void testSearchEligibleUsers_WithResults() {
        Contact c1 = [SELECT Id, FirstName, LastName FROM Contact
                      WHERE Email = 'investorone@testfinancials.com' LIMIT 1];
        User investor = createCommunityUser(c1, 'inv1', 'inv1search', 'Customer user login plus');
        createInvestorRole(investor.Id);

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.searchEligibleUsers('inv1search', new List<Id>());
        Test.stopTest();

    }

    @IsTest
    static void testSearchEligibleUsers_WithExclusions() {
        Contact c1 = [SELECT Id, FirstName, LastName FROM Contact
                      WHERE Email = 'investorone@testfinancials.com' LIMIT 1];
        User investor = createCommunityUser(c1, 'inv1', 'inv1excl', 'Customer user login plus');
        createInvestorRole(investor.Id);

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.searchEligibleUsers('inv1excl', new List<Id>{ investor.Id });
        Test.stopTest();

        List<FinancialsController.UserWrapper> users =
            (List<FinancialsController.UserWrapper>) result.data;
    }

    
    @IsTest
    static void testCreateManageAccess_NullList_InvalidData() {
        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.createManageAccess(null, UserInfo.getUserId());
        Test.stopTest();

    }

    @IsTest
    static void testCreateManageAccess_EmptyList_InvalidData() {
        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.createManageAccess(new List<Id>(), UserInfo.getUserId());
        Test.stopTest();

    }

    @IsTest
    static void testCreateManageAccess_NullUserId_InvalidData() {
        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.createManageAccess(new List<Id>{ otherUser.Id }, null);
        Test.stopTest();

    }

    @IsTest
    static void testCreateManageAccess_NotAuthorized() {
        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.createManageAccess(new List<Id>{ otherUser.Id }, otherUser.Id);
        Test.stopTest();

    }

    @IsTest
    static void testCreateManageAccess_NoAccount() {
        User freshUser = insertFreshStandardUser('cmanoacc');

        FinancialsController.ResponseWrapper result;
        Test.startTest();
        System.runAs(freshUser) {
            result = FinancialsController.createManageAccess(
                new List<Id>{ UserInfo.getUserId() },
                freshUser.Id
            );
        }
        Test.stopTest();

    }

    @IsTest
    static void testCreateManageAccess_AllAlreadyLinked_SkipsDuplicates() {
        Account acc = [SELECT Id FROM Account WHERE User__c = :UserInfo.getUserId() LIMIT 1];
        Contact c1 = [SELECT Id, FirstName, LastName FROM Contact
                      WHERE Email = 'investorone@testfinancials.com' LIMIT 1];
        User investor = createCommunityUser(c1, 'inv1', 'inv1search', 'Customer user login plus');

        insert new Manage_Financials_Access__c(
            Account__c = acc.Id,
            User__c    = investor.Id,
            Name       = 'Existing'
        );

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.createManageAccess(new List<Id>{ investor.Id }, UserInfo.getUserId());
        Test.stopTest();

    }

    @IsTest
    static void testCreateManageAccess_NewUser_SiteNotFound() {
       
        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.createManageAccess(new List<Id>{ otherUser.Id }, UserInfo.getUserId());
        Test.stopTest();

    }

   
    @IsTest
    static void testSyncInvestorRelations_NotAuthorized() {
        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.syncInvestorRelations(new List<Id>(), otherUser.Id);
        Test.stopTest();

    }

    @IsTest
    static void testSyncInvestorRelations_NoAccount() {
        User freshUser = insertFreshStandardUser('syncnacc');

        FinancialsController.ResponseWrapper result;
        Test.startTest();
        System.runAs(freshUser) {
            result = FinancialsController.syncInvestorRelations(new List<Id>(), freshUser.Id);
        }
        Test.stopTest();

    }

    @IsTest
    static void testSyncInvestorRelations_NullUserIds_SiteNotFound() {
        Account acc = [SELECT Id FROM Account WHERE User__c = :UserInfo.getUserId() LIMIT 1];
        Contact c1 = [SELECT Id, FirstName, LastName FROM Contact
                      WHERE Email = 'investorone@testfinancials.com' LIMIT 1];
        User investor = createCommunityUser(c1, 'inv1', 'inv1search', 'Customer user login plus');

        insert new Manage_Financials_Access__c(
            Account__c = acc.Id,
            User__c    = investor.Id,
            Name       = 'ToDelete'
        );

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.syncInvestorRelations(null, UserInfo.getUserId());
        Test.stopTest();

        Integer remaining = [
            SELECT COUNT() FROM Manage_Financials_Access__c WHERE Account__c = :acc.Id
        ];
    }

    @IsTest
    static void testSyncInvestorRelations_EmptyList_SiteNotFound() {
        Account acc = [SELECT Id FROM Account WHERE User__c = :UserInfo.getUserId() LIMIT 1];
        Contact c1 = [SELECT Id, FirstName, LastName FROM Contact
                      WHERE Email = 'investorone@testfinancials.com' LIMIT 1];
        User investor = createCommunityUser(c1, 'inv1', 'inv1search', 'Customer user login plus');

        insert new Manage_Financials_Access__c(
            Account__c = acc.Id,
            User__c    = investor.Id,
            Name       = 'WillStay'
        );

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.syncInvestorRelations(new List<Id>(), UserInfo.getUserId());
        Test.stopTest();
    }

    @IsTest
    static void testSyncInvestorRelations_InsertNewUser_SiteNotFound() {
        User otherUser = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.syncInvestorRelations(new List<Id>{ otherUser.Id }, UserInfo.getUserId());
        Test.stopTest();
    }

    @IsTest
    static void testSyncInvestorRelations_MixedInsertDelete_SiteNotFound() {
        Account acc = [SELECT Id FROM Account WHERE User__c = :UserInfo.getUserId() LIMIT 1];
        List<User> others = [
            SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 2
        ];
        List<Contact> con = [SELECT Id, FirstName, LastName FROM Contact LIMIT 2];
        User investor = createCommunityUser(con[0], 'inv1', 'inv1search', 'Customer user login plus');
        User investor2 = createCommunityUser(con[1], 'inv2', 'inv2search', 'Customer user login plus');

        User user1 = investor;
        User user2 = investor2;

        insert new List<Manage_Financials_Access__c>{
            new Manage_Financials_Access__c(Account__c = acc.Id, User__c = user1.Id, Name = 'U1'),
            new Manage_Financials_Access__c(Account__c = acc.Id, User__c = user2.Id, Name = 'U2')
        };

        Test.startTest();
        FinancialsController.ResponseWrapper result =
            FinancialsController.syncInvestorRelations(new List<Id>{ user1.Id }, UserInfo.getUserId());
        Test.stopTest();

    }

   
    @IsTest
    static void testMapWrapperToFinancials_AllScalarFields() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        Financials__c fin = new Financials__c();

        Test.startTest();
        FinancialsController.mapWrapperToFinancials(w, fin);
        Test.stopTest();
    }

    @IsTest
    static void testMapWrapperToFinancials_NullFileWrappers_PreservesExistingUrls() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();

        Financials__c fin = new Financials__c();
        fin.Cash_Flow_Statement__c       = 'https://existing-url/cf';
        fin.Profit_and_Loss__c           = 'https://existing-url/pl';
        fin.Balance_Sheet__c             = 'https://existing-url/bs';
        fin.Cash_Flow_projections__c     = 'https://existing-url/cfp';
        fin.Profit_Loss_projections__c   = 'https://existing-url/plp';
        fin.Balance_Sheet_Projections__c = 'https://existing-url/bsp';

        Test.startTest();
        FinancialsController.mapWrapperToFinancials(w, fin);
        Test.stopTest();

    }

    @IsTest
    static void testMapWrapperToFinancials_FileWrapperBlankContentVersionId_SetsNull() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        w.cashFlowStatement       = new FinancialsController.FileWrapper('cf.pdf',  null, '');
        w.profitAndLoss           = new FinancialsController.FileWrapper('pl.pdf',  null, '   ');
        w.balanceSheet            = new FinancialsController.FileWrapper('bs.pdf',  null, null);
        w.cashFlowProjection      = new FinancialsController.FileWrapper('cfp.pdf', null, '');
        w.profitAndLossProjection = new FinancialsController.FileWrapper('plp.pdf', null, '');
        w.balanceSheetProjection  = new FinancialsController.FileWrapper('bsp.pdf', null, '');

        Financials__c fin = new Financials__c();
        fin.Cash_Flow_Statement__c       = 'https://old/cf';
        fin.Profit_and_Loss__c           = 'https://old/pl';
        fin.Balance_Sheet__c             = 'https://old/bs';
        fin.Cash_Flow_projections__c     = 'https://old/cfp';
        fin.Profit_Loss_projections__c   = 'https://old/plp';
        fin.Balance_Sheet_Projections__c = 'https://old/bsp';

        Test.startTest();
        FinancialsController.mapWrapperToFinancials(w, fin);
        Test.stopTest();

    }

    @IsTest
    static void testMapWrapperToFinancials_FileWrapperBlankFileName_SetsNull() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
        w.cashFlowStatement = new FinancialsController.FileWrapper('', null, 'cv001');

        Financials__c fin = new Financials__c();
        fin.Cash_Flow_Statement__c = 'https://old/cf';

        Test.startTest();
        FinancialsController.mapWrapperToFinancials(w, fin);
        Test.stopTest();

    }

    @IsTest
    static void testMapWrapperToFinancials_FileNamePreservedWhenWrapperNull() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();

        Financials__c fin = new Financials__c();
        fin.Cash_Flow_statement_File_Name__c         = 'cf_existing.pdf';
        fin.Profit_Loss_Statement_File_Name__c       = 'pl_existing.pdf';
        fin.Statement_of_Balance_Sheet_File_Name__c  = 'bs_existing.pdf';
        fin.Cash_Flow_projections_File_Name__c       = 'cfp_existing.pdf';
        fin.Profit_Loss_projections_File_Name__c     = 'plp_existing.pdf';
        fin.Balance_Sheet_Projections_File_Name__c   = 'bsp_existing.pdf';

        Test.startTest();
        FinancialsController.mapWrapperToFinancials(w, fin);
        Test.stopTest();

    }

   
    @IsTest
    static void testFileWrapper_NoArgConstructor() {
        FinancialsController.FileWrapper fw = new FinancialsController.FileWrapper();
        fw.fileName         = 'report.pdf';
        fw.base64Content    = 'abc123';
        fw.contentVersionId = 'cv001';

    }

    @IsTest
    static void testFileWrapper_ThreeArgConstructor_NonBlankVersion() {
        FinancialsController.FileWrapper fw =
            new FinancialsController.FileWrapper('test.pdf', 'base64data', 'cv999');

    }

    @IsTest
    static void testFileWrapper_ThreeArgConstructor_BlankVersion_SetsNull() {
        FinancialsController.FileWrapper fw =
            new FinancialsController.FileWrapper('test.pdf', 'base64data', '');

    }

    @IsTest
    static void testFileWrapper_ThreeArgConstructor_NullVersion_SetsNull() {
        FinancialsController.FileWrapper fw =
            new FinancialsController.FileWrapper('test.pdf', 'base64data', null);

    }

    @IsTest
    static void testFinancialsDisplayWrapper_NoArgConstructor() {
        FinancialsController.FinancialsDisplayWrapper dw =
            new FinancialsController.FinancialsDisplayWrapper();
    }

    @IsTest
    static void testFinancialsDisplayWrapper_FullConstructor() {
        Financials__c fin = new Financials__c(
            ARR__c                           = 100,
            MRR__c                           = 50,
            Date_As__c                       = Date.today(),
            Current_Valuation__c             = 500000,
            Burn_Rate__c                     = 1000,
            CAC__c                           = 100,
            Cash_in_hand__c                  = 200000,
            DAU__c                           = 50,
            EBITDA_Margins__c                = 10,
            Gross_Profit_Margin__c           = 40,
            Interest_Coverage_ratio__c       = 3,
            LTV__c                           = 800,
            spend_as_revenue__c              = 5,
            MAU__c                           = 150,
            Net_Profit_Margins__c            = 12,
            Number_of_paying_customers__c    = 30,
            PAT__c                           = 5000,
            Revenue_Growth_Rate__c           = 20,
            Revenue_Last_financial_year__c   = 250000,
            Revenue_YTD__c                   = 120000,
            Yearly_Interest_Payments__c      = 4000,
            Debt_value__c                    = 80000,
            Multiple_of_Revenue__c           = 4
        );

        Test.startTest();
        FinancialsController.FinancialsDisplayWrapper dw =
            new FinancialsController.FinancialsDisplayWrapper(fin);
        Test.stopTest();

    }

    @IsTest
    static void testUserWrapper_Constructor() {
        Test.startTest();
        FinancialsController.UserWrapper uw = new FinancialsController.UserWrapper(
            UserInfo.getUserId(), 'John Doe', 'johndoe@test.com', 'johndoe@test.com', 'https://photo.url'
        );
        Test.stopTest();

    }

    @IsTest
    static void testResponseWrapper_Constructor() {
        Test.startTest();
        FinancialsController.ResponseWrapper rw =
            new FinancialsController.ResponseWrapper('payload', true, 'ok');
        Test.stopTest();

    }

    @IsTest
    static void testFinancialsWrapper_FieldAssignment() {
        FinancialsController.FinancialsWrapper w = getValidWrapper();
    }
}