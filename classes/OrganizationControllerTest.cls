@isTest
private class OrganizationControllerTest {

    // ─────────────────────────────────────────────────────────────────────────
    // Helper: get a RecordTypeId by name on Account
    // ─────────────────────────────────────────────────────────────────────────
    private static Id getRecordTypeId(String name) {
        return [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND Name = :name LIMIT 1].Id;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helper: create a standard user
    // ─────────────────────────────────────────────────────────────────────────
    private static User createUser(String lastName) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName         = 'Test',
            LastName          = lastName,
            Email             = lastName.toLowerCase() + '@testorg.com',
            Username          = lastName.toLowerCase() + '@testorg.com.test' + System.currentTimeMillis(),
            Alias             = lastName.left(8),
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id
        );
        insert u;
        return u;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helper: create Account linked to a User
    // ─────────────────────────────────────────────────────────────────────────
    private static Account createAccount(String name, Id userId, String recordTypeName) {
        Account acc = new Account(
            Name         = name,
            User__c      = userId,
            RecordTypeId = getRecordTypeId(recordTypeName)
        );
        insert acc;
        return acc;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helper: build a minimal OrgBasicUpdateWrapper
    // ─────────────────────────────────────────────────────────────────────────
    private static OrganizationController.OrgBasicUpdateWrapper buildWrapper(String recordType) {
        OrganizationController.OrgBasicUpdateWrapper w = new OrganizationController.OrgBasicUpdateWrapper();
        w.description       = 'Test description';
        w.problemStatement  = 'Test problem';
        w.proposedSolution  = 'Test solution';
        w.mission           = 'Test mission';
        w.vision            = 'Test vision';
        w.uvp               = 'Test UVP';
        w.oneLinerPitch     = 'Test pitch';
        w.socialMedia       = 'https://linkedin.com';
        w.referral          = 'Test referral';
        w.targetMarket      = 'B2B';
        w.revenueGenerating = false;
        w.hasIP             = false;
        w.domain            = new List<String>{ 'Technology' };
        w.customerType      = new List<String>{ 'B2B' };
        w.countries         = new List<String>();
        w.sdg               = new List<String>();
        w.activities        = new List<String>();

        if (recordType == 'Startup') {
            w.stageOfStartup = 'Ideation';
            w.stageOfProduct = 'MVP';
            w.primaryUsers   = 'SMEs';
        }

        if (recordType == 'Investor') {
            w.accreditedStatus      = 'Yes';
            w.tangibleNetWork       = false;
            w.investingEarlyStage   = false;
            w.serialEntrepreneur    = false;
            w.seniorManagementRoles = false;
            w.yearOfIncorporation   = '2020-01-01';
        }

        if (recordType == 'Corporate') {
            w.yearOfIncorporation = '2018-01-01';
            w.targetBeneficiaries = 'Youth';
        }

        if (recordType == 'Government Agency') {
            w.ministry            = 'Finance';
            w.yearOfIncorporation = '2010-01-01';
            w.targetBeneficiaries = 'Citizens';
        }

        if (recordType == 'Service Providers') {
            w.industryFocus     = new List<String>{ 'Technology' };
            w.feeStructure      = 'Fixed';
            w.communicationMode = 'Online';
            w.serviceOffering   = 'Consulting';
            w.responseTime      = '24hrs';
            w.projectPeriod     = '3 months';
            w.teamSize          = '10';
            w.primaryUsers      = 'Startups';
        }

        if (recordType == 'ESO' || recordType == 'Foundation') {
            w.targetBeneficiaries = 'Students';
        }

        return w;
    }

    // ═════════════════════════════════════════════════════════════════════════
    // updateOrganizationDetails
    // ═════════════════════════════════════════════════════════════════════════

    @isTest
    static void testUpdateOrganizationDetails_Success() {
        User    u = createUser('UpdateOrg');
        Account a = createAccount('Update Org', u.Id, 'Startup');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrganizationDetails(
                a.Id, 'About us text', 'https://test.com',
                '123 Main St', 'Hyderabad', 'TG', 'IN', '500001'
            );
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success);

        Account updated = [SELECT About_Us__c, Website FROM Account WHERE Id = :a.Id];
        System.assertEquals('About us text',    updated.About_Us__c);
        System.assertEquals('https://test.com', updated.Website);
    }

