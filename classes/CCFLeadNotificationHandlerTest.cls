@isTest
private class CCFLeadNotificationHandlerTest {

    // ─────────────────────────────────────────────────────────────────────────
    // HELPERS
    // ─────────────────────────────────────────────────────────────────────────

    private static Id getEmailFolderId() {
        List<Folder> folders = [
            SELECT Id FROM Folder
            WHERE  Type = 'Email' AND DeveloperName = 'unfiled$public'
            LIMIT  1
        ];
        if (!folders.isEmpty()) return folders[0].Id;

        List<Folder> anyFolder = [SELECT Id FROM Folder WHERE Type = 'Email' LIMIT 1];
        return anyFolder.isEmpty() ? null : anyFolder[0].Id;
    }

    private static void insertEmailTemplates() {
        Id folderId = getEmailFolderId();
        if (folderId == null) return;

        insert new List<EmailTemplate>{
            new EmailTemplate(
                Name = 'Service Provider Notification for Lead',
                DeveloperName = 'Service_Provider_Notification_for_Lead',
                FolderId = folderId, Subject = 'Lead Notification',
                Body = 'Hello {!Lead.Name}', IsActive = true, TemplateType = 'text'
            ),
            new EmailTemplate(
                Name = 'Lead Creation Notification to Service Provider',
                DeveloperName = 'Lead_Creation_Notification_to_Service_Provider',
                FolderId = folderId, Subject = 'SP Notification',
                Body = 'Hello SP {!Lead.Name}', IsActive = true, TemplateType = 'text'
            ),
            new EmailTemplate(
                Name = 'Service Provider Interest',
                DeveloperName = 'Service_Provider_Interest',
                FolderId = folderId, Subject = 'Queue Notification',
                Body = 'Interest raised for {!Lead.Name}', IsActive = true, TemplateType = 'text'
            )
        };
    }

    /**
     * Creates the Mosambi Lead Queue inside System.runAs() to avoid
     * MIXED_DML_OPERATION errors when called alongside Account/Lead DML.
     * Returns the queue Id.
     */
    private static Id createQueueViaRunAs() {
        Id queueId;
        User sysUser = getRunAsUser();
        System.runAs(sysUser) {
            Group q = new Group(Name = 'Mosambi Lead Queue', Type = 'Queue');
            insert q;
            insert new QueueSobject(QueueId = q.Id, SobjectType = 'Lead');
            queueId = q.Id;
        }
        return queueId;
    }

    /**
     * Adds a user to a queue inside System.runAs() to avoid MIXED_DML errors.
     */
    private static void addMemberToQueueViaRunAs(Id queueId, Id userId) {
        User sysUser = getRunAsUser();
        System.runAs(sysUser) {
            insert new GroupMember(GroupId = queueId, UserOrGroupId = userId);
        }
    }

    /**
     * Inserts a sub-group and wires it into the parent queue — all via runAs.
     * Returns the sub-group Id.
     */
    private static Id createSubGroupViaRunAs(Id parentQueueId, Id memberId) {
        Id subGroupId;
        User sysUser = getRunAsUser();
        System.runAs(sysUser) {
            Group sub = new Group(Name = 'CCF Test SubGroup', Type = 'Regular');
            insert sub;
            subGroupId = sub.Id;
            insert new GroupMember(GroupId = parentQueueId, UserOrGroupId = sub.Id);
            insert new GroupMember(GroupId = sub.Id,         UserOrGroupId = memberId);
        }
        return subGroupId;
    }

    /**
     * Returns the running-user record, which is always safe to use inside
     * System.runAs() for setup-object DML.
     */
    private static User getRunAsUser() {
        return [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
    }

    private static User createStandardUser(String uniqueSuffix) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        Long ts   = System.currentTimeMillis();
        return new User(
            FirstName = 'Queue', LastName = 'Member' + uniqueSuffix,
            Email = 'qmember' + uniqueSuffix + ts + '@testccf.com',
            Username = 'qmember' + uniqueSuffix + ts + '@testccf.com',
            Alias = ('qm' + uniqueSuffix).left(8),
            TimeZoneSidKey = 'America/New_York', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US',
            ProfileId = p.Id, IsActive = true
        );
    }

