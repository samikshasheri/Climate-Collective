@isTest
private class TrackRecordControllerTest {
    
    // Helper method to get test user
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' AND Alias = 'tusr' LIMIT 1];
    }
    
    @TestSetup
    static void setupTestData() {
        // Create unique username
        String uniqueUsername = 'testuser' + System.currentTimeMillis() + '@example.com.test';
        
        // Create User
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = uniqueUsername,
            Alias = 'tusr',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;
        
        // Create Account
        Account testAccount = new Account(
            Name = 'Test Account',
            User__c = u.Id
        );
        insert testAccount;
        
        // Create Team
        Teams__c testTeam = new Teams__c(
            Name = 'Test Team',
            Intro_to_the_team__c = 'Test Intro'
        );
        insert testTeam;
        
        // Create Investor
        Investor__c testInvestor = new Investor__c(
            Name = 'Test Investor',
            Account__c = testAccount.Id,
            Teams__c = testTeam.Id
        );
        insert testInvestor;
        
        // Create Member - CRITICAL for MosambiUtility.getTeamId() to work
        Member__c testMember = new Member__c(
            Teams__c = testTeam.Id,
            User__c = u.Id
          
        );
        insert testMember;
        
        // Create Track Records
        List<Track_Record__c> trackRecords = new List<Track_Record__c>();
        for(Integer i = 0; i < 5; i++) {
            Boolean hasExited = Math.mod(i, 2) == 0;
            Track_Record__c tr = new Track_Record__c(
                Name = 'Startup ' + i,
                Investor__c = testInvestor.Id,
                Description_of_track_record__c = 'Test Description ' + i,
                Startup_Name__c = 'Startup ' + i,
                Startup_Description__c = 'Startup Description ' + i,
                Domain_3__c = 'Grid Decarbonization',
                Website_Link__c = 'https://example' + i + '.com',
                Investment_Amount__c = 100000 + (i * 10000),
                Exit_Take__c = 50000 + (i * 5000),
                Exit_Valuation__c = '1M',
                Deal_Type__c = 'Equity and debt',
                CAGR_return__c = '15%',
                Investment_Stage__c = 'Seed',
                Have_you_exited__c = hasExited,
                Exit_Year__c = hasExited ? '2023' : null,
                Year_of_investment__c = '2020',
                Did_you_lead_the_round__c = true,
                Invested_with_Others__c = false,
                Money_Valuation__c = 1000000 + (i * 100000)
            );
            trackRecords.add(tr);
        }
        insert trackRecords;
    }
    
    // ===========================
    // getTrackRecords Tests
    // ===========================

    @isTest
    static void testGetTrackRecords_Success() {
        
        User testUser = getTestUser();
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.getTrackRecords(testUser.Id, 10, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success);
        
        List<TrackRecordController.TrackRecordWrapper> records =
            (List<TrackRecordController.TrackRecordWrapper>) result.data;
        
        System.assertEquals(5, records.size());
        System.assertEquals('Startup 4', records[0].startupName);
    }
    
    @isTest
    static void testGetTrackRecords_WithLimitAndOffset() {
        
        User testUser = getTestUser();
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.getTrackRecords(testUser.Id, 2, 1);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success, 'Expected success=true');
        
        List<TrackRecordController.TrackRecordWrapper> records =
            (List<TrackRecordController.TrackRecordWrapper>) result.data;
        
        System.assertEquals(2, records.size(), 'Should return 2 track records');
    }
    
    @isTest
    static void testGetTrackRecords_NullUserId() {
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.getTrackRecords(null, 10, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success, 'Expected success=false');
        System.assertEquals('Invalid Organization', result.message);
    }
    
    @isTest
    static void testGetTrackRecords_InvalidUser() {
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User newUser = new User(
            FirstName = 'New',
            LastName = 'User',
            Email = 'newuser@example.com',
            Username = 'newuser' + System.currentTimeMillis() + '@example.com.test',
            Alias = 'nuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert newUser;
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.getTrackRecords(newUser.Id, 10, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success, 'Expected success=false');
        System.assertEquals('Investor Account Relation not found', result.message);
    }

    @isTest
    static void testGetTrackRecords_MultipleRecords() {
        
        User testUser = getTestUser();
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.getTrackRecords(testUser.Id, 10, 0);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success, 'Expected success=true');
        
        List<TrackRecordController.TrackRecordWrapper> records =
            (List<TrackRecordController.TrackRecordWrapper>) result.data;
        
        System.assert(records.size() > 0, 'Should have track records');
        
        if (records.size() >= 2) {
            System.assertEquals('Startup 4', records[0].startupName);
        }
    }

    // ===========================
    // saveTrackRecord Tests
    // ===========================

    @isTest
    static void testSaveTrackRecord_Create_Success() {
        
        User testUser = getTestUser();
        
        TrackRecordController.TrackRecordWrapper wrapper =
            new TrackRecordController.TrackRecordWrapper();
        
        wrapper.userId = testUser.Id;
        wrapper.trackRecordDescription = 'New Track Record';
        wrapper.startupName = 'New Startup';
        wrapper.startupDescription = 'New Startup Description';
        wrapper.domain = new List<String>{'Grid Decarbonization'};
        wrapper.website = 'https://newstartup.com';
        wrapper.investmentAmount = 200000;
        wrapper.exitTake = 100000;
        wrapper.exitValuation = '2M';
        wrapper.dealType = 'Equity and debt';
        wrapper.cagr = '20%';
        wrapper.investmentYear = '2021';
        wrapper.investmentStage = 'Seed';
        wrapper.exited = false;
        wrapper.ledRound = true;
        wrapper.coInvested = false;
        wrapper.valuation = '2000000';
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.saveTrackRecord(wrapper);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success, 'Expected success=true');
        
        TrackRecordController.TrackRecordWrapper record =
            (TrackRecordController.TrackRecordWrapper) result.data;
        
        System.assertNotEquals(null, record.id, 'Created record should have an Id');
        System.assertEquals('New Startup', record.startupName);
        
        Track_Record__c inserted =
            [SELECT Id, Name, Domain_3__c FROM Track_Record__c WHERE Id = :record.id];
        
        System.assertEquals('New Startup', inserted.Name);
        System.assert(inserted.Domain_3__c.contains('Grid Decarbonization'));
    }
    
    @isTest
    static void testSaveTrackRecord_Update_Success() {
        
        User testUser = getTestUser();
        Track_Record__c existingRecord =
            [SELECT Id FROM Track_Record__c LIMIT 1];
        
        TrackRecordController.TrackRecordWrapper wrapper =
            new TrackRecordController.TrackRecordWrapper();
        
        wrapper.id = existingRecord.Id;
        wrapper.userId = testUser.Id;
        wrapper.trackRecordDescription = 'Updated Track Record';
        wrapper.startupName = 'Updated Startup';
        wrapper.startupDescription = 'Updated Description';
        wrapper.domain = new List<String>{'Grid Decarbonization'};
        wrapper.website = 'https://updated.com';
        wrapper.investmentAmount = 300000;
        wrapper.exitTake = 150000;
        wrapper.exitValuation = '3M';
        wrapper.dealType = 'Equity and debt';
        wrapper.cagr = '25%';
        wrapper.investmentYear = '2022';
        wrapper.investmentStage = 'Seed';
        wrapper.exited = true;
        wrapper.exitYear = '2024';
        wrapper.ledRound = false;
        wrapper.coInvested = true;
        wrapper.valuation = '3000000';
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.saveTrackRecord(wrapper);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success, 'Expected success=true');
        
        TrackRecordController.TrackRecordWrapper record =
            (TrackRecordController.TrackRecordWrapper) result.data;
        
        System.assertEquals(existingRecord.Id, record.id);
        System.assertEquals('Updated Startup', record.startupName);
        System.assertEquals('2024', record.exitYear);
        
        Track_Record__c updated =
            [SELECT Startup_Name__c, Exit_Year__c FROM Track_Record__c WHERE Id = :existingRecord.Id];
        
        System.assertEquals('Updated Startup', updated.Startup_Name__c);
        System.assertEquals('2024', updated.Exit_Year__c);
    }
    
    @isTest
    static void testSaveTrackRecord_NullWrapper() {
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.saveTrackRecord(null);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success, 'Expected success=false');
        // Main class returns 'Invalid data' for null wrapper
        System.assertEquals('Invalid data', result.message);
    }
    
    @isTest
    static void testSaveTrackRecord_NullUserId() {
        
        TrackRecordController.TrackRecordWrapper wrapper =
            new TrackRecordController.TrackRecordWrapper();
        
        wrapper.userId = null;
        wrapper.startupName = 'Test';
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.saveTrackRecord(wrapper);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success, 'Expected success=false');
        // Main class returns 'Invalid Organizationr' (typo preserved from source)
        System.assertEquals('Invalid Organizationr', result.message);
    }
    
    @isTest
    static void testSaveTrackRecord_InvalidUser() {
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User newUser = new User(
            FirstName = 'Invalid',
            LastName = 'User',
            Email = 'invalid@example.com',
            Username = 'invalid' + System.currentTimeMillis() + '@example.com.test',
            Alias = 'iuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert newUser;
        
        TrackRecordController.TrackRecordWrapper wrapper =
            new TrackRecordController.TrackRecordWrapper();
        
        wrapper.userId = newUser.Id;
        wrapper.startupName = 'Test';
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.saveTrackRecord(wrapper);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(false, result.success);
        System.assertEquals('Invalid Organization', result.message);
    }

    @isTest
    static void testSaveTrackRecord_WithAllBooleanFields() {
        
        User testUser = getTestUser();
        
        TrackRecordController.TrackRecordWrapper wrapper =
            new TrackRecordController.TrackRecordWrapper();
        
        wrapper.userId = testUser.Id;
        wrapper.trackRecordDescription = 'Complete Track Record';
        wrapper.startupName = 'Complete Startup';
        wrapper.startupDescription = 'Complete Description';
        wrapper.domain = new List<String>{'Grid Decarbonization'};
        wrapper.website = 'https://complete.com';
        wrapper.investmentAmount = 500000;
        wrapper.exitTake = 250000;
        wrapper.exitValuation = '5M';
        wrapper.dealType = 'Equity and debt';
        wrapper.cagr = '35%';
        wrapper.investmentYear = '2020';
        wrapper.investmentStage = 'Seed';
        wrapper.exited = true;
        wrapper.exitYear = '2024';
        wrapper.ledRound = true;
        wrapper.coInvested = true;
        wrapper.valuation = '5000000';
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.saveTrackRecord(wrapper);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(true, result.success);
        
        TrackRecordController.TrackRecordWrapper record =
            (TrackRecordController.TrackRecordWrapper) result.data;
        
        System.assertNotEquals(null, record.id);
        System.assertEquals(true, record.exited);
        System.assertEquals(true, record.ledRound);
        System.assertEquals(true, record.coInvested);
        
        Track_Record__c inserted =
            [SELECT Have_you_exited__c, Did_you_lead_the_round__c, Invested_with_Others__c
             FROM Track_Record__c WHERE Id = :record.id];
        
        System.assertEquals(true, inserted.Have_you_exited__c);
        System.assertEquals(true, inserted.Did_you_lead_the_round__c);
        System.assertEquals(true, inserted.Invested_with_Others__c);
    }

    // ===========================
    // getPicklists Tests
    // ===========================

    @isTest
    static void testGetPicklists_Success() {
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result = TrackRecordController.getPicklists();
        Test.stopTest();
        
        System.assertEquals(true, result.success);
        
        Map<String, List<String>> picklists =
            (Map<String, List<String>>) result.data;
        
        System.assert(picklists.containsKey('Domain_3__c'));
        System.assert(picklists.containsKey('Deal_Type__c'));
        System.assert(picklists.containsKey('Investment_Stage__c'));
    }

    // ===========================
    // mapToWrapper Null Handling Tests
    // ===========================

    @isTest
    static void testMapToWrapper_WithNullValues() {
        
        User testUser = getTestUser();
        Investor__c investor = [SELECT Id FROM Investor__c LIMIT 1];
        
        Track_Record__c tr = new Track_Record__c(
            Name = 'Minimal Record',
            Investor__c = investor.Id,
            Startup_Name__c = 'Minimal Startup',
            Domain_3__c = null,
            Exit_Year__c = null,
            Year_of_investment__c = null,
            Money_Valuation__c = 1000000
        );
        insert tr;
        
        Test.startTest();
        TrackRecordController.ResponseWrapper result =
            TrackRecordController.getTrackRecords(testUser.Id, 10, 0);
        Test.stopTest();
        
        System.assertEquals(true, result.success);
        
        List<TrackRecordController.TrackRecordWrapper> records =
            (List<TrackRecordController.TrackRecordWrapper>) result.data;
        
        System.assert(records.size() > 0);
        
        // Find the minimal record (most recently inserted, first in DESC order)
        TrackRecordController.TrackRecordWrapper wrapper = records[0];
        
        System.assertNotEquals(null, wrapper.domain, 'Domain should be empty list, not null');
        System.assertEquals(0, wrapper.domain.size(), 'Domain should be empty list');
        System.assertEquals(null, wrapper.exitYear, 'Exit year should be null');
        System.assertEquals(null, wrapper.investmentYear, 'Investment year should reflect null');
    }
}