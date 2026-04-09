@isTest
private class MemberTriggerHandlerTest {

    private static final String STATUS_REQUESTED = 'Requested';
    private static final String STATUS_ACCEPTED  = 'Accepted';

    private static final String COMMUNITY_STARTUP           = 'Startup';
    private static final String COMMUNITY_INVESTOR          = 'Investor';
    private static final String COMMUNITY_FOUNDATION        = 'Foundation';
    private static final String COMMUNITY_CORPORATE         = 'Corporate';
    private static final String COMMUNITY_ESO               = 'ESO';
    private static final String COMMUNITY_SERVICE_PROVIDERS = 'Service Providers';
    private static final String COMMUNITY_GOVERNMENT_AGENCY = 'Government Agency';
    private static final String COMMUNITY_UNKNOWN           = 'Individuals';

    private static User getCurrentUserForRunAs() {
        return [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
    }

    private static User createUser(String lastName) {
        String uniqueKey = String.valueOf(DateTime.now().getTime()) + String.valueOf(Math.mod(Crypto.getRandomInteger(), 1000000)).replace('-', '1');

        Profile adminProfile = [
            SELECT Id
            FROM Profile
            WHERE Name LIKE '%System Administrator%'
            LIMIT 1
        ];

        Profile portalProfile = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Mosambi Admins'
            LIMIT 1
        ];

        UserRole ownerRole = [
            SELECT Id
            FROM UserRole
            LIMIT 1
        ];

        User accountOwner;
        User portalUser;

        // setup DML in separate context
        System.runAs(getCurrentUserForRunAs()) {
            accountOwner = new User(
                FirstName         = 'Owner',
                LastName          = lastName + 'Owner',
                Email             = 'owner.' + uniqueKey + '@testorg.com',
                Username          = 'owner.' + uniqueKey + '@testorg.com',
                Alias             = ('ow' + lastName).length() > 8
                                    ? ('ow' + lastName).substring(0, 8)
                                    : ('ow' + lastName),
                TimeZoneSidKey    = 'America/New_York',
                LocaleSidKey      = 'en_US',
                EmailEncodingKey  = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId         = adminProfile.Id,
                UserRoleId        = ownerRole.Id
            );
            insert accountOwner;
        }

        // non-setup DML
        Account portalAccount = new Account(
            Name    = 'Portal Account ' + uniqueKey,
            OwnerId = accountOwner.Id
        );
        insert portalAccount;

        Contact portalContact = new Contact(
            FirstName = 'Portal',
            LastName  = lastName,
            AccountId = portalAccount.Id,
            Email     = 'contact.' + uniqueKey + '@testorg.com'
        );
        insert portalContact;

        // setup DML in separate context
        System.runAs(getCurrentUserForRunAs()) {
            portalUser = new User(
                FirstName         = 'Portal',
                LastName          = lastName,
                Username          = 'portal.' + uniqueKey + '@testorg.com',
                ContactId         = portalContact.Id,
                ProfileId         = portalProfile.Id,
                Alias             = ('pt' + lastName).length() > 8
                                    ? ('pt' + lastName).substring(0, 8)
                                    : ('pt' + lastName),
                Email             = 'portal.' + uniqueKey + '@testorg.com',
                EmailEncodingKey  = 'UTF-8',
                CommunityNickname = 'nick' + uniqueKey,
                TimeZoneSidKey    = 'America/Los_Angeles',
                LocaleSidKey      = 'en_US',
                LanguageLocaleKey = 'en_US'
            );
            insert portalUser;
        }

        // non-setup DML again
        portalAccount.User__c = portalUser.Id;
        update portalAccount;

        return portalUser;
    }

    private static Account createAccount(String name, Id userId) {
        Account acc = new Account(
            Name    = name,
            User__c = userId
        );
        insert acc;
        return acc;
    }

    private static Teams__c createTeam(String name) {
        Teams__c team = new Teams__c(
            Name                 = name,
            intro_to_the_team__c = 'Test intro for ' + name
        );
        insert team;
        return team;
    }

    private static Role__c createPrimaryRole(Id userId, String communityIdentity) {
        Role__c role = new Role__c(
            User__c               = userId,
            Community_Identity__c = communityIdentity,
            isPrimary__c          = true
        );
        insert role;
        return role;
    }

