@isTest
private class TheoryOfChangeControllerTest {

    @TestSetup
    static void setupData() {

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@test.com',
            Username = 'testuser+' + System.currentTimeMillis() + '@test.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;

        Account acc = new Account(
            Name = 'Test Account',
            User__c = u.Id
        );
        insert acc;

        Foundation__c f = new Foundation__c(
            Name = 'Test Foundation',
            Account__c = acc.Id
        );
        insert f;
    }

    // ================= CREATE SUCCESS =================
    @isTest
    static void testCreate_Success() {

        User u = [SELECT Id FROM User WHERE Email = 'testuser@test.com' LIMIT 1];

        TheoryOfChangeController.TheoryOfChangeWrapper w =
            new TheoryOfChangeController.TheoryOfChangeWrapper();

        w.userId = u.Id;
        w.problemStatement = 'Problem';
        w.theoryOfChange = 'Theory';
        w.solution = 'Solution';
        w.shortToMediumOutcomes = 'Outcomes';
        w.targetBeneficiaries = 'Beneficiaries';
        w.impactMetrics = 'Impact';
        w.keyImpactMetrics = 'Key Impact';
        w.typeOfActivities = new List<String>();
        w.officeCountry = 'IN';
        w.officeState = 'KA';
        w.officeCity = 'Bangalore';
        w.officePinCode = '560001';
        w.officeStreet = 'Street';
        w.countriesOfOperation = new List<String>{'IN', 'US'};

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.createTheoryOfChange(w);
        Test.stopTest();

        System.assertEquals(true, response.success);
        System.assertNotEquals(null, response.data);

        TheoryOfChangeController.TheoryOfChangeWrapper result =
            (TheoryOfChangeController.TheoryOfChangeWrapper) response.data;

        System.assertNotEquals(null, result.id);

        Theory_of_Change__c toc =
            [SELECT Problem_Statement__c FROM Theory_of_Change__c WHERE Id = :result.id];

        System.assertEquals('Problem', toc.Problem_Statement__c);

        List<ContactPointAddress> cpas =
            [SELECT CountryCode FROM ContactPointAddress WHERE Theory_of_Change__c = :result.id];

        System.assertEquals(2, cpas.size());
    }

    // ================= CREATE NO USER =================
    @isTest
    static void testCreate_NoUser() {

        TheoryOfChangeController.TheoryOfChangeWrapper w =
            new TheoryOfChangeController.TheoryOfChangeWrapper();

        w.problemStatement = 'Problem';
        w.typeOfActivities = new List<String>();
        w.countriesOfOperation = new List<String>();

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.createTheoryOfChange(w);
        Test.stopTest();

        System.assertEquals(false, response.success);
        System.assertEquals('Account Id is required', response.message);
    }

