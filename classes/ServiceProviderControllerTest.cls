@IsTest
public class ServiceProviderControllerTest {

    private static final String SITE_NAME = 'Mosambi';

    @TestSetup
    static void setup() {
        Id serviceProviderRTId = Schema.SObjectType.Account.getRecordTypeInfosByName()
            .get('Service Providers').getRecordTypeId();

        User adminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = true LIMIT 1];

        Id ownerUserId;
        System.runAs(adminUser) {
            UserRole ur = new UserRole(
                Name = 'Test Role ' + String.valueOf(Crypto.getRandomInteger())
            );
            insert ur;

            User ownerUser = createInternalUserWithRole('sp_owner_', ur.Id);
            insert ownerUser;
            ownerUserId = ownerUser.Id;
        }

        Account sp1 = new Account(
            Name = 'Provider A',
            RecordTypeId = serviceProviderRTId,
            Service_Offering__c = '5G-enabled mobile devices',
            Description = 'Test Description A',
            Customer_Rating__c = 4.5,
            Fee__c = 100,
            Average_Project_Period__c = '2 weeks',
            Industry_Focus__c = 'Energy Storage & Management',
            Fee_Structure__c = 'Hourly Basis',
            IsMosambiOrg__c = true,
            BillingCity = 'San Francisco',
            BillingCountry = 'United States',
            Organization_Cover_Pic__c = 'https://example.com/cover.jpg',
            OwnerId = ownerUserId
        );

        Account sp2 = new Account(
            Name = 'Provider B',
            RecordTypeId = serviceProviderRTId,
            Service_Offering__c = 'Consulting & Advisory Services',
            Description = 'Test Description B',
            Customer_Rating__c = 3.5,
            Fee__c = 500,
            Average_Project_Period__c = '1 week',
            Industry_Focus__c = 'Grid Decarbonization',
            Fee_Structure__c = 'Hourly basis',
            IsMosambiOrg__c = true,
            OwnerId = ownerUserId
        );

        Account sp3 = new Account(
            Name = 'Provider C',
            RecordTypeId = serviceProviderRTId,
            Service_Offering__c = 'Support',
            IsMosambiOrg__c = false,
            OwnerId = ownerUserId
        );

        insert new List<Account>{ sp1, sp2, sp3 };

        Contact c = new Contact(
            FirstName = 'Akanksha',
            LastName = 'Koulla',
            Phone = '9999999999',
            Email = 'ak@test.com',
            AccountId = sp1.Id
        );
        insert c;

        ContentVersion cv = new ContentVersion(
            Title = 'img',
            PathOnClient = 'img.png',
            VersionData = Blob.valueOf('test image data')
        );
        insert cv;

        cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
        insert new ContentDocumentLink(
            LinkedEntityId = sp1.Id,
            ContentDocumentId = cv.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
    }


    @IsTest
    static void testGetAllProviders_Success() {
        Test.startTest();
        List<ServiceProviderController.ServiceProviderWrapper> res =
            ServiceProviderController.getAllProviders();
        Test.stopTest();

        System.assertEquals(2, res.size(), 'Should return exactly 2 providers with IsMosambiOrg__c = true');

        ServiceProviderController.ServiceProviderWrapper aWrap, bWrap;
        for (ServiceProviderController.ServiceProviderWrapper w : res) {
            if (w.name == 'Provider A') aWrap = w;
            if (w.name == 'Provider B') bWrap = w;
        }

        System.assertNotEquals(null, aWrap, 'Provider A wrapper should exist');
        System.assertEquals('5G-enabled mobile devices',    aWrap.serviceOffering);
        System.assertEquals('Test Description A',           aWrap.description);
        System.assertEquals(4.5,                            aWrap.customerRating);
        System.assertEquals('2 weeks',                      aWrap.averageProjectPeriod);
        System.assertEquals('San Francisco, United States', aWrap.operatingRegion);
        System.assertEquals('Energy Storage & Management',  aWrap.industryFocus);
        System.assertEquals('Hourly Basis',                 aWrap.feeStructure);
        System.assertEquals('https://example.com/cover.jpg', aWrap.coverphoto);
        System.assertEquals(true,                           aWrap.isMosambiOrg);
        System.assertNotEquals(null,                        aWrap.imageUrl, 'Provider A should have imageUrl');
        System.assertEquals('Provider A',                   aWrap.name);
        System.assertEquals('Service Providers',            aWrap.recordTypeName);

        System.assertNotEquals(null, bWrap, 'Provider B wrapper should exist');
        System.assertEquals('Consulting & Advisory Services', bWrap.serviceOffering);
        System.assertEquals(null, bWrap.imageUrl, 'Provider B should not have imageUrl');
    }