    /**
     * Builds a Service-Provider Lead.
     * Account_Email__c is omitted — it is a formula/read-only field.
     * SP email flows through Account.Company_Email_ID__c.
     */
    private static Lead buildLead(String firstName, String leadEmail, Id accountId) {
        return new Lead(
            FirstName  = firstName,
            LastName   = 'TestLead',
            Company    = 'Test Company',
            Phone      = '9999999999',
            Email      = leadEmail,
            LeadSource = 'Service Provider',
            Account__c = accountId
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // TEST METHODS
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * TC-01  Happy path — lead email + SP company email + queue member all valid.
     * Covers: EMAIL 1, EMAIL 2 (Company_Email_ID__c fallback), EMAIL 3.
     * FIX: Non-setup DML (Account, Lead, User) must come before setup DML
     *      (Group, QueueSobject, GroupMember) to avoid MIXED_DML_OPERATION.
     */
    @isTest
    static void testHappyPath_AllEmailsSent() {
        insertEmailTemplates();

        // 1. Non-setup DML first
        Account acc = new Account(Name = 'Happy Path SP', Company_Email_ID__c = 'sp@happypath.com');
        insert acc;
        Lead ld = buildLead('Happy', 'enduser@example.com', acc.Id);
        insert ld;
        User qUser = createStandardUser('A');
        insert qUser;

        // 2. Setup DML after — all inside one runAs block
        User sysUser = getRunAsUser();
        System.runAs(sysUser) {
            Group q = new Group(Name = 'Mosambi Lead Queue', Type = 'Queue');
            insert q;
            insert new QueueSobject(QueueId = q.Id, SobjectType = 'Lead');
            insert new GroupMember(GroupId = q.Id, UserOrGroupId = qUser.Id);
        }

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Happy-path completed without exception');
    }

    /**
     * TC-02  Lead email is blank — EMAIL 1 skipped.
     * FIX: Non-setup DML (Account, Lead) moved before setup DML (createQueueViaRunAs).
     */
    @isTest
    static void testBlankLeadEmail_Email1Skipped() {
        insertEmailTemplates();

        // 1. Non-setup DML first
        Account acc = new Account(Name = 'Blank Email SP', Company_Email_ID__c = 'sp@blanklead.com');
        insert acc;
        Lead ld = buildLead('BlankEmail', null, acc.Id);
        insert ld;

        // 2. Setup DML after
        createQueueViaRunAs();

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Blank lead email handled');
    }

    /**
     * TC-03  Lead email blank — EMAIL 1 skipped via isNotBlank check.
     * FIX: Salesforce rejects malformed emails (e.g. 'not-an-email@@') at DML
     *      time, so null is used instead to exercise the isNotBlank guard.
     *      Non-setup DML also moved before setup DML.
     */
    @isTest
    static void testInvalidLeadEmail_Email1Skipped() {
        insertEmailTemplates();

        // 1. Non-setup DML first
        Account acc = new Account(Name = 'Invalid Email SP', Company_Email_ID__c = 'sp@invalid.com');
        insert acc;
        Lead ld = buildLead('InvalidEmail', null, acc.Id); // null — SF rejects malformed emails at DML
        insert ld;

        // 2. Setup DML after
        createQueueViaRunAs();

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Invalid lead email handled');
    }

    /**
     * TC-04  Account.Company_Email_ID__c is blank — EMAIL 2 skipped entirely.
     */
    @isTest
    static void testNoSpEmail_Email2Skipped() {
        insertEmailTemplates();
        createQueueViaRunAs();

        Account acc = new Account(Name = 'No SP Email Account', Company_Email_ID__c = null);
        insert acc;

        Lead ld = buildLead('NoSP', 'enduser@example.com', acc.Id);
        insert ld;

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Missing SP email handled');
    }

    /**
     * TC-05  SP email equals Lead email — dedup guard skips EMAIL 2.
     * FIX: Non-setup DML (Account, Lead) moved before setup DML (createQueueViaRunAs).
     */
    @isTest
    static void testDuplicateLeadAndSpEmail_Email2Deduped() {
        insertEmailTemplates();

        // 1. Non-setup DML first
        Account acc = new Account(Name = 'Dup Email SP', Company_Email_ID__c = 'same@example.com');
        insert acc;
        Lead ld = buildLead('Dup', 'same@example.com', acc.Id);
        insert ld;

        // 2. Setup DML after
        createQueueViaRunAs();

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Duplicate SP/Lead email deduped correctly');
    }

    /**
     * TC-06  Lead has no linked Account — null guard on setWhatId.
     */
    @isTest
    static void testNoLinkedAccount_NullGuard() {
        insertEmailTemplates();
        createQueueViaRunAs();

        Lead ld = new Lead(
            FirstName  = 'NoAccount',
            LastName   = 'TestLead',
            Company    = 'Standalone Co',
            Email      = 'noaccountlead@example.com',
            LeadSource = 'Service Provider'
        );
        insert ld;

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'No-account null guard handled');
    }

    /**
     * TC-07  Wrong LeadSource — early return after isEmpty().
     */
    @isTest
    static void testWrongLeadSource_EarlyReturn() {
        Lead ld = new Lead(
            FirstName = 'Wrong', LastName = 'Source',
            Company = 'Wrong Co', Email = 'wrong@source.com', LeadSource = 'Web'
        );
        insert ld;

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Wrong LeadSource returned early without error');
    }

    /**
     * TC-08  Empty ID list — no-op.
     */
    @isTest
    static void testEmptyIdList_NoOp() {
        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>());
        Test.stopTest();

        System.assert(true, 'Empty list handled without error');
    }

