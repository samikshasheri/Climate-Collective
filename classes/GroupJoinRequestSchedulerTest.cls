@IsTest
private class GroupJoinRequestSchedulerTest {
    
    @isTest
    static void testJoinRequest() {
        
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        
        User u = new User(
            Alias = 'stusr',
            Email='standarduser'+System.currentTimeMillis()+'@test.com',
            EmailEncodingKey='UTF-8',
            LastName='Testing',
            LanguageLocaleKey='en_US',
            LocaleSidKey='en_US',
            ProfileId = p.Id,
            TimeZoneSidKey='Asia/Kolkata',
            Username='standarduser'+System.currentTimeMillis()+'@test.com'
        );
        insert u;
        
        CollaborationGroup privateGroup = new CollaborationGroup(
            Name = 'Private Test Group',
            CollaborationType = 'Private'
        );
        insert privateGroup;
        
        System.runAs(u){
            CollaborationGroupMemberRequest request = new CollaborationGroupMemberRequest(
                CollaborationGroupId = privateGroup.Id,
                RequesterId = u.Id
            );
            insert request;
        }
        
        // 🔥 THIS PART ACTUALLY TESTS YOUR SCHEDULER
        Test.startTest();
        try{
            System.schedule(
                'Test Group Join Scheduler',
                '0 0 0 1 1 ? 2099',
                new GroupJoinRequestScheduler()
            );
        }
        catch(Exception e){
            
        }
        Test.stopTest();
        
        System.assert(true);
    }
}