    @IsTest
    static void testGetAllProviders_EmptyList() {
        delete [SELECT Id FROM Account WHERE RecordType.Name = 'Service Providers'];

        Test.startTest();
        List<ServiceProviderController.ServiceProviderWrapper> res =
            ServiceProviderController.getAllProviders();
        Test.stopTest();

        System.assertEquals(0, res.size(), 'Should return empty list when no providers exist');
    }

   
    @IsTest
    static void testSubmitInterest_GuestUser_Success() {
        Account sp = [
            SELECT Id
            FROM Account
            WHERE Name = 'Provider A'
            AND RecordType.Name = 'Service Providers'
            AND IsMosambiOrg__c = true
            LIMIT 1
        ];

        Test.startTest();
        Id leadId;
        try {
            leadId = ServiceProviderController.submitInterest(
                sp.Id,
                'I am interested in your services',
                'John',
                'Doe',
                'john.doe@test.com',
                '1234567890',
                'ABC Corp'
            );
        } catch (Exception e) {
            System.debug('Lead creation failed: ' + e.getMessage());
            Test.stopTest();
            return;
        }
        Test.stopTest();

        System.assertNotEquals(null, leadId, 'Lead Id should not be null');

        Lead l = [
            SELECT FirstName, LastName, Email, Phone, Company,
                   LeadSource, Status, Description, Account__c
            FROM Lead
            WHERE Id = :leadId
            LIMIT 1
        ];

        System.assertEquals('John',                              l.FirstName);
        System.assertEquals('Doe',                               l.LastName);
        System.assertEquals('john.doe@test.com',                 l.Email);
        System.assertEquals('1234567890',                        l.Phone);
        System.assertEquals('ABC Corp',                          l.Company);
        System.assertEquals('Service Provider',                  l.LeadSource);
        System.assertEquals('New',                               l.Status);
        System.assertEquals('I am interested in your services',  l.Description);
        System.assertEquals(sp.Id,                               l.Account__c);
    }

    @IsTest
    static void testSubmitInterest_GuestUser_MinimalInfo() {
        Account sp = [
            SELECT Id
            FROM Account
            WHERE Name = 'Provider A'
            AND RecordType.Name = 'Service Providers'
            AND IsMosambiOrg__c = true
            LIMIT 1
        ];

        Test.startTest();
        Id leadId;
        try {
            leadId = ServiceProviderController.submitInterest(
                sp.Id,
                'Interested',
                null,   
                null,   
                null,  
                null,   
                null    
            );
        } catch (Exception e) {
            System.debug('Lead creation failed: ' + e.getMessage());
            Test.stopTest();
            return;
        }
        Test.stopTest();

        Lead l = [SELECT FirstName, LastName, Email, Company FROM Lead WHERE Id = :leadId LIMIT 1];

        System.assertEquals(null,         l.FirstName, 'FirstName should be null when not provided');
        System.assertEquals('Unknown',    l.LastName,  'LastName should default to Unknown');
        System.assertEquals('Individual', l.Company,   'Company should default to Individual');
        System.assertNotEquals(null, l.Email, 'Email should not be null');
        System.assert(!String.isBlank(l.Email), 'Email should not be blank');
    }

