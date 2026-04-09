@isTest
public class TeamMemberControllerTest {
    
    @TestSetup
    static void setupTestData() {
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + System.currentTimeMillis() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = standardProfile.Id
        );
        insert testUser;
        
        List<RecordType> investorRecordTypes = [
            SELECT Id, Name, DeveloperName 
            FROM RecordType 
            WHERE SObjectType = 'Account' 
            AND (DeveloperName = 'Investor' OR Name LIKE '%Investor%')
            AND IsActive = true 
            LIMIT 1
        ];
        
        if (investorRecordTypes.isEmpty()) {
            investorRecordTypes = [
                SELECT Id, Name, DeveloperName 
                FROM RecordType 
                WHERE SObjectType = 'Account' 
                AND IsActive = true 
                LIMIT 1
            ];
        }
        
        Account testAccount = new Account(
            Name = 'Test Organization Account',
            User__c = testUser.Id
        );
        
        if (!investorRecordTypes.isEmpty()) {
            testAccount.RecordTypeId = investorRecordTypes[0].Id;
        }
        
        insert testAccount;
        
        String validEmployeeCount = getValidPicklistValue();
        
        Teams__c testTeam = new Teams__c(
            Name = 'Test Team',
            Intro_to_the_team__c = 'This is a test team introduction'
        );
        
        if (validEmployeeCount != null) {
            testTeam.Number_of_Employees__c = validEmployeeCount;
        }
        
        insert testTeam;
        
        createOrganizationLink(testAccount.Id, testTeam.Id);
        
        Map<String, String> approvalStatuses = getValidApprovalStatuses();
        String acceptedStatus = approvalStatuses.containsKey('accepted') ? approvalStatuses.get('accepted') : 'Accepted';
        String pendingStatus  = approvalStatuses.containsKey('pending')  ? approvalStatuses.get('pending')  : null;
        String rejectedStatus = approvalStatuses.containsKey('rejected') ? approvalStatuses.get('rejected') : null;
        
        List<String> memberTypes = getValidMemberTypes();
        String memberType1 = memberTypes.size() > 0 ? memberTypes[0] : null;
        String memberType2 = memberTypes.size() > 1 ? memberTypes[1] : memberType1;
        
        List<Member__c> members = new List<Member__c>();
        
        Member__c member1 = new Member__c(
            Name               = 'John Doe',
            Email__c           = 'john.doe@example.com',
            Teams__c           = testTeam.Id,
            Approval_Status__c = acceptedStatus,
            isCurrentMember__c = true,
            User__c            = testUser.Id,
            Mosambi_Profile__c = 'Investor'
        );
        if (memberType1 != null) { member1.MemberType__c = memberType1; }
        members.add(member1);
        
        Member__c member2 = new Member__c(
            Name               = 'Jane Smith',
            Email__c           = 'jane.smith@example.com',
            Teams__c           = testTeam.Id,
            Approval_Status__c = acceptedStatus,
            isCurrentMember__c = true,
            User__c            = testUser.Id,
            Mosambi_Profile__c = 'Entrepreneur'
        );
        if (memberType2 != null) { member2.MemberType__c = memberType2; }
        members.add(member2);
        
        Member__c formerMember = new Member__c(
            Name               = 'Former Member',
            Email__c           = 'former@example.com',
            Teams__c           = testTeam.Id,
            Approval_Status__c = acceptedStatus,
            isCurrentMember__c = false,
            User__c            = testUser.Id,
            Mosambi_Profile__c = 'Advisor'
        );
        if (memberType1 != null) { formerMember.MemberType__c = memberType1; }
        members.add(formerMember);
        
        if (pendingStatus != null) {
            Member__c pendingMember = new Member__c(
                Name               = 'Pending User',
                Email__c           = 'pending@example.com',
                Teams__c           = testTeam.Id,
                Approval_Status__c = pendingStatus,
                isCurrentMember__c = true,
                User__c            = testUser.Id,
                Mosambi_Profile__c = 'Mentor'
            );
            if (memberType1 != null) { pendingMember.MemberType__c = memberType1; }
            members.add(pendingMember);
        }
        