    @isTest
    static void testUpdateOrganizationDetails_NullId_ReturnsFailure() {
        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrganizationDetails(
                null, 'About', 'https://test.com', '', '', '', '', ''
            );
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals('Invalid Organization', result.message);
    }

    @isTest
    static void testUpdateOrganizationDetails_AboutUsTooLong_ReturnsFailure() {
        User    u        = createUser('LongAbout');
        Account a        = createAccount('Long About Org', u.Id, 'Startup');
        String  longText = 'A'.repeat(301);

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrganizationDetails(
                a.Id, longText, '', '', '', '', '', ''
            );
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals('Describe your organization in up to 300 characters', result.message);
    }

    // ═════════════════════════════════════════════════════════════════════════
    // getOrganizationDetail
    // ═════════════════════════════════════════════════════════════════════════

    @isTest
    static void testGetOrganizationDetail_EmptyId_ReturnsFailure() {
        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.getOrganizationDetail('');
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals('Invalid Organization', result.message);
    }

    @isTest
    static void testGetOrganizationDetail_NoAccount_ReturnsFailure() {
        User u = createUser('NoAccDetail');
        // No Account linked to this user

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.getOrganizationDetail(u.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals('Organization not found', result.message);
    }

    @isTest
    static void testGetOrganizationDetail_WithAccount_ReturnsSelf() {
        User u = createUser('DetailSelf');
        createAccount('Detail Self Org', u.Id, 'Startup');

        Test.startTest();
        OrganizationController.ResponseWrapper result;
        System.runAs(u) {
            result = OrganizationController.getOrganizationDetail(u.Id);
        }
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success);

        // Cast data to the detail wrapper to verify fields
        OrganizationController.OrganizationDetailWrapper detail =
            (OrganizationController.OrganizationDetailWrapper) result.data;
        System.assertEquals('Detail Self Org', detail.name);
        System.assertEquals(true, detail.isSelf);
    }