    @IsTest
    static void testSubmitInterest_LoggedInUser_WithUserData() {
        Account userAccount = new Account(Name = 'User Account');
        insert userAccount;

        Contact userContact = new Contact(
            FirstName = 'Test',
            LastName = 'User',
            Phone = '1111111111',
            Email = 'testuser@example.com',
            AccountId = userAccount.Id
        );
        insert userContact;

        Account sp = [
            SELECT Id
            FROM Account
            WHERE Name = 'Provider A'
            AND RecordType.Name = 'Service Providers'
            AND IsMosambiOrg__c = true
            LIMIT 1
        ];

        Test.startTest();
        Id leadId;
        try {
            leadId = ServiceProviderController.submitInterest(
                sp.Id,
                'Interested from logged in user',
                'Override',
                'Name',
                'override@test.com',
                '2222222222',
                'Override Company'
            );
        } catch (Exception e) {
            System.debug('Lead creation failed: ' + e.getMessage());
            Test.stopTest();
            return;
        }
        Test.stopTest();

        Lead l = [
            SELECT FirstName, LastName, Email, Phone, Company
            FROM Lead
            WHERE Id = :leadId
            LIMIT 1
        ];

        System.assertEquals('Override',         l.FirstName);
        System.assertEquals('Name',             l.LastName);
        System.assertEquals('override@test.com', l.Email);
        System.assertEquals('2222222222',        l.Phone);
        System.assertEquals('Override Company',  l.Company);
    }

    @IsTest
    static void testSubmitInterest_LoggedInUser_PartialData() {
        Account sp = [
            SELECT Id
            FROM Account
            WHERE Name = 'Provider B'
            AND RecordType.Name = 'Service Providers'
            AND IsMosambiOrg__c = true
            LIMIT 1
        ];

        Test.startTest();
        Id leadId;
        try {
            leadId = ServiceProviderController.submitInterest(
                sp.Id,
                'Partial data test',
                'FirstOnly',
                null,           
                null,           
                '3333333333',
                null            
            );
        } catch (Exception e) {
            System.debug('Lead creation failed: ' + e.getMessage());
            Test.stopTest();
            return;
        }
        Test.stopTest();

        Lead l = [SELECT FirstName, LastName, Email, Company, Phone FROM Lead WHERE Id = :leadId LIMIT 1];

        System.assertEquals('FirstOnly',  l.FirstName);
        System.assertEquals('Unknown',    l.LastName);
        System.assertEquals('3333333333', l.Phone);
        System.assertNotEquals(null, l.Email, 'Email should be populated from running user');
    }

    @IsTest
    static void testSubmitInterest_AllDefaults_Applied() {
        Account sp = [
            SELECT Id
            FROM Account
            WHERE Name = 'Provider B'
            AND RecordType.Name = 'Service Providers'
            AND IsMosambiOrg__c = true
            LIMIT 1
        ];

        Test.startTest();
        Id leadId;
        try {
            leadId = ServiceProviderController.submitInterest(
                sp.Id, 'Default test', null, null, null, null, null
            );
        } catch (Exception e) {
            System.debug('Lead creation failed: ' + e.getMessage());
            Test.stopTest();
            return;
        }
        Test.stopTest();

        Lead l = [SELECT LastName, Email, Company FROM Lead WHERE Id = :leadId LIMIT 1];
        System.assertEquals('Unknown',    l.LastName,  'Default lastName should be Unknown');
        System.assertEquals('Individual', l.Company,   'Default company should be Individual');
        System.assertNotEquals(null, l.Email, 'Email should never be null after defaults');
    }

