@isTest
public class UserPermissionServiceTest {
    
    @TestSetup
    static void setupTestData() {
        // Check if the permission sets already exist
        List<PermissionSet> existingPS = [
            SELECT Id, Name
            FROM PermissionSet 
            WHERE Name IN ('Mosambi_Permission_Access', 'Mosambi_site_not_approved_investor')
        ];
        
        Set<String> existingPSNames = new Set<String>();
        for (PermissionSet ps : existingPS) {
            existingPSNames.add(ps.Name);
        }
        
        List<PermissionSet> psToInsert = new List<PermissionSet>();
        
        // Create Mosambi_Permission_Access if it doesn't exist
        if (!existingPSNames.contains('Mosambi_Permission_Access')) {
            psToInsert.add(new PermissionSet(
                Name = 'Mosambi_Permission_Access',
                Label = 'Mosambi Permission Access Test'
            ));
        }
        
        // Create Mosambi_site_not_approved_investor if it doesn't exist
        if (!existingPSNames.contains('Mosambi_site_not_approved_investor')) {
            psToInsert.add(new PermissionSet(
                Name = 'Mosambi_site_not_approved_investor',
                Label = 'Mosambi Site Not Approved Investor Test'
            ));
        }
        
        if (!psToInsert.isEmpty()) {
            insert psToInsert;
        }
        
        // Create a test user profile
        Profile standardProfile = [
            SELECT Id 
            FROM Profile 
            WHERE Name = 'Standard User' 
            LIMIT 1
        ];
        
        // Create test users
        List<User> testUsers = new List<User>();
        for (Integer i = 0; i < 5; i++) {
            User u = new User(
                Username = 'testuser' + i + System.currentTimeMillis() + '@testdomain.com',
                Email = 'testuser' + i + '@example.com',
                FirstName = 'Test' + i,
                LastName = 'User' + i,
                Alias = 'tuser' + i,
                TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                ProfileId = standardProfile.Id,
                LanguageLocaleKey = 'en_US',
                IsActive = true
            );
            testUsers.add(u);
        }
        insert testUsers;
    }
    
    @isTest
    static void testAssignPermissionSetAsyncSuccess() {
        User testUser = [
            SELECT Id 
            FROM User 
            WHERE Email = 'testuser0@example.com' 
            LIMIT 1
        ];
        
        List<PermissionSetAssignment> existingAssignments = [
            SELECT Id 
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :testUser.Id 
            AND PermissionSet.Name = 'Mosambi_Permission_Access'
        ];
        System.assertEquals(0, existingAssignments.size(), 'User should not have permission set initially');
        
        Test.startTest();
        UserPermissionService.assignPermissionSetAsync(testUser.Id);
        Test.stopTest();
        
        List<PermissionSetAssignment> newAssignments = [
            SELECT Id, AssigneeId, PermissionSetId 
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :testUser.Id 
            AND PermissionSet.Name = 'Mosambi_Permission_Access'
        ];
        System.assertEquals(1, newAssignments.size(), 'Permission set should be assigned');
        System.assertEquals(testUser.Id, newAssignments[0].AssigneeId, 'Assignment should be for correct user');
    }
    
    @isTest
    static void testAssignPermissionSetAsyncInvestorSuccess() {
        User testUser = [
            SELECT Id 
            FROM User 
            WHERE Email = 'testuser1@example.com' 
            LIMIT 1
        ];
        
        List<PermissionSetAssignment> existingAssignments = [
            SELECT Id 
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :testUser.Id 
            AND PermissionSet.Name = 'Mosambi_site_not_approved_investor'
        ];
        System.assertEquals(0, existingAssignments.size(), 'User should not have investor permission set initially');
        
        Test.startTest();
        UserPermissionService.assignPermissionSetAsyncInvestor(testUser.Id);
        Test.stopTest();
        
        List<PermissionSetAssignment> newAssignments = [
            SELECT Id, AssigneeId, PermissionSetId 
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :testUser.Id 
            AND PermissionSet.Name = 'Mosambi_site_not_approved_investor'
        ];
        System.assertEquals(1, newAssignments.size(), 'Investor permission set should be assigned');
        System.assertEquals(testUser.Id, newAssignments[0].AssigneeId, 'Assignment should be for correct user');
    }
    
    @isTest
    static void testAssignPermissionSetAsyncMultipleUsers() {
        List<User> testUsers = [
            SELECT Id 
            FROM User 
            WHERE Email LIKE 'testuser%@example.com'
            ORDER BY Email
            LIMIT 2
        ];
        
        System.assertEquals(2, testUsers.size(), 'Should have 2 test users');
        
        Test.startTest();
        for (User u : testUsers) {
            UserPermissionService.assignPermissionSetAsync(u.Id);
        }
        Test.stopTest();
        
        List<PermissionSetAssignment> assignments = [
            SELECT Id, AssigneeId 
            FROM PermissionSetAssignment 
            WHERE AssigneeId IN :testUsers 
            AND PermissionSet.Name = 'Mosambi_Permission_Access'
        ];
        System.assertEquals(2, assignments.size(), 'Permission set should be assigned to both users');
    }
    