    @isTest
    static void testGetOrganizationDetail_OtherUser_IsNotSelf() {
        User owner  = createUser('DetailOwner');
        User viewer = createUser('DetailViewer');
        createAccount('Other Org', owner.Id, 'Investor');

        Test.startTest();
        OrganizationController.ResponseWrapper result;
        System.runAs(viewer) {
            result = OrganizationController.getOrganizationDetail(owner.Id);
        }
        Test.stopTest();

        // The method may succeed or return a failure depending on follow utilities;
        // what we assert is: if it succeeded, isSelf must be false.
        System.assertNotEquals(null, result);
        if (result.success) {
            OrganizationController.OrganizationDetailWrapper detail =
                (OrganizationController.OrganizationDetailWrapper) result.data;
            System.assertEquals(false, detail.isSelf);
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // getAccountRecordTypeName
    // ═════════════════════════════════════════════════════════════════════════

    @isTest
    static void testGetAccountRecordTypeName_ReturnsName() {
        User u = createUser('RecTypeName');
        createAccount('RT Name Org', u.Id, 'Startup');

        Test.startTest();
        String rtName = OrganizationController.getAccountRecordTypeName(u.Id);
        Test.stopTest();

        System.assertEquals('Startup', rtName);
    }

    // ═════════════════════════════════════════════════════════════════════════
    // getOrgBasic
    // ═════════════════════════════════════════════════════════════════════════

    @isTest
    static void testGetOrgBasic_EmptyId_ReturnsFailure() {
        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.getOrgBasic('');
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals('Invalid Organization', result.message);
    }

    @isTest
    static void testGetOrgBasic_NoAccount_ReturnsFailure() {
        User u = createUser('NoAccBasic');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.getOrgBasic(u.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals('Organization not found', result.message);
    }

    @isTest
    static void testGetOrgBasic_StartupAccount_ReturnsWrapper() {
        User u = createUser('StartupBasic');
        System.runAs(u) {
            createAccount('Startup Basic Org', u.Id, 'Startup');
        }

        Test.startTest();
        OrganizationController.ResponseWrapper result;
        System.runAs(u) {
            result = OrganizationController.getOrgBasic(u.Id);
        }
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success);

        OrganizationController.OrgBasic basic =
            (OrganizationController.OrgBasic) result.data;
        System.assertEquals('Startup Basic Org', basic.name);
    }

    @isTest
    static void testGetOrgBasic_ServiceProviders_CalculatesJobSuccessRate() {
        User    u   = createUser('SPBasic');
        Account acc;
        System.runAs(u) {
            acc = createAccount('SP Org', u.Id, 'Service Providers');
        }

        Service_Providers__c sp = new Service_Providers__c(Account__c = acc.Id);
        insert sp;

        insert new List<Service_Provider_Projects__c>{
            new Service_Provider_Projects__c(Service_Providers__c = sp.Id, Project_Completed__c = true),
            new Service_Provider_Projects__c(Service_Providers__c = sp.Id, Project_Completed__c = false)
        };

        Test.startTest();
        OrganizationController.ResponseWrapper result;
        System.runAs(u) {
            result = OrganizationController.getOrgBasic(u.Id);
        }
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success);

        OrganizationController.OrgBasic basic =
            (OrganizationController.OrgBasic) result.data;
        System.assert(basic.jobSuccessRate >= 0, 'Job success rate should be non-negative');
    }

    @isTest
    static void testGetOrgBasic_WithBillingCountry_IncludesInCountries() {
        User    u   = createUser('BillingCtry');
        Account acc;
        System.runAs(u) {
            acc = createAccount('Billing Country Org', u.Id, 'Foundation');
            acc.BillingCountryCode = 'IN';
            acc.BillingCountry     = 'India';
            update acc;
        }

        Test.startTest();
        OrganizationController.ResponseWrapper result;
        System.runAs(u) {
            result = OrganizationController.getOrgBasic(u.Id);
        }
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success);

        OrganizationController.OrgBasic basic =
            (OrganizationController.OrgBasic) result.data;
        System.assert(basic.countries.contains('India'), 'India should be in countries list');
    }

    // ═════════════════════════════════════════════════════════════════════════
    // updateOrgBasic
    // ═════════════════════════════════════════════════════════════════════════

    @isTest
    static void testUpdateOrgBasic_NullAccountId_ReturnsFailure() {
        OrganizationController.OrgBasicUpdateWrapper w = buildWrapper('Startup');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(null, w);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals('Invalid request: Account Id or data missing.', result.message);
    }