    // ================= CREATE NO FOUNDATION =================
    @isTest
    static void testCreate_NoFoundation() {

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User uNoFoundation = new User(
            FirstName = 'No',
            LastName = 'Foundation',
            Email = 'nofoundation@test.com',
            Username = 'nofoundation+' + System.currentTimeMillis() + '@test.com',
            Alias = 'nofnd',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert uNoFoundation;

        TheoryOfChangeController.TheoryOfChangeWrapper w =
            new TheoryOfChangeController.TheoryOfChangeWrapper();

        w.userId = uNoFoundation.Id;
        w.problemStatement = 'Problem';
        w.typeOfActivities = new List<String>();
        w.countriesOfOperation = new List<String>();

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.createTheoryOfChange(w);
        Test.stopTest();

        System.assertEquals(true, response.success);
        System.assertEquals('No Foundation found for the selected Account', response.message);
    }

    // ================= UPDATE SUCCESS =================
    @isTest
    static void testUpdate_Success() {

        Foundation__c f = [SELECT Id FROM Foundation__c LIMIT 1];

        Theory_of_Change__c toc = new Theory_of_Change__c(
            Name = 'Initial',
            Foundation__c = f.Id,
            Problem_Statement__c = 'Initial Problem'
        );
        insert toc;

        insert new ContactPointAddress(
            Name = 'US',
            CountryCode = 'US',
            Theory_of_Change__c = toc.Id
        );

        TheoryOfChangeController.TheoryOfChangeWrapper w =
            new TheoryOfChangeController.TheoryOfChangeWrapper();

        w.id = toc.Id;
        w.problemStatement = 'Updated Problem';
        w.theoryOfChange = 'Updated Theory';
        w.solution = 'Updated Solution';
        w.shortToMediumOutcomes = 'Updated Outcomes';
        w.targetBeneficiaries = 'Updated Beneficiaries';
        w.impactMetrics = 'Updated Impact';
        w.keyImpactMetrics = 'Updated Key';
        w.typeOfActivities = new List<String>();
        w.officeCountry = 'IN';
        w.officeState = 'KA';
        w.officeCity = 'City';
        w.officePinCode = '560001';
        w.officeStreet = 'Street';
        w.countriesOfOperation = new List<String>{'IN', 'US', 'GB'};

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.updateTheoryOfChange(w);
        Test.stopTest();

        System.assertEquals(true, response.success);

        Theory_of_Change__c updated =
            [SELECT Problem_Statement__c FROM Theory_of_Change__c WHERE Id = :toc.Id];

        System.assertEquals('Updated Problem', updated.Problem_Statement__c);

        List<ContactPointAddress> countries =
            [SELECT CountryCode FROM ContactPointAddress WHERE Theory_of_Change__c = :toc.Id];

        System.assertEquals(3, countries.size());
    }

    // ================= UPDATE REMOVES COUNTRIES =================
    @isTest
    static void testUpdate_RemovesCountries() {

        Foundation__c f = [SELECT Id FROM Foundation__c LIMIT 1];

        Theory_of_Change__c toc = new Theory_of_Change__c(
            Name = 'Remove Test',
            Foundation__c = f.Id,
            Problem_Statement__c = 'Problem'
        );
        insert toc;

        insert new List<ContactPointAddress>{
            new ContactPointAddress(Name = 'IN', CountryCode = 'IN', Theory_of_Change__c = toc.Id),
            new ContactPointAddress(Name = 'US', CountryCode = 'US', Theory_of_Change__c = toc.Id),
            new ContactPointAddress(Name = 'GB', CountryCode = 'GB', Theory_of_Change__c = toc.Id)
        };

        TheoryOfChangeController.TheoryOfChangeWrapper w =
            new TheoryOfChangeController.TheoryOfChangeWrapper();

        w.id = toc.Id;
        w.problemStatement = 'Problem';
        w.theoryOfChange = 'Theory';
        w.solution = 'Solution';
        w.shortToMediumOutcomes = 'Outcomes';
        w.targetBeneficiaries = 'Beneficiaries';
        w.impactMetrics = 'Impact';
        w.keyImpactMetrics = 'Key';
        w.typeOfActivities = new List<String>();
        w.officeCountry = 'IN';
        w.officeState = 'KA';
        w.officeCity = 'City';
        w.officePinCode = '560001';
        w.officeStreet = 'Street';
        // Only keep IN - US and GB should be removed
        w.countriesOfOperation = new List<String>{'IN'};

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.updateTheoryOfChange(w);
        Test.stopTest();

        System.assertEquals(true, response.success);

        List<ContactPointAddress> remaining =
            [SELECT CountryCode FROM ContactPointAddress WHERE Theory_of_Change__c = :toc.Id];

        System.assertEquals(1, remaining.size());
        System.assertEquals('IN', remaining[0].CountryCode);
    }

    // ================= UPDATE DEDUPLICATES COUNTRIES =================
    @isTest
    static void testUpdate_DeduplicatesExistingCountries() {

        Foundation__c f = [SELECT Id FROM Foundation__c LIMIT 1];

        Theory_of_Change__c toc = new Theory_of_Change__c(
            Name = 'Dedup Test',
            Foundation__c = f.Id,
            Problem_Statement__c = 'Problem'
        );
        insert toc;

        // Intentionally insert duplicate country records
        insert new List<ContactPointAddress>{
            new ContactPointAddress(Name = 'IN', CountryCode = 'IN', Theory_of_Change__c = toc.Id),
            new ContactPointAddress(Name = 'IN', CountryCode = 'IN', Theory_of_Change__c = toc.Id),
            new ContactPointAddress(Name = 'US', CountryCode = 'US', Theory_of_Change__c = toc.Id)
        };

        TheoryOfChangeController.TheoryOfChangeWrapper w =
            new TheoryOfChangeController.TheoryOfChangeWrapper();

        w.id = toc.Id;
        w.problemStatement = 'Problem';
        w.theoryOfChange = 'Theory';
        w.solution = 'Solution';
        w.shortToMediumOutcomes = 'Outcomes';
        w.targetBeneficiaries = 'Beneficiaries';
        w.impactMetrics = 'Impact';
        w.keyImpactMetrics = 'Key';
        w.typeOfActivities = new List<String>();
        w.officeCountry = 'IN';
        w.officeState = 'KA';
        w.officeCity = 'City';
        w.officePinCode = '560001';
        w.officeStreet = 'Street';
        w.countriesOfOperation = new List<String>{'IN', 'US'};

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.updateTheoryOfChange(w);
        Test.stopTest();

        System.assertEquals(true, response.success);

        List<ContactPointAddress> remaining =
            [SELECT CountryCode FROM ContactPointAddress WHERE Theory_of_Change__c = :toc.Id];

        // Duplicates removed — should be exactly 2
        System.assertEquals(2, remaining.size());
    }

    // ================= UPDATE NO ID =================
    @isTest
    static void testUpdate_NoId() {

        TheoryOfChangeController.TheoryOfChangeWrapper w =
            new TheoryOfChangeController.TheoryOfChangeWrapper();

        w.problemStatement = 'Test';
        w.typeOfActivities = new List<String>();
        w.countriesOfOperation = new List<String>();

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.updateTheoryOfChange(w);
        Test.stopTest();

        System.assertEquals(false, response.success);
        System.assertEquals('Theory of Change Id is required for update.', response.message);
    }

    // ================= UPDATE INVALID ID =================
    @isTest
    static void testUpdate_InvalidId() {

        TheoryOfChangeController.TheoryOfChangeWrapper w =
            new TheoryOfChangeController.TheoryOfChangeWrapper();

        // Use a well-formed but non-existent Id
        w.id = 'a00000000000000AAA';
        w.problemStatement = 'Test';
        w.typeOfActivities = new List<String>();
        w.countriesOfOperation = new List<String>();

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.updateTheoryOfChange(w);
        Test.stopTest();

        System.assertEquals(true, response.success);
        System.assertEquals('Theory of Change record not found.', response.message);
    }

    // ================= FETCH SUCCESS =================
    @isTest
    static void testGetData_Success() {

        User u = [SELECT Id FROM User WHERE Email = 'testuser@test.com' LIMIT 1];

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.getTheoryOfChangeData(u.Id);
        Test.stopTest();

        System.assertEquals(true, response.success);
    }

    // ================= FETCH FIELD MAPPING COVERAGE =================
    @isTest
    static void testGetTheoryOfChangeData_FieldMappingCoverage() {

        User u = [SELECT Id FROM User WHERE Email = 'testuser@test.com' LIMIT 1];
        Foundation__c f = [SELECT Id FROM Foundation__c LIMIT 1];

        Theory_of_Change__c toc = new Theory_of_Change__c(
            Name = 'Mapping Test',
            Foundation__c = f.Id,
            Theory_of_Change__c = 'Theory Text',
            Type_of_Activitites__c = 'Ideation support;Fellowship Programs',
            Corporate_Office_Location__CountryCode__s = 'IN',
            Corporate_Office_Location__StateCode__s = 'KA',
            Corporate_Office_Location__City__s = 'Bangalore',
            Corporate_Office_Location__Street__s = 'MG Road',
            Corporate_Office_Location__PostalCode__s = '560001',
            Short_to_Medium_Term_Outcomes__c = 'Outcomes',
            Key_Impact_Metrics__c = 'Key Metrics',
            Target_Beneficiaries__c = 'Beneficiaries',
            Problem_Statement__c = 'Problem',
            Impact_Metrics__c = 'Impact Metrics',
            Solution__c = 'Solution',
            Theory_of_Change_Doc_File_Name__c = 'toc.pdf',
            Impact_Report_Doc_File_Name__c = 'impact.pdf',
            Theory_of_Change_Doc__c = 'https://test.com/toc',
            Impact_Report_Doc__c = 'https://test.com/impact'
        );
        insert toc;

        insert new List<ContactPointAddress>{
            new ContactPointAddress(
                Name = 'IN',
                CountryCode = 'IN',
                Country = 'India',
                Theory_of_Change__c = toc.Id
            ),
            new ContactPointAddress(
                Name = 'US',
                CountryCode = 'US',
                Country = 'United States',
                Theory_of_Change__c = toc.Id
            )
        };

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.getTheoryOfChangeData(u.Id);
        Test.stopTest();

        System.assertEquals(true, response.success);

        List<TheoryOfChangeController.TheoryOfChangeWrapper> results =
            (List<TheoryOfChangeController.TheoryOfChangeWrapper>) response.data;

        System.assert(results.size() > 0);

        TheoryOfChangeController.TheoryOfChangeWrapper w = results[0];

        System.assertEquals('Theory Text', w.theoryOfChange);
        System.assertEquals('IN', w.officeCountry);
        System.assertEquals('KA', w.officeState);
        System.assertEquals('Bangalore', w.officeCity);
        System.assertEquals('MG Road', w.officeStreet);
        System.assertEquals('560001', w.officePinCode);
        System.assertEquals('Outcomes', w.shortToMediumOutcomes);
        System.assertEquals('Key Metrics', w.keyImpactMetrics);
        System.assertEquals('Beneficiaries', w.targetBeneficiaries);
        System.assertEquals('Problem', w.problemStatement);
        System.assertEquals('Impact Metrics', w.impactMetrics);
        System.assertEquals('Solution', w.solution);
        System.assertEquals('toc.pdf', w.theoryOfChangeDocName);
        System.assertEquals('impact.pdf', w.impactReportDocName);
        System.assertEquals('https://test.com/toc', w.theoryOfChangeDocURL);
        System.assertEquals('https://test.com/impact', w.impactReportDocURL);
        System.assertEquals(2, w.typeOfActivities.size());
        System.assertEquals(2, w.countriesOfOperation.size());
    }

    // ================= FETCH INVALID USER =================
    @isTest
    static void testGetData_InvalidUser() {

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.getTheoryOfChangeData(null);
        Test.stopTest();

        System.assertEquals(false, response.success);
        System.assertEquals('Invalid Organization', response.message);
    }

    // ================= ACTIVITY TYPES =================
    @isTest
    static void testGetActivityTypes() {

        Test.startTest();
        TheoryOfChangeController.ResponseWrapper response =
            TheoryOfChangeController.getActivityTypes();
        Test.stopTest();

        System.assertEquals(true, response.success);
        System.assertNotEquals(null, response.data);
    }
}