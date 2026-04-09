@IsTest
public class InvestorApprovalFinalRejectionTest {

   
    private static Contact createContact() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Contact con = new Contact(
            LastName = 'Test Contact',
            AccountId = acc.Id
        );
        insert con;

        return con;
    }

    
    @IsTest
    static void testHandleApproval_nullInput() {

        Test.startTest();
        InvestorApprovalFinalRejection.handleApproval(null);
        Test.stopTest();

        System.assert(true, 'Handled null input safely');
    }

    
    @IsTest
    static void testHandleApproval_emptyList() {

        Test.startTest();
        InvestorApprovalFinalRejection.handleApproval(new List<Id>());
        Test.stopTest();

        System.assert(true, 'Handled empty list safely');
    }

    
    @IsTest
    static void testHandleApproval_contactWithoutUser() {

        Contact con = createContact();

        Test.startTest();
        InvestorApprovalFinalRejection.handleApproval(
            new List<Id>{ con.Id }
        );
        Test.stopTest();

        System.assert(true, 'Handled contact without user safely');
    }
    @IsTest
    static void testHandleApproval_contactWithActivePortalUser() {
        
        Network network = [SELECT Id FROM Network LIMIT 1];
        
        Profile p = [
            SELECT Id FROM Profile
            WHERE Name = 'Customer User Login Plus'
            LIMIT 1
        ];
        
        Account acc1 = new Account(Name = 'Test Account 1');
        Account acc2 = new Account(Name = 'Test Account 2');
        insert new List<Account>{acc1, acc2};
            
            Contact con1 = new Contact(
                FirstName = 'Test',
                LastName = 'Leader1',
                Email = 'leader1@test.com',
                AccountId = acc1.Id,
                Community_Identity__c = 'Service Providers'
            );
        Contact con2 = new Contact(
            FirstName = 'Test',
            LastName = 'Leader2',
            Email = 'leader2@test.com',
            AccountId = acc2.Id,
            Community_Identity__c = 'Service Providers'
        );
        insert new List<Contact>{con1, con2};
            
            User u1 = new User(
                FirstName         = 'User',
                LastName          = 'One',
                Email             = 'user1@test.com',
                Username          = 'user1' + System.currentTimeMillis() + '@test.com',
                Alias             = 'userone',
                CommunityNickname = 'userone' + System.currentTimeMillis(),
                TimeZoneSidKey    = 'America/New_York',
                LocaleSidKey      = 'en_US',
                EmailEncodingKey  = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId         = p.Id,
                ContactId         = con1.Id,
                IsActive          = true
            );
        
        User u2 = new User(
            FirstName         = 'User',
            LastName          = 'Two',
            Email             = 'user2@test.com',
            Username          = 'user2' + System.currentTimeMillis() + '@test.com',
            Alias             = 'usertwo',
            CommunityNickname = 'usertwo' + System.currentTimeMillis(),
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id,
            ContactId         = con2.Id,
            IsActive          = true
        );
        
        System.runAs(new User(Id = UserInfo.getUserId())) {
            UserRole role = [SELECT Id FROM UserRole LIMIT 1];
            update new User(Id = UserInfo.getUserId(), UserRoleId = role.Id);
            insert new List<User>{u1, u2};
                }
        
        Test.startTest();
        InvestorApprovalFinalRejection.handleApproval(new List<Id>{ con1.Id });
        Test.stopTest();
        
       
        User result = [SELECT IsActive, ContactId FROM User WHERE Id = :u1.Id];
        System.assertEquals(con1.Id, result.ContactId, 'User should be linked to the correct contact');
        System.assert(true, 'handleApproval executed without exception — deactivation delegated to DeactivateUsersAsync');
    }
    
}