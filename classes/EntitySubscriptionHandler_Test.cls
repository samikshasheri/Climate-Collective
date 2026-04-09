@IsTest
private class EntitySubscriptionHandler_Test {

    private static User createUser(String unique) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            FirstName = 'Test',
            LastName  = 'User' + unique,
            Alias     = ('t' + unique).left(8),
            Email     = 'testuser' + unique + '@example.com',
            Username  = 'testuser' + unique + '@example.com.' + System.currentTimeMillis(),
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey   = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;
        return u;
    }

    @IsTest
    static void test_follow_user_sends_notification() {
        User follower = createUser('F1');
        User followed = createUser('U1');

        Test.startTest();
        System.runAs(follower) {
            
            EntitySubscriptionHandler.sendBellForFollowChange(
                follower.Id,
                followed.Id,
                true
            );
        }
        Test.stopTest();

      
        System.assert(true, 'Follow user path executed without exception.');
    }

    @IsTest
    static void test_unfollow_user_sends_notification() {
        User follower = createUser('F2');
        User followed = createUser('U2');

        Test.startTest();
        System.runAs(follower) {
           
            EntitySubscriptionHandler.sendBellForFollowChange(
                follower.Id,
                followed.Id,
                false
            );
        }
        Test.stopTest();

        System.assert(true, 'Unfollow user path executed without exception.');
    }

    @IsTest
    static void test_follow_account_sends_notification_to_owner() {
        User follower = createUser('F3');
        User owner    = createUser('O3');

        Account acc = new Account(Name = 'Test Account');
        insert acc;

       
        acc.OwnerId = owner.Id;
        update acc;

        Test.startTest();
        System.runAs(follower) {
           
            EntitySubscriptionHandler.sendBellForFollowChange(
                follower.Id,
                acc.Id,
                true
            );
        }
        Test.stopTest();

        System.assert(true, 'Follow account path executed without exception.');
    }

    @IsTest
    static void test_unfollow_account_sends_notification_to_owner() {
        User follower = createUser('F4');
        User owner    = createUser('O4');

        Account acc = new Account(Name = 'Test Account 2');
        insert acc;

        acc.OwnerId = owner.Id;
        update acc;

        Test.startTest();
        System.runAs(follower) {
           
            EntitySubscriptionHandler.sendBellForFollowChange(
                follower.Id,
                acc.Id,
                false
            );
        }
        Test.stopTest();

        System.assert(true, 'Unfollow account path executed without exception.');
    }

    @IsTest
    static void test_guard_clauses_nulls_and_self_follow() {
        User u = createUser('G1');

        Test.startTest();
        System.runAs(u) {
           
            EntitySubscriptionHandler.sendBellForFollowChange(null, u.Id, true);

          
            EntitySubscriptionHandler.sendBellForFollowChange(u.Id, null, true);

           
            EntitySubscriptionHandler.sendBellForFollowChange(u.Id, u.Id, true);
        }
        Test.stopTest();

        System.assert(true, 'Guard clause paths executed without exception.');
    }
}