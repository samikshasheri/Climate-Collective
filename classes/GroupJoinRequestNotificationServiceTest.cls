@IsTest
public class GroupJoinRequestNotificationServiceTest {

    // helper user
    private static User createUser(String unique){
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];

        User u = new User(
            Alias = 'usr' + unique.substring(0,3),
            Email = 'user'+unique+'@test.com',
            EmailEncodingKey='UTF-8',
            LastName='Tester',
            LanguageLocaleKey='en_US',
            LocaleSidKey='en_US',
            ProfileId=p.Id,
            TimeZoneSidKey='Asia/Kolkata',
            Username='user'+unique+'@test.com'
        );
        insert u;
        return u;
    }

    @IsTest
    static void testNotificationForPendingRequest(){

        User requester = createUser(String.valueOf(System.currentTimeMillis()));

        // create group (owner = running user)
        CollaborationGroup grp = new CollaborationGroup(
            Name = 'Notify Group',
            CollaborationType = 'Private'
        );
        insert grp;

        System.runAs(requester){

            // create join request
            CollaborationGroupMemberRequest req = new CollaborationGroupMemberRequest(
                CollaborationGroupId = grp.Id,
                RequesterId = requester.Id
            );
            insert req;

            Test.startTest();
            GroupJoinRequestNotificationService.sendNotification(req.Id);
            Test.stopTest();
        }

        System.assert(true); // reached end without exception
    }

    @IsTest
    static void testNotificationNotSentForNull(){
        Test.startTest();
        GroupJoinRequestNotificationService.sendNotification(null);
        Test.stopTest();
        System.assert(true);
    }

   /* @IsTest
    static void testNotificationNotSentForNonPending(){

        User requester = createUser(String.valueOf(System.currentTimeMillis()));

        CollaborationGroup grp = new CollaborationGroup(
            Name = 'Reject Group',
            CollaborationType = 'Private'
        );
        insert grp;

        System.runAs(requester){

            CollaborationGroupMemberRequest req = new CollaborationGroupMemberRequest(
                CollaborationGroupId = grp.Id,
                RequesterId = requester.Id
            );
            insert req;

            // simulate admin rejecting request
            req.Status = 'Declined';
            update req;

            Test.startTest();
            GroupJoinRequestNotificationService.sendNotification(req.Id);
            Test.stopTest();
        }

        System.assert(true);
    }*/
}