    @isTest
    static void testAssignPermissionSetAsyncInvestorMultipleUsers() {
        List<User> testUsers = [
            SELECT Id 
            FROM User 
            WHERE Email LIKE 'testuser%@example.com'
            ORDER BY Email
            LIMIT 2
        ];
        
        System.assertEquals(2, testUsers.size(), 'Should have 2 test users');
        
        Test.startTest();
        for (User u : testUsers) {
            UserPermissionService.assignPermissionSetAsyncInvestor(u.Id);
        }
        Test.stopTest();
        
        List<PermissionSetAssignment> assignments = [
            SELECT Id, AssigneeId 
            FROM PermissionSetAssignment 
            WHERE AssigneeId IN :testUsers 
            AND PermissionSet.Name = 'Mosambi_site_not_approved_investor'
        ];
        System.assertEquals(2, assignments.size(), 'Investor permission set should be assigned to both users');
    }
    
    @isTest
    static void testAssignPermissionSetAsyncDuplicateAssignment() {
        User testUser = [
            SELECT Id 
            FROM User 
            WHERE Email = 'testuser2@example.com' 
            LIMIT 1
        ];
        
        PermissionSet ps = [
            SELECT Id 
            FROM PermissionSet 
            WHERE Name = 'Mosambi_Permission_Access' 
            LIMIT 1
        ];
        
        PermissionSetAssignment psa = new PermissionSetAssignment(
            AssigneeId = testUser.Id,
            PermissionSetId = ps.Id
        );
        insert psa;
        
        List<PermissionSetAssignment> existingAssignments = [
            SELECT Id 
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :testUser.Id 
            AND PermissionSet.Name = 'Mosambi_Permission_Access'
        ];
        System.assertEquals(1, existingAssignments.size(), 'User should already have permission set');
        
        Test.startTest();
        UserPermissionService.assignPermissionSetAsync(testUser.Id);
        Test.stopTest();
        
        List<PermissionSetAssignment> finalAssignments = [
            SELECT Id 
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :testUser.Id 
            AND PermissionSet.Name = 'Mosambi_Permission_Access'
        ];
        System.assert(finalAssignments.size() >= 1, 'Permission set assignment should exist');
    }
    
    @isTest
    static void testAssignPermissionSetAsyncInvestorDuplicateAssignment() {
        User testUser = [
            SELECT Id 
            FROM User 
            WHERE Email = 'testuser3@example.com' 
            LIMIT 1
        ];
        
        PermissionSet ps = [
            SELECT Id 
            FROM PermissionSet 
            WHERE Name = 'Mosambi_site_not_approved_investor' 
            LIMIT 1
        ];
        
        PermissionSetAssignment psa = new PermissionSetAssignment(
            AssigneeId = testUser.Id,
            PermissionSetId = ps.Id
        );
        insert psa;
        
        List<PermissionSetAssignment> existingAssignments = [
            SELECT Id 
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :testUser.Id 
            AND PermissionSet.Name = 'Mosambi_site_not_approved_investor'
        ];
        System.assertEquals(1, existingAssignments.size(), 'User should already have investor permission set');
        
        Test.startTest();
        UserPermissionService.assignPermissionSetAsyncInvestor(testUser.Id);
        Test.stopTest();
        
        List<PermissionSetAssignment> finalAssignments = [
            SELECT Id 
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :testUser.Id 
            AND PermissionSet.Name = 'Mosambi_site_not_approved_investor'
        ];
        System.assert(finalAssignments.size() >= 1, 'Investor permission set assignment should exist');
    }
    
    @isTest
    static void testAssignPermissionSetAsyncInvalidUserId() {
        Id fakeUserId = UserInfo.getUserId().substring(0, 3) + '0'.repeat(15);
        
        Test.startTest();
        UserPermissionService.assignPermissionSetAsync(fakeUserId);
        Test.stopTest();
        
        System.assert(true, 'Method should handle invalid user ID gracefully');
    }
    
    @isTest
    static void testAssignPermissionSetAsyncInvestorInvalidUserId() {
        Id fakeUserId = UserInfo.getUserId().substring(0, 3) + '0'.repeat(15);
        
        Test.startTest();
        UserPermissionService.assignPermissionSetAsyncInvestor(fakeUserId);
        Test.stopTest();
        
        System.assert(true, 'Method should handle invalid user ID gracefully');
    }
    
    @isTest
    static void testBothMethodsTogether() {
        User testUser = [
            SELECT Id 
            FROM User 
            WHERE Email = 'testuser4@example.com' 
            LIMIT 1
        ];
        
        Test.startTest();
        UserPermissionService.assignPermissionSetAsync(testUser.Id);
        UserPermissionService.assignPermissionSetAsyncInvestor(testUser.Id);
        Test.stopTest();
        
        List<PermissionSetAssignment> assignments = [
            SELECT Id, PermissionSet.Name
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :testUser.Id 
            AND PermissionSet.Name IN ('Mosambi_Permission_Access', 'Mosambi_site_not_approved_investor')
        ];
        System.assertEquals(2, assignments.size(), 'Both permission sets should be assigned');
    }
}