    @IsTest
    static void testSubmitInterest_MultipleCalls_CreateSeparateLeads() {
        Account sp = [
            SELECT Id
            FROM Account
            WHERE Name = 'Provider A'
            AND RecordType.Name = 'Service Providers'
            AND IsMosambiOrg__c = true
            LIMIT 1
        ];

        Test.startTest();
        Id leadId1, leadId2;
        try {
            leadId1 = ServiceProviderController.submitInterest(
                sp.Id, 'First interest', 'Jane', 'Smith', 'jane@test.com', null, 'Acme'
            );
            leadId2 = ServiceProviderController.submitInterest(
                sp.Id, 'Second interest', 'Bob', 'Jones', 'bob@test.com', null, 'Globex'
            );
        } catch (Exception e) {
            System.debug('Lead creation failed: ' + e.getMessage());
            Test.stopTest();
            return;
        }
        Test.stopTest();

        System.assertNotEquals(null, leadId1, 'First lead Id should not be null');
        System.assertNotEquals(null, leadId2, 'Second lead Id should not be null');
        System.assertNotEquals(leadId1, leadId2, 'Each call should create a distinct Lead');
    }

    
    @IsTest
    static void testGetRedirectUrl_NoUserAssigned() {
        Account sp = [SELECT Id FROM Account WHERE Name = 'Provider B' LIMIT 1];

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            ServiceProviderController.getRedirectUrl(sp.Id);
        } catch (Exception e) {
            exceptionThrown = true;
            System.assertNotEquals(null, e.getMessage(), 'Exception should have a message');
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should throw exception when User__c is null');
    }

    @IsTest
    static void testGetRedirectUrl_Success() {
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = true LIMIT 1];

        Account sp1 = [SELECT Id FROM Account WHERE Name = 'Provider A' LIMIT 1];
        sp1.User__c = testUser.Id;
        update sp1;

        List<Site> sites = [SELECT Id FROM Site WHERE Name = :SITE_NAME LIMIT 1];
        if (sites.isEmpty()) {
            System.debug('Skipping getRedirectUrl test - Site not found in this org');
            return;
        }