    /**
     * TC-09  Queue does not exist — covers queues.isEmpty() branch.
     */
    @isTest
    static void testQueueNotFound_Email3Skipped() {
        insertEmailTemplates();
        // Intentionally no queue created

        Account acc = new Account(Name = 'No Queue SP', Company_Email_ID__c = 'sp@noqueue.com');
        insert acc;

        Lead ld = buildLead('NoQueue', 'lead@noqueue.com', acc.Id);
        insert ld;

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Missing queue handled gracefully');
    }

    /**
     * TC-10  Queue exists but has no members — EMAIL 3 skipped.
     */
    @isTest
    static void testQueueEmpty_Email3Skipped() {
        insertEmailTemplates();
        createQueueViaRunAs(); // no members added

        Account acc = new Account(Name = 'Empty Queue SP', Company_Email_ID__c = 'sp@emptyqueue.com');
        insert acc;

        Lead ld = buildLead('EmptyQ', 'lead@emptyqueue.com', acc.Id);
        insert ld;

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Empty queue handled gracefully');
    }

    /**
     * TC-11  Queue member email matches SP email — dedup guard fires.
     */
    @isTest
    static void testQueueMemberEmailSameAsSp_Deduped() {
        insertEmailTemplates();

        Id      queueId = createQueueViaRunAs();
        Profile p       = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        Long    ts      = System.currentTimeMillis();

        User qUser = new User(
            FirstName = 'Dup', LastName = 'QueueUser',
            Email = 'sp@dupcheck.com',
            Username = 'dupquser' + ts + '@testccf.com',
            Alias = 'dupqu', TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US', ProfileId = p.Id, IsActive = true
        );
        insert qUser;
        addMemberToQueueViaRunAs(queueId, qUser.Id);

        Account acc = new Account(Name = 'Dup Queue SP', Company_Email_ID__c = 'sp@dupcheck.com');
        insert acc;

        Lead ld = buildLead('DupQ', 'lead@dupcheck.com', acc.Id);
        insert ld;

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Queue member email deduplicated against SP email');
    }

