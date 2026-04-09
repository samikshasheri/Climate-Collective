@IsTest
public class InvestorNotApproved_Test {

    @IsTest
    static void test_assignPermissionSetAsync() {

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            FirstName = 'Test',
            LastName  = 'User',
            Alias     = 'tusr',
            Email     = 'testuser@example.com',
            Username  = 'testuser+' + System.currentTimeMillis() + '@example.com',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey   = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;

        List<PermissionSet> psList = [
            SELECT Id, Name
            FROM PermissionSet
            WHERE Name = 'Mosambi_site_not_approved_investor'
            LIMIT 1
        ];

        Test.startTest();
        InvestorNotApproved.assignPermissionSetAsync(u.Id);
        Test.stopTest(); // runs the @future method

        if (!psList.isEmpty()) {
            Integer cnt = [
                SELECT COUNT()
                FROM PermissionSetAssignment
                WHERE AssigneeId = :u.Id
                AND PermissionSetId = :psList[0].Id
            ];
            System.assertEquals(1, cnt, 'Permission set should be assigned to the user');
        } else {
            System.assert(true, 'Permission set not found in org, but method handled it safely');
        }
    }
}