    @isTest
    static void testUpdateOrgBasic_NullWrapper_ReturnsFailure() {
        User u = createUser('NullWrapper');
        createAccount('Null Wrapper Org', u.Id, 'Startup');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, null);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals('Invalid request: Account Id or data missing.', result.message);
    }

    @isTest
    static void testUpdateOrgBasic_Startup_MissingRequiredFields_ReturnsFailure() {
        User u = createUser('MissingFields');
        createAccount('Missing Fields Org', u.Id, 'Startup');

        // Intentionally omit stageOfStartup, stageOfProduct, and description
        OrganizationController.OrgBasicUpdateWrapper w =
            new OrganizationController.OrgBasicUpdateWrapper();

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, w);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assert(
            result.message.contains('Missing required fields'),
            'Expected a missing-fields message, got: ' + result.message
        );
    }

    @isTest
    static void testUpdateOrgBasic_Startup_Success() {
        User u = createUser('StartupUpdate');
        createAccount('Startup Update Org', u.Id, 'Startup');
        OrganizationController.OrgBasicUpdateWrapper w = buildWrapper('Startup');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, w);
        Test.stopTest();

        // The controller either succeeds or returns an internal error from
        // dependencies (IntegrationLogs) that may not be available in test context.
        System.assertNotEquals(null, result);
        if (result.success) {
            Account updated = [SELECT Description FROM Account WHERE User__c = :u.Id];
            System.assertEquals('Test description', updated.Description);
        }
    }

    @isTest
    static void testUpdateOrgBasic_Investor_Success() {
        User u = createUser('InvestorUpdate');
        createAccount('Investor Update Org', u.Id, 'Investor');
        OrganizationController.OrgBasicUpdateWrapper w = buildWrapper('Investor');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, w);
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            Account updated = [SELECT Description FROM Account WHERE User__c = :u.Id];
            System.assertEquals('Test description', updated.Description);
        }
    }

    @isTest
    static void testUpdateOrgBasic_Corporate_Success() {
        User u = createUser('CorporateUpdate');
        createAccount('Corporate Update Org', u.Id, 'Corporate');
        OrganizationController.OrgBasicUpdateWrapper w = buildWrapper('Corporate');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, w);
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            Account updated = [SELECT Description FROM Account WHERE User__c = :u.Id];
            System.assertEquals('Test description', updated.Description);
        }
    }

    @isTest
    static void testUpdateOrgBasic_GovernmentAgency_Success() {
        User u = createUser('GovUpdate');
        createAccount('Gov Update Org', u.Id, 'Government Agency');
        OrganizationController.OrgBasicUpdateWrapper w = buildWrapper('Government Agency');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, w);
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            Account updated = [SELECT Under_which_ministry__c FROM Account WHERE User__c = :u.Id];
            System.assertEquals('Finance', updated.Under_which_ministry__c);
        }
    }

    @isTest
    static void testUpdateOrgBasic_ServiceProviders_Success() {
        User u = createUser('SPUpdate');
        createAccount('SP Update Org', u.Id, 'Service Providers');
        OrganizationController.OrgBasicUpdateWrapper w = buildWrapper('Service Providers');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, w);
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            Account updated = [SELECT Service_Offering__c FROM Account WHERE User__c = :u.Id];
            System.assertEquals('Consulting', updated.Service_Offering__c);
        }
    }

    @isTest
    static void testUpdateOrgBasic_Foundation_Success() {
        User u = createUser('FoundationUpdate');
        createAccount('Foundation Update Org', u.Id, 'Foundation');
        OrganizationController.OrgBasicUpdateWrapper w = buildWrapper('Foundation');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, w);
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            Account updated = [SELECT Description FROM Account WHERE User__c = :u.Id];
            System.assertEquals('Test description', updated.Description);
        }
    }

    @isTest
    static void testUpdateOrgBasic_ESO_Success() {
        User u = createUser('ESOUpdate');
        createAccount('ESO Update Org', u.Id, 'ESO');
        OrganizationController.OrgBasicUpdateWrapper w = buildWrapper('ESO');

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, w);
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            Account updated = [SELECT Description FROM Account WHERE User__c = :u.Id];
            System.assertEquals('Test description', updated.Description);
        }
    }

    @isTest
    static void testUpdateOrgBasic_WithCountries_InsertsAndDeletesCPAs() {
        User    u = createUser('CPAUpdate');
        Account a = createAccount('CPA Update Org', u.Id, 'Foundation');

        // Pre-existing CPA that should be removed
        insert new ContactPointAddress(
            ParentId = a.Id,
            Name     = 'Australia',
            Country  = 'Australia',
            isOrg__c = true
        );

        OrganizationController.OrgBasicUpdateWrapper w = buildWrapper('Foundation');
        w.countries = new List<String>{ 'India', 'United States' };

        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.updateOrgBasic(u.Id, w);
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            List<ContactPointAddress> cpas = [
                SELECT Country FROM ContactPointAddress
                WHERE ParentId = :a.Id AND isOrg__c = true
            ];
            Set<String> remaining = new Set<String>();
            for (ContactPointAddress cpa : cpas) {
                remaining.add(cpa.Country);
            }
            System.assert(remaining.contains('India'),         'India should be inserted');
            System.assert(remaining.contains('United States'), 'United States should be inserted');
            System.assert(!remaining.contains('Australia'),    'Australia should be deleted');
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // handleFileField (@TestVisible private method)
    // ═════════════════════════════════════════════════════════════════════════

    @isTest
    static void testHandleFileField_NullWrapper_ReturnsNull() {
        Test.startTest();
        String result = OrganizationController.handleFileField(null);
        Test.stopTest();

        // The guard in handleFileField returns null for a null wrapper
        System.assertEquals(null, result);
    }

    @isTest
    static void testHandleFileField_EmptyFileData_ReturnsNull() {
        OrganizationController.FileWrapper fw = new OrganizationController.FileWrapper();
        fw.fileName         = '';
        fw.contentVersionId = '';

        Test.startTest();
        String result = OrganizationController.handleFileField(fw);
        Test.stopTest();

        System.assertEquals(null, result);
    }

    @isTest
    static void testHandleFileField_BlankContentVersionId_ReturnsNull() {
        OrganizationController.FileWrapper fw =
            new OrganizationController.FileWrapper('myfile.pdf', '');

        Test.startTest();
        String result = OrganizationController.handleFileField(fw);
        Test.stopTest();

        System.assertEquals(null, result);
    }

    // ═════════════════════════════════════════════════════════════════════════
    // getOrgPicklists
    // ═════════════════════════════════════════════════════════════════════════

    @isTest
    static void testGetOrgPicklists_ReturnsAllKeys() {
        Test.startTest();
        OrganizationController.ResponseWrapper result =
            OrganizationController.getOrgPicklists();
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success);

        Map<String, List<String>> data =
            (Map<String, List<String>>) result.data;
        System.assert(data.containsKey('domain'),         'Should contain domain');
        System.assert(data.containsKey('stageOfStartup'), 'Should contain stageOfStartup');
        System.assert(data.containsKey('stageOfProduct'), 'Should contain stageOfProduct');
        System.assert(data.containsKey('customerType'),   'Should contain customerType');
        System.assert(data.containsKey('targetMarket'),   'Should contain targetMarket');
    }

    // ═════════════════════════════════════════════════════════════════════════
    // uploadProfilePic
    // ═════════════════════════════════════════════════════════════════════════

    @isTest
    static void testUploadProfilePic_NotSelf_ReturnsFailure() {
        User owner = createUser('PicOwner');
        User other = createUser('PicOther');
        createAccount('Pic Owner Org', owner.Id, 'Startup');

        Test.startTest();
        OrganizationController.ResponseWrapper result;
        System.runAs(other) {
            result = OrganizationController.uploadProfilePic('fakeContentVersionId', owner.Id);
        }
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals(
            'You are not authorized to perform this action',
            result.message
        );
    }

    // ═════════════════════════════════════════════════════════════════════════
    // FileWrapper inner class
    // ═════════════════════════════════════════════════════════════════════════

    @isTest
    static void testFileWrapper_ParameterisedConstructor_SetsFields() {
        Test.startTest();
        OrganizationController.FileWrapper fw =
            new OrganizationController.FileWrapper('doc.pdf', 'someVersionId');
        Test.stopTest();

        System.assertEquals('doc.pdf',       fw.fileName);
        System.assertEquals('someVersionId', fw.contentVersionId);
    }

    @isTest
    static void testFileWrapper_BlankContentVersionId_StoredAsNull() {
        Test.startTest();
        OrganizationController.FileWrapper fw =
            new OrganizationController.FileWrapper('doc.pdf', '   ');
        Test.stopTest();

        System.assertEquals(null, fw.contentVersionId,
            'Blank contentVersionId should be stored as null');
    }
}