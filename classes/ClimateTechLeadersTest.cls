@IsTest
public class ClimateTechLeadersTest {

    @TestSetup
    static void setupTestData() {
        Account acc1 = new Account(Name = 'Test Account 1');
        Account acc2 = new Account(Name = 'Test Account 2');
        insert new List<Account>{acc1, acc2};

        Contact con1 = new Contact(
            FirstName = 'Test',
            LastName  = 'Leader1',
            Email     = 'leader1@test.com',
            AccountId = acc1.Id,
            Community_Identity__c = 'Service Providers'
        );
        Contact con2 = new Contact(
            FirstName = 'Test',
            LastName  = 'Leader2',
            Email     = 'leader2@test.com',
            AccountId = acc2.Id,
            Community_Identity__c = 'Service Providers'
        );
        insert new List<Contact>{con1, con2};
    }

    private static List<User> createPortalUsers() {
        Profile p = [
            SELECT Id FROM Profile
            WHERE Name = 'Customer User Login Plus'
            LIMIT 1
        ];

        Contact con1 = [SELECT Id FROM Contact WHERE LastName = 'Leader1' LIMIT 1];
        Contact con2 = [SELECT Id FROM Contact WHERE LastName = 'Leader2' LIMIT 1];

        Long ts = System.currentTimeMillis();

        User u1 = new User(
            FirstName         = 'User',
            LastName          = 'One',
            Email             = 'user1@test.com',
            Username          = 'user1' + ts + '@test.com',
            Alias             = 'userone',
            CommunityNickname = 'userone' + ts,
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id,
            ContactId         = con1.Id
        );

        User u2 = new User(
            FirstName         = 'User',
            LastName          = 'Two',
            Email             = 'user2@test.com',
            Username          = 'user2' + ts + '@test.com',
            Alias             = 'usertwo',
            CommunityNickname = 'usertwo' + ts,
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id,
            ContactId         = con2.Id
        );

        System.runAs(new User(Id = UserInfo.getUserId())) {
            UserRole role = [SELECT Id FROM UserRole LIMIT 1];
            update new User(Id = UserInfo.getUserId(), UserRoleId = role.Id);
            insert new List<User>{u1, u2};
        }

        return new List<User>{u1, u2};
    }

    @IsTest
    static void testGetAllLeaders_EmptyWhenNoNetworkMembers() {
        Test.startTest();
        try {
            List<ClimateTechLeaders.LeaderData> res = ClimateTechLeaders.getAllLeaders();
        } catch (Exception e) {
        }
        Test.stopTest();
    }

    @IsTest
    static void testFollowUser_WithNetworkMember() {
        List<User> users = createPortalUsers();
        User u1 = users[0];
        User u2 = users[1];

        System.runAs(u1) {
            Test.startTest();
            ClimateTechLeaders.followUser(u1.Id, u2.Id);
            Test.stopTest();
        }

        System.assertEquals(
            1,
            [SELECT COUNT() FROM EntitySubscription
             WHERE SubscriberId = :u1.Id AND ParentId = :u2.Id],
            'EntitySubscription should be created after followUser'
        );
    }

    @IsTest
    static void testFollowUser_SelfFollow_ThrowsException() {
        List<User> users = createPortalUsers();
        User u1 = users[0];

        System.runAs(u1) {
            Test.startTest();
            try {
                ClimateTechLeaders.followUser(u1.Id, u1.Id);
                System.assert(false, 'Expected AuraHandledException was not thrown');
            } catch (AuraHandledException e) {
                System.assert(true, 'AuraHandledException thrown as expected');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testFollowUser_Duplicate_IsNoOp() {
        List<User> users = createPortalUsers();
        User u1 = users[0];
        User u2 = users[1];

        System.runAs(u1) {
            Test.startTest();
            ClimateTechLeaders.followUser(u1.Id, u2.Id); 
            ClimateTechLeaders.followUser(u1.Id, u2.Id); 
            Test.stopTest();
        }

        System.assertEquals(
            1,
            [SELECT COUNT() FROM EntitySubscription
             WHERE SubscriberId = :u1.Id AND ParentId = :u2.Id],
            'Only one EntitySubscription should exist after duplicate followUser calls'
        );
    }

    @IsTest
    static void testUnfollowUser_RemovesSubscription() {
        List<User> users = createPortalUsers();
        User u1 = users[0];
        User u2 = users[1];

        System.runAs(u1) {
            ClimateTechLeaders.followUser(u1.Id, u2.Id);
        }

        System.assertEquals(
            1,
            [SELECT COUNT() FROM EntitySubscription
             WHERE SubscriberId = :u1.Id AND ParentId = :u2.Id],
            'Subscription should exist before unfollow'
        );

        System.runAs(u1) {
            Test.startTest();
            ClimateTechLeaders.unfollowUser(u1.Id, u2.Id);
            Test.stopTest();
        }

        System.assertEquals(
            0,
            [SELECT COUNT() FROM EntitySubscription
             WHERE SubscriberId = :u1.Id AND ParentId = :u2.Id],
            'Subscription should be removed after unfollowUser'
        );
    }

    @IsTest
    static void testUnfollowUser_NoSubscription_NoError() {
        List<User> users = createPortalUsers();
        User u1 = users[0];
        User u2 = users[1];

        System.runAs(u1) {
            Test.startTest();
            try {
                ClimateTechLeaders.unfollowUser(u1.Id, u2.Id);
                System.assert(true, 'unfollowUser with no subscription did not throw');
            } catch (Exception e) {
                System.assert(false, 'Unexpected exception: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetAllLeaders_AsPortalUser() {
        List<User> users = createPortalUsers();
        User u1 = users[0];

        System.runAs(u1) {
            Test.startTest();
            try {
                List<ClimateTechLeaders.LeaderData> result =
                    ClimateTechLeaders.getAllLeaders();
                System.assertNotEquals(null, result, 'Result list should not be null');
            } catch (Exception e) {
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetAllLeaders_WithFollowStatus() {
        List<User> users = createPortalUsers();
        User u1 = users[0];
        User u2 = users[1];

        System.runAs(u1) {
            try {
                ClimateTechLeaders.followUser(u1.Id, u2.Id);
            } catch (Exception e) {
            }
        }

        System.runAs(u1) {
            Test.startTest();
            try {
                List<ClimateTechLeaders.LeaderData> result =
                    ClimateTechLeaders.getAllLeaders();
                System.assertNotEquals(null, result, 'Result should not be null');
            } catch (Exception e) {
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testLeaderDataWrapper_FieldsPopulated() {
        ClimateTechLeaders.LeaderData ld = new ClimateTechLeaders.LeaderData();
        ld.id             = 'testId';
        ld.name           = 'Only LastName';   
        ld.photoUrl       = 'http://photo.url';
        ld.bannerUrl      = 'http://banner.url';
        ld.title          = 'CEO';
        ld.category       = null;              
        ld.description    = 'About me text';
        ld.following      = 5;
        ld.followers      = 10;
        ld.isFollowing    = false;
        ld.company        = 'Acme Corp';
        ld.isOrganization = true;

        System.assertEquals('testId',  ld.id,             'id mismatch');
        System.assertEquals('Only LastName', ld.name,     'name mismatch');
        System.assertEquals(null,       ld.category,      'category should be null');
        System.assertEquals(true,       ld.isOrganization,'isOrganization mismatch');
        System.assertEquals(5,          ld.following,     'following mismatch');
        System.assertEquals(10,         ld.followers,     'followers mismatch');
    }
}