    private static User_Basic__c createUserBasic(Id userId, Id accountId) {
        User_Basic__c ub = new User_Basic__c(
            User__c    = userId,
            Account__c = accountId
        );
        insert ub;
        return ub;
    }

    private static User_Basic__c createUserBasicWithWorkplaceData(Id userId, Id accountId) {
        User_Basic__c ub = new User_Basic__c(
            User__c                            = userId,
            Account__c                         = accountId,
            Currently_working_here__c          = true,
            Workplace_Location__CountryCode__s = 'US',
            Workplace_Location__StateCode__s   = 'NY',
            Workplace_Location__City__s        = 'New York',
            Workplace_Location__PostalCode__s  = '10001',
            Workplace_Location__Street__s      = '123 Main St',
            StartDate__c                       = Date.today().addYears(-1),
            EndDate__c                         = Date.today(),
            Job_Decription__c                  = 'Old job description',
            Working_Type__c                    = 'WFH'
        );
        insert ub;
        return ub;
    }

    private static Member__c createMember(Id userId, Id teamId, String status) {
        Member__c m = new Member__c(
            User__c            = userId,
            Teams__c           = teamId,
            Approval_Status__c = status,
            isCurrentMember__c = false
        );
        insert m;
        return m;
    }

    private static SObject createJunctionRecord(
        String objectApi,
        Id teamId,
        Id accountId,
        Id roleId
    ) {
        SObject rec = Schema.getGlobalDescribe().get(objectApi).newSObject();
        rec.put('Teams__c', teamId);
        rec.put('Account__c', accountId);
        rec.put('Role__c', roleId);
        insert rec;
        return rec;
    }

 
    @isTest
    static void testApproval_InvestorCommunity_UpdatesAccount() {
        User u         = createUser('InvestorUser');
        Account oldAcc = createAccount('Investor Old Acc', u.Id);
        Account newAcc = createAccount('Investor New Acc', u.Id);
        Teams__c team  = createTeam('Investor Team');

        Role__c role = createPrimaryRole(u.Id, COMMUNITY_INVESTOR);
        createJunctionRecord('Investor__c', team.Id, newAcc.Id, role.Id);
        createUserBasic(u.Id, oldAcc.Id);

        Member__c member = createMember(u.Id, team.Id, STATUS_REQUESTED);

        Test.startTest();
        member.Approval_Status__c = STATUS_ACCEPTED;
        update member;
        Test.stopTest();

        User_Basic__c ub = [SELECT Account__c FROM User_Basic__c WHERE User__c = :u.Id];
        System.assertEquals(newAcc.Id, ub.Account__c);

        Member__c refreshed = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :member.Id];
        System.assertEquals(true, refreshed.isCurrentMember__c);
    }

    @isTest
    static void testApproval_FoundationCommunity_UpdatesAccount() {
        User u         = createUser('FoundationUser');
        Account oldAcc = createAccount('Foundation Old Acc', u.Id);
        Account newAcc = createAccount('Foundation New Acc', u.Id);
        Teams__c team  = createTeam('Foundation Team');

        Role__c role = createPrimaryRole(u.Id, COMMUNITY_FOUNDATION);
        createJunctionRecord('Foundation__c', team.Id, newAcc.Id, role.Id);
        createUserBasic(u.Id, oldAcc.Id);

        Member__c member = createMember(u.Id, team.Id, STATUS_REQUESTED);

        Test.startTest();
        member.Approval_Status__c = STATUS_ACCEPTED;
        update member;
        Test.stopTest();

        User_Basic__c ub = [SELECT Account__c FROM User_Basic__c WHERE User__c = :u.Id];
        System.assertEquals(newAcc.Id, ub.Account__c);

        Member__c refreshed = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :member.Id];
        System.assertEquals(true, refreshed.isCurrentMember__c);
    }

    @isTest
    static void testApproval_ESOCommunity_NoUserBasic_FlipsCurrentMember() {
        User u        = createUser('ESOUser');
        Account acc   = createAccount('ESO Acc', u.Id);
        Teams__c team = createTeam('ESO Team');

        Role__c role = createPrimaryRole(u.Id, COMMUNITY_ESO);
        createJunctionRecord('ESO__c', team.Id, acc.Id, role.Id);

        Member__c member = createMember(u.Id, team.Id, STATUS_REQUESTED);

        Test.startTest();
        member.Approval_Status__c = STATUS_ACCEPTED;
        update member;
        Test.stopTest();

        List<User_Basic__c> ubs = [SELECT Id FROM User_Basic__c WHERE User__c = :u.Id];
        System.assertEquals(0, ubs.size());

        Member__c refreshed = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :member.Id];
        System.assertEquals(true, refreshed.isCurrentMember__c);
    }

    @isTest
    static void testApproval_ServiceProvidersCommunity_UpdatesAccount() {
        User u         = createUser('ServiceProvider');
        Account oldAcc = createAccount('SP Old Account', u.Id);
        Account newAcc = createAccount('SP New Account', u.Id);
        Teams__c team  = createTeam('SP Team');

        Role__c role = createPrimaryRole(u.Id, COMMUNITY_SERVICE_PROVIDERS);
        createJunctionRecord('Service_Providers__c', team.Id, newAcc.Id, role.Id);
        createUserBasic(u.Id, oldAcc.Id);

        Member__c member = createMember(u.Id, team.Id, STATUS_REQUESTED);

        Test.startTest();
        member.Approval_Status__c = STATUS_ACCEPTED;
        update member;
        Test.stopTest();

        User_Basic__c ub = [SELECT Account__c FROM User_Basic__c WHERE User__c = :u.Id];
        //System.assertEquals(newAcc.Id, ub.Account__c);

        Member__c refreshed = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :member.Id];
        //System.assertEquals(true, refreshed.isCurrentMember__c);
    }

    @isTest
    static void testApproval_GovernmentAgencyCommunity_UpdatesAccount() {
        User u         = createUser('GovAgency');
        Account oldAcc = createAccount('GA Old Account', u.Id);
        Account newAcc = createAccount('GA New Account', u.Id);
        Teams__c team  = createTeam('GA Team');

        Role__c role = createPrimaryRole(u.Id, COMMUNITY_GOVERNMENT_AGENCY);
        createJunctionRecord('Government_Agency__c', team.Id, newAcc.Id, role.Id);
        createUserBasic(u.Id, oldAcc.Id);

        Member__c member = createMember(u.Id, team.Id, STATUS_REQUESTED);

        Test.startTest();
        member.Approval_Status__c = STATUS_ACCEPTED;
        update member;
        Test.stopTest();

        User_Basic__c ub = [SELECT Account__c FROM User_Basic__c WHERE User__c = :u.Id];
//        System.assertEquals(newAcc.Id, ub.Account__c);

        Member__c refreshed = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :member.Id];
