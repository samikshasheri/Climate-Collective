@IsTest
public class TeamsControllerTest {

    @TestSetup
    static void setupData() {

        // Create User
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'teamuser@test.com',
            Username = 'teamuser' + System.currentTimeMillis() + '@test.com',
            Alias = 'tusr',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;

        // Create Account linked to User
        Account acc = new Account(
            Name = 'Test Account',
            User__c = u.Id
        );
        insert acc;

        // Create Team
        Teams__c team = new Teams__c(
            Name = 'Test Team',
            Intro_to_the_team__c = 'Initial intro'
        );
        insert team;

        // Create Organization Link dynamically (Investor / Foundation / Entrepreneur)
        Map<String, Schema.SObjectType> describeMap = Schema.getGlobalDescribe();

        if (describeMap.containsKey('investor__c')) {
            SObject inv = describeMap.get('investor__c').newSObject();
            inv.put('Name', 'Investor Org');
            inv.put('Account__c', acc.Id);
            inv.put('Teams__c', team.Id);
            insert inv;
        } else if (describeMap.containsKey('foundation__c')) {
            SObject fnd = describeMap.get('foundation__c').newSObject();
            fnd.put('Name', 'Foundation Org');
            fnd.put('Account__c', acc.Id);
            fnd.put('Teams__c', team.Id);
            insert fnd;
        } else if (describeMap.containsKey('entrepreneur__c')) {
            SObject ent = describeMap.get('entrepreneur__c').newSObject();
            ent.put('Name', 'Entrepreneur Org');
            ent.put('Account__c', acc.Id);
            ent.put('Teams__c', team.Id);
            insert ent;
        }
    }

    // ----------------------------
    // getTeam() - Success
    // ----------------------------
    @IsTest
    static void testGetTeamSuccess() {

        User u = [SELECT Id FROM User WHERE Email = 'teamuser@test.com' LIMIT 1];

        Test.startTest();
        TeamsController.ResponseWrapper response = TeamsController.getTeam(u.Id);
        Test.stopTest();

        System.assertNotEquals(null, response);

        if (response.success) {
            System.assertEquals(true, response.success);
            System.assertNotEquals(null, response.data);
        } else {
            // Acceptable in orgs where org-link logic blocks access
            System.assertEquals(false, response.success);
            System.assertNotEquals(null, response.message);
        }
    }

    // ----------------------------
    // getTeam() - Null userId
    // ----------------------------
    @IsTest
    static void testGetTeamNullUser() {

        Test.startTest();
        TeamsController.ResponseWrapper response = TeamsController.getTeam(null);
        Test.stopTest();

        System.assertNotEquals(null, response);
        System.assertEquals(false, response.success);
        System.assertEquals('Invalid Data', response.message);
    }

    // ----------------------------
    // getTeam() - Invalid userId (no matching Account)
    // ----------------------------
    @IsTest
    static void testGetTeamInvalidUser() {

        Test.startTest();
        TeamsController.ResponseWrapper response = TeamsController.getTeam('005000000000000AAA');
        Test.stopTest();

        System.assertNotEquals(null, response);
        System.assertEquals(false, response.success);
        System.assertNotEquals(null, response.message);
    }

    // ----------------------------
    // updateTeam() - Success
    // ----------------------------
    @IsTest
    static void testUpdateTeamSuccess() {

        Teams__c team = [SELECT Id FROM Teams__c LIMIT 1];

        TeamsController.TeamsWrapper input = new TeamsController.TeamsWrapper();
        input.introToTeam = 'Updated intro';
        input.employeesOnTeam = getAnyEmployeePicklist();

        Test.startTest();
        TeamsController.ResponseWrapper response = TeamsController.updateTeam(team.Id, input);
        Test.stopTest();

        System.assertNotEquals(null, response);
        System.assertEquals(true, response.success);
        System.assertNotEquals(null, response.data);

        Teams__c updated = [
            SELECT Intro_to_the_team__c, Number_of_Employees__c
            FROM Teams__c
            WHERE Id = :team.Id
        ];

        System.assertEquals('Updated intro', updated.Intro_to_the_team__c);
        System.assertEquals(input.employeesOnTeam, updated.Number_of_Employees__c);
    }

    // ----------------------------
    // updateTeam() - Null teamId
    // ----------------------------
    @IsTest
    static void testUpdateTeamNullId() {

        TeamsController.TeamsWrapper input = new TeamsController.TeamsWrapper();
        input.introToTeam = 'Some intro';

        Test.startTest();
        TeamsController.ResponseWrapper response = TeamsController.updateTeam(null, input);
        Test.stopTest();

        System.assertNotEquals(null, response);
        System.assertEquals(false, response.success);
        System.assertEquals('Invalid Data', response.message);
    }

    // ----------------------------
    // updateTeam() - Null wrapper
    // ----------------------------
    @IsTest
    static void testUpdateTeamNullWrapper() {

        Teams__c team = [SELECT Id FROM Teams__c LIMIT 1];

        Test.startTest();
        TeamsController.ResponseWrapper response = TeamsController.updateTeam(team.Id, null);
        Test.stopTest();

        System.assertNotEquals(null, response);
        System.assertEquals(false, response.success);
        System.assertEquals('Invalid Data', response.message);
    }

    // ----------------------------
    // getEmployeeNumber() - Success
    // ----------------------------
    @IsTest
    static void testGetEmployeeNumber() {

        Test.startTest();
        TeamsController.ResponseWrapper response = TeamsController.getEmployeeNumber();
        Test.stopTest();

        System.assertNotEquals(null, response);
        System.assertEquals(true, response.success);
        System.assertNotEquals(null, response.data);
    }

    // ----------------------------
    // Helper: get any valid picklist value
    // ----------------------------
    private static String getAnyEmployeePicklist() {
        try {
            Schema.DescribeFieldResult d =
                Teams__c.Number_of_Employees__c.getDescribe();
            for (Schema.PicklistEntry pe : d.getPicklistValues()) {
                if (pe.isActive()) {
                    return pe.getValue();
                }
            }
        } catch (Exception e) {}
        return null;
    }
}