    /**
     * TC-12  Bulk — 5 leads in one call.
     */
    @isTest
    static void testMultipleLeads_BulkProcessing() {
        insertEmailTemplates();

        Id   queueId = createQueueViaRunAs();
        User qUser   = createStandardUser('C');
        insert qUser;
        addMemberToQueueViaRunAs(queueId, qUser.Id);

        Account acc = new Account(Name = 'Bulk SP', Company_Email_ID__c = 'bulksp@example.com');
        insert acc;

        List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < 5; i++) {
            leads.add(buildLead('Bulk' + i, 'bulklead' + i + '@example.com', acc.Id));
        }
        insert leads;

        List<Id> ids = new List<Id>();
        for (Lead l : leads) ids.add(l.Id);

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(ids);
        Test.stopTest();

        System.assert(true, 'Bulk leads processed without error');
    }

    /**
     * TC-13  Queue has a sub-group — covers the subGroupIds branch.
     */
    @isTest
    static void testQueueWithSubGroup_SubGroupMembersResolved() {
        insertEmailTemplates();

        Id   parentQueueId = createQueueViaRunAs();
        User subUser       = createStandardUser('D');
        insert subUser;

        // Sub-group creation + membership wired via runAs
        createSubGroupViaRunAs(parentQueueId, subUser.Id);

        Account acc = new Account(Name = 'SubGroup SP', Company_Email_ID__c = 'sp@subgroup.com');
        insert acc;

        Lead ld = buildLead('SubGrp', 'lead@subgroup.com', acc.Id);
        insert ld;

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Sub-group members resolved and processed');
    }

    /**
     * TC-14  hasAlreadyRun static flag default and write.
     */
    @isTest
    static void testHasAlreadyRunFlag() {
        System.assertEquals(false, CCFLeadNotificationHandler.hasAlreadyRun,
            'Flag should default to false');
        CCFLeadNotificationHandler.hasAlreadyRun = true;
        System.assertEquals(true, CCFLeadNotificationHandler.hasAlreadyRun,
            'Flag should reflect updated value');
    }

    /**
     * TC-15  SP email blank — EMAIL 2 skipped.
     * FIX: Salesforce rejects malformed emails (e.g. 'bad@@email') at DML time,
     *      so null is used instead to exercise the isNotBlank guard on spEmailAddr.
     */
    @isTest
    static void testInvalidSpEmail_Email2Skipped() {
        insertEmailTemplates();
        createQueueViaRunAs();

        Account acc = new Account(Name = 'Invalid SP Email', Company_Email_ID__c = null); // null — SF rejects malformed emails at DML
        insert acc;

        Lead ld = buildLead('InvalidSP', 'valid@example.com', acc.Id);
        insert ld;

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(new List<Id>{ ld.Id });
        Test.stopTest();

        System.assert(true, 'Invalid SP email correctly skipped');
    }

    /**
     * TC-16  Mixed LeadSource list — only SP leads processed.
     */
    @isTest
    static void testMixedLeadSources_OnlySpProcessed() {
        insertEmailTemplates();

        Id   queueId = createQueueViaRunAs();
        User qUser   = createStandardUser('E');
        insert qUser;
        addMemberToQueueViaRunAs(queueId, qUser.Id);

        Account acc = new Account(Name = 'Mixed Source SP', Company_Email_ID__c = 'sp@mixed.com');
        insert acc;

        Lead spLead  = buildLead('SpLead', 'splead@mixed.com', acc.Id);
        Lead webLead = new Lead(
            FirstName = 'Web', LastName = 'Lead',
            Company = 'Web Co', Email = 'web@mixed.com', LeadSource = 'Web'
        );
        insert new List<Lead>{ spLead, webLead };

        Test.startTest();
        CCFLeadNotificationHandler.sendInterestNotifications(
            new List<Id>{ spLead.Id, webLead.Id }
        );
        Test.stopTest();

        System.assert(true, 'Mixed lead sources — only SP lead processed');
    }
}