@isTest
public class DeactivateUsersAsyncTest {

    @TestSetup
    static void setupTestData() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        List<User> testUsers = new List<User>();
        for (Integer i = 0; i < 3; i++) {
            testUsers.add(new User(
                FirstName = 'Test',
                LastName = 'User' + i,
                Email = 'testuser' + i + '@example.com',
                Username = 'user' + i + '@example.com.test'+i,
                Alias = 'tuser' + i,
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = p.Id,
                IsActive = true
            ));
        }
        insert testUsers;
    }

    @isTest
    static void testDeactivateActiveUsers() {
        List<User> activeUsers = [SELECT Id FROM User WHERE Username LIKE '%@example.com.test1' AND IsActive = true];
        List<Id> userIds = new List<Id>();
        for (User u : activeUsers) {
            userIds.add(u.Id);
        }

        Test.startTest();
        DeactivateUsersAsync.deactivate(userIds);
        Test.stopTest();

        List<User> deactivatedUsers = [SELECT Id, IsActive FROM User WHERE Id IN :userIds];
        for (User u : deactivatedUsers) {
            System.assertEquals(false, u.IsActive, 'User should be deactivated');
        }
    }

    @isTest
    static void testDeactivateAlreadyInactiveUsers() {
        List<User> users = [SELECT Id FROM User WHERE Username LIKE '%@example.com.test1'];
        for (User u : users) {
            u.IsActive = false;
        }
        update users;

        List<Id> userIds = new List<Id>();
        for (User u : users) {
            userIds.add(u.Id);
        }

        Test.startTest();
        DeactivateUsersAsync.deactivate(userIds);
        Test.stopTest();

        List<User> result = [SELECT Id, IsActive FROM User WHERE Id IN :userIds];
        for (User u : result) {
            System.assertEquals(false, u.IsActive, 'User should remain inactive');
        }
    }

    @isTest
    static void testDeactivateWithEmptyList() {
        Test.startTest();
        DeactivateUsersAsync.deactivate(new List<Id>());
        Test.stopTest();

        System.assert(true, 'Empty list should be handled gracefully');
    }

    @isTest
    static void testDeactivatePartialActiveUsers() {
        List<User> users = [SELECT Id FROM User WHERE Username LIKE '%@example.com.test1'];

        users[0].IsActive = false;
        update users[0];

        List<Id> userIds = new List<Id>();
        for (User u : users) {
            userIds.add(u.Id);
        }

        Test.startTest();
        DeactivateUsersAsync.deactivate(userIds);
        Test.stopTest();

        List<User> result = [SELECT Id, IsActive FROM User WHERE Id IN :userIds];
        for (User u : result) {
            System.assertEquals(false, u.IsActive, 'All users should be deactivated');
        }
    }
}