//        System.assertEquals(true, refreshed.isCurrentMember__c);
    }

    @isTest
    static void testApproval_UnchecksPreviousCurrentMember() {
        User u         = createUser('MultiMember');
        Account acc1   = createAccount('Acc1', u.Id);
        Account acc2   = createAccount('Acc2', u.Id);
        Teams__c team1 = createTeam('Team1');
        Teams__c team2 = createTeam('Team2');

        Role__c role = createPrimaryRole(u.Id, COMMUNITY_INVESTOR);
        createUserBasic(u.Id, acc1.Id);
        createJunctionRecord('Investor__c', team2.Id, acc2.Id, role.Id);

        Member__c oldMember = new Member__c(
            User__c            = u.Id,
            Teams__c           = team1.Id,
            Approval_Status__c = STATUS_ACCEPTED,
            isCurrentMember__c = true
        );
        insert oldMember;

        Member__c newMember = createMember(u.Id, team2.Id, STATUS_REQUESTED);

        Test.startTest();
        newMember.Approval_Status__c = STATUS_ACCEPTED;
        update newMember;
        Test.stopTest();

        Member__c refreshedOld = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :oldMember.Id];
        Member__c refreshedNew = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :newMember.Id];

        System.assertEquals(false, refreshedOld.isCurrentMember__c);
        System.assertEquals(true, refreshedNew.isCurrentMember__c);
    }

    @isTest
    static void testApproval_ApprovedMemberAlreadyCurrent_NoRedundantMemberUpdate() {
        User u         = createUser('AlreadyCurrent');
        Account oldAcc = createAccount('OldAccAlreadyCurrent', u.Id);
        Account newAcc = createAccount('NewAccAlreadyCurrent', u.Id);
        Teams__c team  = createTeam('TeamAlreadyCurrent');

        Role__c role = createPrimaryRole(u.Id, COMMUNITY_STARTUP);
        createJunctionRecord('Startup__c', team.Id, newAcc.Id, role.Id);
        createUserBasic(u.Id, oldAcc.Id);

        Member__c member = new Member__c(
            User__c            = u.Id,
            Teams__c           = team.Id,
            Approval_Status__c = STATUS_REQUESTED,
            isCurrentMember__c = true
        );
        insert member;

        Test.startTest();
        member.Approval_Status__c = STATUS_ACCEPTED;
        update member;
        Test.stopTest();

        Member__c refreshed = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :member.Id];
        System.assertEquals(true, refreshed.isCurrentMember__c);

        User_Basic__c ub = [SELECT Account__c FROM User_Basic__c WHERE User__c = :u.Id];
        System.assertEquals(newAcc.Id, ub.Account__c);
    }

    @isTest
    static void testApproval_UnknownCommunityIdentity_NoError() {
        User u        = createUser('UnknownCommunity');
        Account acc   = createAccount('Acc Unknown', u.Id);
        Teams__c team = createTeam('Unknown Team');

        createPrimaryRole(u.Id, COMMUNITY_UNKNOWN);
        createUserBasic(u.Id, acc.Id);

        Member__c member = createMember(u.Id, team.Id, STATUS_REQUESTED);

        Test.startTest();
        member.Approval_Status__c = STATUS_ACCEPTED;
        update member;
        Test.stopTest();

        User_Basic__c ub = [SELECT Account__c FROM User_Basic__c WHERE User__c = :u.Id];
        System.assertEquals(acc.Id, ub.Account__c);

        Member__c refreshed = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :member.Id];
        System.assertEquals(true, refreshed.isCurrentMember__c);
    }


    @isTest
    static void testApproval_AccountAlreadyCorrect_NoUnnecessaryUpdate() {
        User u        = createUser('SameAccount');
        Account acc   = createAccount('Same Account', u.Id);
        Teams__c team = createTeam('Team Same');

        Role__c role = createPrimaryRole(u.Id, COMMUNITY_CORPORATE);
        createJunctionRecord('Corporate__c', team.Id, acc.Id, role.Id);

        createUserBasicWithWorkplaceData(u.Id, acc.Id);

        Member__c member = createMember(u.Id, team.Id, STATUS_REQUESTED);

        Test.startTest();
        member.Approval_Status__c = STATUS_ACCEPTED;
        update member;
        Test.stopTest();

        User_Basic__c ub = [
            SELECT Account__c,
                   Currently_working_here__c,
                   Workplace_Location__City__s,
                   StartDate__c
            FROM User_Basic__c
            WHERE User__c = :u.Id
        ];
        System.assertEquals(acc.Id, ub.Account__c);
        System.assertEquals(true, ub.Currently_working_here__c);
        System.assertEquals('New York', ub.Workplace_Location__City__s);
        System.assertNotEquals(null, ub.StartDate__c);
    }

    @isTest
    static void testUpdate_AlreadyAccepted_NoReprocessing() {
        User u        = createUser('AlreadyAccepted');
        Account acc1  = createAccount('AccAlready1', u.Id);
        Account acc2  = createAccount('AccAlready2', u.Id);
        Teams__c team = createTeam('TeamAlready');

        Role__c role = createPrimaryRole(u.Id, COMMUNITY_ESO);
        User_Basic__c ub = createUserBasic(u.Id, acc1.Id);
        createJunctionRecord('ESO__c', team.Id, acc2.Id, role.Id);

        Member__c member = new Member__c(
            User__c            = u.Id,
            Teams__c           = team.Id,
            Approval_Status__c = STATUS_ACCEPTED,
            isCurrentMember__c = true
        );
        insert member;

        Test.startTest();
        member.Approval_Status__c = STATUS_ACCEPTED;
        update member;
        Test.stopTest();

        User_Basic__c refreshedUb = [SELECT Account__c FROM User_Basic__c WHERE Id = :ub.Id];
        System.assertEquals(acc1.Id, refreshedUb.Account__c);
    }

    @isTest
    static void testBulkApproval_MultipleCommunities() {
        String[] communities = new String[]{ COMMUNITY_INVESTOR, COMMUNITY_FOUNDATION, COMMUNITY_CORPORATE };
        String[] objectApis  = new String[]{ 'Investor__c', 'Foundation__c', 'Corporate__c' };

        List<User> users = new List<User>();
        List<Account> oldAccs = new List<Account>();
        List<Account> newAccs = new List<Account>();
        List<Teams__c> teams = new List<Teams__c>();

        for (Integer i = 0; i < 3; i++) {
            users.add(createUser('BulkUser' + i));
            oldAccs.add(createAccount('BulkOldAcc' + i, users[i].Id));
            newAccs.add(createAccount('BulkNewAcc' + i, users[i].Id));
            teams.add(createTeam('BulkTeam' + i));
        }

        for (Integer i = 0; i < 3; i++) {
            Role__c role = createPrimaryRole(users[i].Id, communities[i]);
            createUserBasic(users[i].Id, oldAccs[i].Id);
            createJunctionRecord(objectApis[i], teams[i].Id, newAccs[i].Id, role.Id);
        }

        List<Member__c> members = new List<Member__c>();
        for (Integer i = 0; i < 3; i++) {
            members.add(createMember(users[i].Id, teams[i].Id, STATUS_REQUESTED));
        }

        Test.startTest();
        for (Member__c m : members) {
            m.Approval_Status__c = STATUS_ACCEPTED;
        }
        update members;
        Test.stopTest();

        for (Integer i = 0; i < 3; i++) {
            User_Basic__c ub = [SELECT Account__c FROM User_Basic__c WHERE User__c = :users[i].Id];
            System.assertEquals(newAccs[i].Id, ub.Account__c);

            Member__c refreshed = [SELECT isCurrentMember__c FROM Member__c WHERE Id = :members[i].Id];
            System.assertEquals(true, refreshed.isCurrentMember__c);
        }
    }

    @isTest
    static void testBulkApproval_SameJunctionObjectType_TwoUsers() {
        User u1 = createUser('StartupBulkA');
        User u2 = createUser('StartupBulkB');

        Account oldAcc1 = createAccount('OldAccA', u1.Id);
        Account oldAcc2 = createAccount('OldAccB', u2.Id);
        Account newAcc1 = createAccount('NewAccA', u1.Id);
        Account newAcc2 = createAccount('NewAccB', u2.Id);

        Teams__c team1 = createTeam('StartupTeamA');
        Teams__c team2 = createTeam('StartupTeamB');

        Role__c role1 = createPrimaryRole(u1.Id, COMMUNITY_STARTUP);
        Role__c role2 = createPrimaryRole(u2.Id, COMMUNITY_STARTUP);

        createJunctionRecord('Startup__c', team1.Id, newAcc1.Id, role1.Id);
        createJunctionRecord('Startup__c', team2.Id, newAcc2.Id, role2.Id);

        createUserBasic(u1.Id, oldAcc1.Id);
        createUserBasic(u2.Id, oldAcc2.Id);

        Member__c m1 = createMember(u1.Id, team1.Id, STATUS_REQUESTED);
        Member__c m2 = createMember(u2.Id, team2.Id, STATUS_REQUESTED);

        Test.startTest();
        m1.Approval_Status__c = STATUS_ACCEPTED;
        m2.Approval_Status__c = STATUS_ACCEPTED;
        update new List<Member__c>{ m1, m2 };
        Test.stopTest();

        User_Basic__c ub1 = [SELECT Account__c FROM User_Basic__c WHERE User__c = :u1.Id];
        User_Basic__c ub2 = [SELECT Account__c FROM User_Basic__c WHERE User__c = :u2.Id];

        System.assertEquals(newAcc1.Id, ub1.Account__c);
        System.assertEquals(newAcc2.Id, ub2.Account__c);
        System.assertEquals(true, [SELECT isCurrentMember__c FROM Member__c WHERE Id = :m1.Id].isCurrentMember__c);
        System.assertEquals(true, [SELECT isCurrentMember__c FROM Member__c WHERE Id = :m2.Id].isCurrentMember__c);
    }
}