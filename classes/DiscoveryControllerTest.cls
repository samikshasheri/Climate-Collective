@IsTest
public class DiscoveryControllerTest {
    
    
    @TestSetup
    static void setupTestData() {
        
        List<Discovery_Hub__c> schemes = new List<Discovery_Hub__c>();
        
        schemes.add(new Discovery_Hub__c(
            Name = 'Solar Energy Scheme',
            Description__c = 'Scheme for promoting solar energy',
            Focus_Sector__c = 'Carbon',
            Nodal_Agency__c = 'Department for Promotion of Industry and Internal Trade (DPIIT)',
            Beneficiary_Type__c = 'Entrepreneurs',
            Geography__c = 'Pan-India',
            Link_to_Scheme__c = 'https://solar.gov.in'
        ));
        
        schemes.add(new Discovery_Hub__c(
            Name = 'Startup India',
            Description__c = 'Support for startups',
            Focus_Sector__c = 'Clean Energy',
            Nodal_Agency__c = 'National Green Hydrogen Mission Cell',
            Beneficiary_Type__c = 'Farmers',
            Geography__c = 'India',
            Link_to_Scheme__c = 'https://startupindia.gov.in'
        ));
        
        schemes.add(new Discovery_Hub__c(
            Name = 'Agriculture Support',
            Description__c = 'Support for farmers',
            Focus_Sector__c = 'Agriculture;Innovation',
            Nodal_Agency__c = 'Atal Innovation Mission (AIM)',
            Beneficiary_Type__c = 'Startups',
            Geography__c = 'National',
            Link_to_Scheme__c = 'https://agri.gov.in'
        ));
        
        insert schemes;
    }
    
    
    @IsTest
    static void testGetSchemes() {
        Test.startTest();
        List<Discovery_Hub__c> results = DiscoveryController.getSchemes();
        Test.stopTest();
        
        System.assertEquals(3, results.size(), 'Should return all 3 schemes');
    }
    
    
    @IsTest
    static void testGetUniqueStates() {
        Test.startTest();
        List<String> states = DiscoveryController.getUniqueStates();
        Test.stopTest();
        
        
        System.assertNotEquals(0, states.size(), 'Should return picklist values');
        System.assertNotEquals(null, states, 'States list should not be null');
    }
    
   
    @IsTest
    static void testGetUniqueSectors() {
        Test.startTest();
        List<String> sectors = DiscoveryController.getUniqueSectors();
        Test.stopTest();
        
        System.assert(sectors.contains('Carbon'), 'Should contain Carbon');
        System.assert(sectors.contains('Clean Energy'), 'Should contain Clean Energy');
        System.assert(sectors.contains('Agriculture'), 'Should contain Agriculture');
        System.assert(sectors.contains('Innovation'), 'Should contain Innovation');
    }
    
    
    @IsTest
    static void testFilterByState() {
        Test.startTest();
        List<Discovery_Hub__c> results =
            DiscoveryController.getFilteredSchemes('Pan-India', null);
        Test.stopTest();
        
        System.assertEquals(1, results.size(), 'Should return 1 scheme from Pan-India');
        System.assertEquals('Solar Energy Scheme', results[0].Name, 'Should be Solar Energy Scheme');
    }
    
   
    @IsTest
    static void testFilterBySector() {
        Test.startTest();
        List<Discovery_Hub__c> results =
            DiscoveryController.getFilteredSchemes(null, 'Carbon');
        Test.stopTest();
        
        System.assertEquals(1, results.size(), 'Should return 1 scheme with exact match Carbon');
        System.assertEquals('Solar Energy Scheme', results[0].Name, 'Should be Solar Energy Scheme');
    }
    
    
    @IsTest
    static void testFilterByStateAndSector() {
        Test.startTest();
        List<Discovery_Hub__c> results =
            DiscoveryController.getFilteredSchemes('Pan-India', 'Carbon');
        Test.stopTest();
        
        System.assertEquals(1, results.size(), 'Should return 1 scheme');
        System.assertEquals('Solar Energy Scheme', results[0].Name, 'Should be Solar Energy Scheme');
    }
    
    
    @IsTest
    static void testFilterWithNoCriteria() {
        Test.startTest();
        List<Discovery_Hub__c> results =
            DiscoveryController.getFilteredSchemes(null, null);
        Test.stopTest();
        
        System.assertEquals(3, results.size(), 'Should return all 3 schemes');
    }
    
    
    @IsTest
    static void testFilterByMultiSelectSector() {
        Test.startTest();
        List<Discovery_Hub__c> results =
            DiscoveryController.getFilteredSchemes(null, 'Agriculture;Innovation');
        Test.stopTest();
        
        System.assertEquals(1, results.size(), 'Should return 1 scheme with exact multi-select match');
        System.assertEquals('Agriculture Support', results[0].Name, 'Should be Agriculture Support');
    }
    
    
    @IsTest
    static void testFilterByNonExistentState() {
        Test.startTest();
        List<Discovery_Hub__c> results =
            DiscoveryController.getFilteredSchemes('Tamil Nadu', null);
        Test.stopTest();
        
        System.assertEquals(0, results.size(), 'Should return 0 schemes for non-existent state');
    }
    
    
    @IsTest
    static void testFilterByNonExistentSector() {
        Test.startTest();
        List<Discovery_Hub__c> results =
            DiscoveryController.getFilteredSchemes(null, 'Technology');
        Test.stopTest();
        
        System.assertEquals(0, results.size(), 'Should return 0 schemes for non-existent sector');
    }
    
    
    @IsTest
    static void testFilterWithEmptyStrings() {
        Test.startTest();
        List<Discovery_Hub__c> results =
            DiscoveryController.getFilteredSchemes('', '');
        Test.stopTest();
        
        System.assertEquals(3, results.size(), 'Empty strings should be treated as no filter');
    }
    
    
    @IsTest
    static void testFilterByAnotherMultiSelect() {
        Test.startTest();
        List<Discovery_Hub__c> results =
            DiscoveryController.getFilteredSchemes(null, 'Clean Energy');
        Test.stopTest();
        
        System.assertEquals(1, results.size(), 'Should return 1 scheme');
        System.assertEquals('Startup India', results[0].Name, 'Should be Startup India');
    }
}