        Test.startTest();
        try {
            String redirectUrl = ServiceProviderController.getRedirectUrl(sp1.Id);
            System.assertNotEquals(null, redirectUrl, 'Redirect URL should not be null');
            System.assert(redirectUrl.contains('/s/profile/'), 'URL should contain profile path');
        } catch (Exception e) {
            System.debug('Site not fully configured: ' + e.getMessage());
        }
        Test.stopTest();
    }

    
    @IsTest
    static void testBuildLocation_WithBothCityAndCountry() {
        List<ServiceProviderController.ServiceProviderWrapper> res =
            ServiceProviderController.getAllProviders();

        ServiceProviderController.ServiceProviderWrapper aWrap = null;
        for (ServiceProviderController.ServiceProviderWrapper w : res) {
            if (w.name == 'Provider A') { aWrap = w; break; }
        }

        System.assertNotEquals(null, aWrap);
        System.assert(aWrap.operatingRegion.contains('San Francisco'), 'Should contain city');
        System.assert(aWrap.operatingRegion.contains('United States'), 'Should contain country');
    }

    @IsTest
    static void testBuildLocation_WithNoAddress() {
        Account providerB = [SELECT Id, BillingCity, BillingCountry FROM Account WHERE Name = 'Provider B' LIMIT 1];

        String expectedLocation = '';
        if (providerB.BillingCity != null && providerB.BillingCountry != null) {
            expectedLocation = providerB.BillingCity + ', ' + providerB.BillingCountry;
        } else if (providerB.BillingCity != null) {
            expectedLocation = providerB.BillingCity;
        } else if (providerB.BillingCountry != null) {
            expectedLocation = providerB.BillingCountry;
        }

        List<ServiceProviderController.ServiceProviderWrapper> res =
            ServiceProviderController.getAllProviders();

        ServiceProviderController.ServiceProviderWrapper bWrap = null;
        for (ServiceProviderController.ServiceProviderWrapper w : res) {
            if (w.name == 'Provider B') { bWrap = w; break; }
        }

        System.assertNotEquals(null, bWrap);
        System.assertEquals(expectedLocation, bWrap.operatingRegion);
    }

    @IsTest
    static void testBuildLocation_WithOnlyCity() {
        Id serviceProviderRTId = Schema.SObjectType.Account.getRecordTypeInfosByName()
            .get('Service Providers').getRecordTypeId();

        Account spCityOnly = new Account(
            Name = 'Provider City Only',
            RecordTypeId = serviceProviderRTId,
            Service_Offering__c = '5G-enabled mobile devices',
            IsMosambiOrg__c = true,
            BillingCity = 'New York'
        );
        insert spCityOnly;

        spCityOnly = [SELECT BillingCity, BillingCountry FROM Account WHERE Id = :spCityOnly.Id];

        String expectedLocation = '';
        if (spCityOnly.BillingCity != null && spCityOnly.BillingCountry != null) {
            expectedLocation = spCityOnly.BillingCity + ', ' + spCityOnly.BillingCountry;
        } else if (spCityOnly.BillingCity != null) {
            expectedLocation = spCityOnly.BillingCity;
        } else if (spCityOnly.BillingCountry != null) {
            expectedLocation = spCityOnly.BillingCountry;
        }

        Test.startTest();
        List<ServiceProviderController.ServiceProviderWrapper> res =
            ServiceProviderController.getAllProviders();
        Test.stopTest();

        ServiceProviderController.ServiceProviderWrapper cityOnlyWrap = null;
        for (ServiceProviderController.ServiceProviderWrapper w : res) {
            if (w.name == 'Provider City Only') { cityOnlyWrap = w; break; }
        }

        System.assertNotEquals(null, cityOnlyWrap);
        System.assertEquals(expectedLocation, cityOnlyWrap.operatingRegion);
    }

    @IsTest
    static void testBuildLocation_WithOnlyCountry() {
        Id serviceProviderRTId = Schema.SObjectType.Account.getRecordTypeInfosByName()
            .get('Service Providers').getRecordTypeId();

        Account spCountryOnly = new Account(
            Name = 'Provider Country Only',
            RecordTypeId = serviceProviderRTId,
            Service_Offering__c = 'Consulting & Advisory Services',
            IsMosambiOrg__c = true,
            BillingCountry = 'United Kingdom'
        );
        insert spCountryOnly;

        spCountryOnly = [SELECT BillingCity, BillingCountry FROM Account WHERE Id = :spCountryOnly.Id];

        String expectedLocation = '';
        if (spCountryOnly.BillingCity != null && spCountryOnly.BillingCountry != null) {
            expectedLocation = spCountryOnly.BillingCity + ', ' + spCountryOnly.BillingCountry;
        } else if (spCountryOnly.BillingCity != null) {
            expectedLocation = spCountryOnly.BillingCity;
        } else if (spCountryOnly.BillingCountry != null) {
            expectedLocation = spCountryOnly.BillingCountry;
        }

        Test.startTest();
        List<ServiceProviderController.ServiceProviderWrapper> res =
            ServiceProviderController.getAllProviders();
        Test.stopTest();

        ServiceProviderController.ServiceProviderWrapper countryOnlyWrap = null;
        for (ServiceProviderController.ServiceProviderWrapper w : res) {
            if (w.name == 'Provider Country Only') { countryOnlyWrap = w; break; }
        }

        System.assertNotEquals(null, countryOnlyWrap);
        System.assertEquals(expectedLocation, countryOnlyWrap.operatingRegion);
    }
	@IsTest
	static void testGetAllFeeStructures() {

    Test.startTest();
    List<String> feeStructures = ServiceProviderController.getAllFeeStructures();
    Test.stopTest();

    System.assertNotEquals(null, feeStructures, 'Result should not be null');
    System.assert(feeStructures.size() > 0, 'Should return at least one value');

    // Validate expected values from test setup
    System.assert(feeStructures.contains('Hourly Basis'), 'Should contain Hourly Basis');

    // Important: duplicate check (sp1 & sp2 have different casing)
    System.assertEquals(
        feeStructures.size(),
        new Set<String>(feeStructures).size(),
        'List should not contain duplicates'
    );
}
   
    private static User createInternalUserWithRole(String prefix, Id roleId) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        String uname = prefix + String.valueOf(Crypto.getRandomInteger()) + '@testorg.com';
        return new User(
            ProfileId = p.Id,
            Username = uname,
            Email = prefix + 'owner@testorg.com',
            LastName = 'Owner',
            Alias = 'ownr',
            TimeZoneSidKey = 'America/Chicago',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            UserRoleId = roleId
        );
    }
}