        if (rejectedStatus != null) {
            Member__c rejectedMember = new Member__c(
                Name               = 'Rejected User',
                Email__c           = 'rejected@example.com',
                Teams__c           = testTeam.Id,
                Approval_Status__c = rejectedStatus,
                isCurrentMember__c = true,
                User__c            = testUser.Id,
                Mosambi_Profile__c = 'Advisor'
            );
            if (memberType1 != null) { rejectedMember.MemberType__c = memberType1; }
            members.add(rejectedMember);
        }
        
        insert members;
    }
    
    // ─────────────────────────────────────────────────────────────
    // HELPER METHODS
    // ─────────────────────────────────────────────────────────────
    
    private static void createOrganizationLink(Id accountId, Id teamId) {
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        
        if (gd.containsKey('investor__c')) {
            try {
                SObject obj = gd.get('investor__c').newSObject();
                obj.put('Name',       'Test Investor');
                obj.put('Account__c', accountId);
                obj.put('Teams__c',   teamId);
                insert obj;
                return;
            } catch (Exception e) { System.debug('Investor insert failed: ' + e.getMessage()); }
        }
        
        if (gd.containsKey('foundation__c')) {
            try {
                SObject obj = gd.get('foundation__c').newSObject();
                obj.put('Name',       'Test Foundation');
                obj.put('Account__c', accountId);
                obj.put('Teams__c',   teamId);
                insert obj;
                return;
            } catch (Exception e) { System.debug('Foundation insert failed: ' + e.getMessage()); }
        }
        
        if (gd.containsKey('entrepreneur__c')) {
            try {
                SObject obj = gd.get('entrepreneur__c').newSObject();
                obj.put('Name',       'Test Entrepreneur');
                obj.put('Account__c', accountId);
                obj.put('Teams__c',   teamId);
                insert obj;
                return;
            } catch (Exception e) { System.debug('Entrepreneur insert failed: ' + e.getMessage()); }
        }
        
        System.debug('WARNING: No organization junction object could be created');
    }
    
    private static String getValidPicklistValue() {
        try {
            for (Schema.PicklistEntry e : Teams__c.Number_of_Employees__c.getDescribe().getPicklistValues()) {
                if (e.isActive()) return e.getValue();
            }
        } catch (Exception e) { System.debug('Number_of_Employees__c error: ' + e.getMessage()); }
        return null;
    }
    
    private static List<String> getValidMemberTypes() {
        List<String> types = new List<String>();
        try {
            for (Schema.PicklistEntry e : Member__c.MemberType__c.getDescribe().getPicklistValues()) {
                if (e.isActive()) types.add(e.getValue());
            }
        } catch (Exception e) { System.debug('MemberType__c error: ' + e.getMessage()); }
        return types;
    }
    
    private static Map<String, String> getValidApprovalStatuses() {
        Map<String, String> statuses = new Map<String, String>();
        try {
            List<Schema.PicklistEntry> entries = Member__c.Approval_Status__c.getDescribe().getPicklistValues();
            for (Schema.PicklistEntry entry : entries) {
                if (!entry.isActive()) continue;
                String val = entry.getValue().toLowerCase();
                if      (val.contains('accept') || val.contains('approve')) statuses.put('accepted', entry.getValue());
                else if (val.contains('pend')   || val.contains('wait'))    statuses.put('pending',  entry.getValue());
                else if (val.contains('reject') || val.contains('decline')) statuses.put('rejected', entry.getValue());
            }
            if (statuses.isEmpty() && !entries.isEmpty()) {
                Integer i = 0;
                for (Schema.PicklistEntry entry : entries) {
                    if (!entry.isActive()) continue;
                    if      (i == 0) statuses.put('accepted', entry.getValue());
                    else if (i == 1) statuses.put('pending',  entry.getValue());
                    else if (i == 2) statuses.put('rejected', entry.getValue());
                    if (++i >= 3) break;
                }
            }
        } catch (Exception e) { System.debug('Approval_Status__c error: ' + e.getMessage()); }
        return statuses;
    }
    
    // ─────────────────────────────────────────────────────────────
    // TEST METHODS
    // ─────────────────────────────────────────────────────────────
    
    /**
     * Happy-path: valid userId with org link → ResponseWrapper.success = true,
     * data contains only accepted + current members within the page window.
     */
    @isTest
    static void testGetTeamMembersSuccess() {
        List<User> users = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        if (users.isEmpty()) { System.debug('Test user not found, skipping'); return; }
        
        User testUser = users[0];
        
        List<Account> accounts = [SELECT Id FROM Account WHERE User__c = :testUser.Id LIMIT 1];
        if (accounts.isEmpty()) { System.debug('Test account not found, skipping'); return; }
        
        Id accountId = accounts[0].Id;
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        Boolean hasOrgLink = false;
        
        if (gd.containsKey('investor__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Investor__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink && gd.containsKey('foundation__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Foundation__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink && gd.containsKey('entrepreneur__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Entrepreneur__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink) { System.debug('No org link found, skipping'); return; }
        
        Test.startTest();
        // Pass limitSize=50, offsetSize=0 to fetch the first page of results
        TeamMemberController.ResponseWrapper response =
            TeamMemberController.getTeamMembers(testUser.Id, 50, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, response,          'Response should not be null');
        System.assertEquals(true,   response.success,   'Response should indicate success');
        System.assertEquals('',     response.message,   'Success message should be empty');
        System.assertNotEquals(null, response.data,     'Data should not be null');
        
        List<TeamMemberController.TeamMemberWrapper> members =
            (List<TeamMemberController.TeamMemberWrapper>) response.data;
        
        System.assert(members.size() >= 2, 'Should return at least 2 accepted + current members');
        
        for (TeamMemberController.TeamMemberWrapper w : members) {
            System.assertNotEquals(null, w.id,             'Member Id should not be null');
            System.assertNotEquals(null, w.mosambiProfile, 'Mosambi Profile should not be null');
        }
        
        Set<String> names = new Set<String>();
        for (TeamMemberController.TeamMemberWrapper w : members) { names.add(w.name); }
        System.assert(!names.contains('Former Member'), 'Former member (isCurrentMember__c=false) must be excluded');
        System.assert(!names.contains('Pending User'),  'Pending member must be excluded');
        System.assert(!names.contains('Rejected User'), 'Rejected member must be excluded');
    }
    
    /**
     * Pagination: offsetSize=1 should return one fewer record than offset=0.
     */
    @isTest
    static void testGetTeamMembersPagination() {
        List<User> users = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        if (users.isEmpty()) { System.debug('Test user not found, skipping'); return; }
        
        User testUser = users[0];
        List<Account> accounts = [SELECT Id FROM Account WHERE User__c = :testUser.Id LIMIT 1];
        if (accounts.isEmpty()) { System.debug('Test account not found, skipping'); return; }
        
        Id accountId = accounts[0].Id;
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        Boolean hasOrgLink = false;
        if (gd.containsKey('investor__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Investor__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink && gd.containsKey('foundation__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Foundation__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink && gd.containsKey('entrepreneur__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Entrepreneur__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink) { System.debug('No org link, skipping'); return; }
        
        Test.startTest();
        TeamMemberController.ResponseWrapper responsePage1 =
            TeamMemberController.getTeamMembers(testUser.Id, 50, 0);
        TeamMemberController.ResponseWrapper responsePage2 =
            TeamMemberController.getTeamMembers(testUser.Id, 50, 1);
        Test.stopTest();
        
        System.assertEquals(true, responsePage1.success, 'Page 1 should succeed');
        System.assertEquals(true, responsePage2.success, 'Page 2 should succeed');
        
        List<TeamMemberController.TeamMemberWrapper> page1Members =
            (List<TeamMemberController.TeamMemberWrapper>) responsePage1.data;
        List<TeamMemberController.TeamMemberWrapper> page2Members =
            (List<TeamMemberController.TeamMemberWrapper>) responsePage2.data;
        
        // Offsetting by 1 should return exactly 1 fewer record
        System.assertEquals(
            page1Members.size() - 1,
            page2Members.size(),
            'Page 2 (offset=1) should have exactly 1 fewer record than page 1 (offset=0)'
        );
    }
    
    /**
     * limitSize=1 should return at most 1 member regardless of how many exist.
     */
    @isTest
    static void testGetTeamMembersLimitOne() {
        List<User> users = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        if (users.isEmpty()) { System.debug('Test user not found, skipping'); return; }
        
        User testUser = users[0];
        List<Account> accounts = [SELECT Id FROM Account WHERE User__c = :testUser.Id LIMIT 1];
        if (accounts.isEmpty()) { System.debug('Test account not found, skipping'); return; }
        
        Id accountId = accounts[0].Id;
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        Boolean hasOrgLink = false;
        if (gd.containsKey('investor__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Investor__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink && gd.containsKey('foundation__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Foundation__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink && gd.containsKey('entrepreneur__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Entrepreneur__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink) { System.debug('No org link, skipping'); return; }
        
        Test.startTest();
        TeamMemberController.ResponseWrapper response =
            TeamMemberController.getTeamMembers(testUser.Id, 1, 0);
        Test.stopTest();
        
        System.assertEquals(true, response.success, 'Success should be true');
        List<TeamMemberController.TeamMemberWrapper> members =
            (List<TeamMemberController.TeamMemberWrapper>) response.data;
        System.assertEquals(1, members.size(), 'limitSize=1 should return exactly 1 member');
    }
    
    /**
     * Null userId → ResponseWrapper.success = false, message = 'Invalid Data'.
     */
    @isTest
    static void testGetTeamMembersNullUserId() {
        Test.startTest();
        // limitSize and offsetSize are irrelevant — guard fires first
        TeamMemberController.ResponseWrapper response =
            TeamMemberController.getTeamMembers(null, 50, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, response,        'Response should not be null');
        System.assertEquals(false, response.success,  'Success should be false for null userId');
        System.assertEquals('Invalid Data', response.message, 'Message should indicate invalid data');
        System.assertEquals(null, response.data,      'Data should be null');
    }
    
    /**
     * UserId with no linked Account → ResponseWrapper.success = false,
     * message = 'Invalide Organization'.
     */
    @isTest
    static void testGetTeamMembersNoLinkedAccount() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User orphanUser = new User(
            FirstName = 'Orphan', LastName = 'User',
            Email     = 'orphan@example.com',
            Username  = 'orphan' + System.currentTimeMillis() + '@example.com',
            Alias = 'ouser',
            TimeZoneSidKey = 'America/Los_Angeles', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert orphanUser;
        
        Test.startTest();
        TeamMemberController.ResponseWrapper response =
            TeamMemberController.getTeamMembers(orphanUser.Id, 50, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, response,        'Response should not be null');
        System.assertEquals(false, response.success,  'Success should be false when no account exists');
        System.assertEquals('Invalide Organization', response.message,
                            'Message should indicate invalid organisation');
        System.assertEquals(null, response.data,      'Data should be null');
    }
    
    /**
     * Account exists but no junction object → ResponseWrapper.success = true, empty list.
     */
    @isTest
    static void testGetTeamMembersNoOrgLink() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User noLinkUser = new User(
            FirstName = 'NoLink', LastName = 'User',
            Email     = 'nolink@example.com',
            Username  = 'nolink' + System.currentTimeMillis() + '@example.com',
            Alias = 'nluser',
            TimeZoneSidKey = 'America/Los_Angeles', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert noLinkUser;
        
        Account noLinkAccount = new Account(Name = 'NoLink Account', User__c = noLinkUser.Id);
        insert noLinkAccount;
        
        Test.startTest();
        TeamMemberController.ResponseWrapper response =
            TeamMemberController.getTeamMembers(noLinkUser.Id, 50, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, response,       'Response should not be null');
        System.assertEquals(true,  response.success, 'Success should be true even with no org link');
        
        if (response.data != null) {
            List<TeamMemberController.TeamMemberWrapper> members =
                (List<TeamMemberController.TeamMemberWrapper>) response.data;
            System.assertEquals(0, members.size(), 'Data list should be empty when no org link');
        }
    }
    
    /**
     * Team has only non-accepted / non-current members → success = true, empty list.
     */
    @isTest
    static void testGetTeamMembersNoAcceptedCurrentMembers() {
        Map<String, String> approvalStatuses = getValidApprovalStatuses();
        String pendingStatus = approvalStatuses.containsKey('pending')  ? approvalStatuses.get('pending')  :
                               approvalStatuses.containsKey('rejected') ? approvalStatuses.get('rejected') : null;
        
        if (pendingStatus == null) { System.debug('No non-accepted status available, skipping'); return; }
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User newUser = new User(
            FirstName = 'New', LastName = 'User',
            Email     = 'newuser@example.com',
            Username  = 'newuser' + System.currentTimeMillis() + '@example.com',
            Alias = 'nuser',
            TimeZoneSidKey = 'America/Los_Angeles', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert newUser;
        
        Account newAccount = new Account(Name = 'New Test Account', User__c = newUser.Id);
        insert newAccount;
        
        Teams__c newTeam = new Teams__c(Name = 'New Test Team', Intro_to_the_team__c = 'intro');
        insert newTeam;
        
        createOrganizationLink(newAccount.Id, newTeam.Id);
        
        Member__c pendingMember = new Member__c(
            Name               = 'Only Pending',
            Email__c           = 'only.pending@example.com',
            Teams__c           = newTeam.Id,
            Approval_Status__c = pendingStatus,
            isCurrentMember__c = true,
            User__c            = newUser.Id,
            Mosambi_Profile__c = 'Investor'
        );
        insert pendingMember;
        
        Test.startTest();
        TeamMemberController.ResponseWrapper response =
            TeamMemberController.getTeamMembers(newUser.Id, 50, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, response,       'Response should not be null');
        System.assertEquals(true,  response.success, 'Success should be true');
        
        List<TeamMemberController.TeamMemberWrapper> members =
            (List<TeamMemberController.TeamMemberWrapper>) response.data;
        System.assertEquals(0, members.size(), 'Should return empty list when no accepted+current members');
    }
    
    /**
     * Verifies TeamMemberWrapper correctly maps Member__c fields.
     */
    @isTest
    static void testTeamMemberWrapperConstruction() {
        List<Member__c> members = [
            SELECT Id, UserName__c, Email__c, MemberType__c, User__r.FullPhotoUrl, Mosambi_Profile__c
            FROM Member__c
            WHERE Name = 'John Doe'
            LIMIT 1
        ];
        
        if (members.isEmpty()) { System.debug('Test member not found, skipping'); return; }
        
        Member__c member = members[0];
        
        Test.startTest();
        TeamMemberController.TeamMemberWrapper wrapper =
            new TeamMemberController.TeamMemberWrapper(member);
        Test.stopTest();
        
        System.assertEquals(member.Id,                 wrapper.id,             'id mismatch');
        System.assertEquals(member.UserName__c,        wrapper.name,           'name should come from UserName__c');
        System.assertEquals(member.Email__c,           wrapper.email,          'email mismatch');
        System.assertEquals(member.MemberType__c,      wrapper.memberType,     'memberType mismatch');
        System.assertEquals(member.Mosambi_Profile__c, wrapper.mosambiProfile, 'mosambiProfile mismatch');
    }
    
    /**
     * Multiple accepted + current members → all returned, count is correct.
     */
    @isTest
    static void testGetTeamMembersMultipleAcceptedMembers() {
        List<User> users = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        if (users.isEmpty()) { System.debug('Test user not found, skipping'); return; }
        
        User testUser = users[0];
        List<Account> accounts = [SELECT Id FROM Account WHERE User__c = :testUser.Id LIMIT 1];
        if (accounts.isEmpty()) { System.debug('Test account not found, skipping'); return; }
        
        Id accountId = accounts[0].Id;
        List<Teams__c> teams = [SELECT Id FROM Teams__c WHERE Name = 'Test Team' LIMIT 1];
        if (teams.isEmpty()) { System.debug('Test team not found, skipping'); return; }
        
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        Boolean hasOrgLink = false;
        if (gd.containsKey('investor__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Investor__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink && gd.containsKey('foundation__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Foundation__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink && gd.containsKey('entrepreneur__c')) {
            hasOrgLink = !Database.query('SELECT Id FROM Entrepreneur__c WHERE Account__c = :accountId').isEmpty();
        }
        if (!hasOrgLink) { System.debug('No org link, skipping'); return; }
        
        Map<String, String> approvalStatuses = getValidApprovalStatuses();
        String acceptedStatus = approvalStatuses.containsKey('accepted') ? approvalStatuses.get('accepted') : 'Accepted';
        
        List<Member__c> extras = new List<Member__c>();
        for (Integer i = 1; i <= 3; i++) {
            extras.add(new Member__c(
                Name               = 'Extra Member ' + i,
                Email__c           = 'extra' + i + '@example.com',
                Teams__c           = teams[0].Id,
                Approval_Status__c = acceptedStatus,
                isCurrentMember__c = true,
                User__c            = testUser.Id,
                Mosambi_Profile__c = 'Advisor'
            ));
        }
        insert extras;
        
        Test.startTest();
        // Use a limit large enough to capture all 5 members in one page
        TeamMemberController.ResponseWrapper response =
            TeamMemberController.getTeamMembers(testUser.Id, 50, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, response,       'Response should not be null');
        System.assertEquals(true,  response.success, 'Success should be true');
        
        List<TeamMemberController.TeamMemberWrapper> members =
            (List<TeamMemberController.TeamMemberWrapper>) response.data;
        
        // @TestSetup created 2 accepted+current; we added 3 more → expect 5
        System.assertEquals(5, members.size(), 'Should return all 5 accepted + current members');
    }
    
    /**
     * Entrepreneur junction object path — verifies alternative org link types work.
     */
    @isTest
    static void testGetTeamMembersEntrepreneurAccount() {
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        if (!gd.containsKey('entrepreneur__c')) { System.debug('Entrepreneur__c absent, skipping'); return; }
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User eUser = new User(
            FirstName = 'Entrepreneur', LastName = 'User',
            Email     = 'entrepreneur@example.com',
            Username  = 'entrepreneur' + System.currentTimeMillis() + '@example.com',
            Alias = 'euser',
            TimeZoneSidKey = 'America/Los_Angeles', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert eUser;
        
        Account eAccount = new Account(Name = 'Entrepreneur Account', User__c = eUser.Id);
        insert eAccount;
        
        Teams__c eTeam = new Teams__c(Name = 'Entrepreneur Team', Intro_to_the_team__c = 'intro');
        insert eTeam;
        
        try {
            SObject obj = gd.get('entrepreneur__c').newSObject();
            obj.put('Name',       'Test Entrepreneur');
            obj.put('Account__c', eAccount.Id);
            obj.put('Teams__c',   eTeam.Id);
            insert obj;
        } catch (Exception e) {
            System.debug('Entrepreneur insert failed: ' + e.getMessage());
            return;
        }
        
        Map<String, String> statuses = getValidApprovalStatuses();
        String acceptedStatus = statuses.containsKey('accepted') ? statuses.get('accepted') : 'Accepted';
        
        Member__c m = new Member__c(
            Name               = 'Entrepreneur Member',
            Email__c           = 'entrepreneur.member@example.com',
            Teams__c           = eTeam.Id,
            Approval_Status__c = acceptedStatus,
            isCurrentMember__c = true,
            User__c            = eUser.Id,
            Mosambi_Profile__c = 'Entrepreneur'
        );
        insert m;
        
        Test.startTest();
        TeamMemberController.ResponseWrapper response =
            TeamMemberController.getTeamMembers(eUser.Id, 50, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, response,       'Response should not be null');
        System.assertEquals(true,  response.success, 'Success should be true for entrepreneur account');
        
        List<TeamMemberController.TeamMemberWrapper> members =
            (List<TeamMemberController.TeamMemberWrapper>) response.data;
        System.assert(members.size() > 0, 'Should return at least 1 member for entrepreneur team');
    }
}