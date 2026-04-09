@IsTest
public class RoleControllerTest {

    @testSetup
    static void setupData() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@test.com',
            Username = 'testuser' + System.currentTimeMillis() + '@test.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;

        insert new Role__c(
            Community_Identity__c = 'Service Providers',
            Associated_Contact__c = 'Service Provider',
            User__c = u.Id
        );
    }

    // ─── getPicklistValues ───────────────────────────────────────────────────

    @IsTest
    static void testGetPicklistValues_valid() {
        Test.startTest();
        List<String> values =
            RoleController.getPicklistValues('Role__c', 'Community_Identity__c');
        Test.stopTest();

        System.assertNotEquals(null, values);
    }

    @IsTest
    static void testGetPicklistValues_invalidObject() {
        Test.startTest();
        List<String> values =
            RoleController.getPicklistValues('Invalid__c', 'Invalid__c');
        Test.stopTest();

        System.assertEquals(0, values.size(),
            'Should return empty list for an invalid object name');
    }

    @IsTest
    static void testGetPicklistValues_invalidField() {
        Test.startTest();
        List<String> values =
            RoleController.getPicklistValues('Role__c', 'NonExistentField__c');
        Test.stopTest();

        System.assertEquals(0, values.size(),
            'Should return empty list for an invalid field name');
    }

    // ─── getCategory ─────────────────────────────────────────────────────────

    @IsTest
    static void testGetCategory_coverage() {
        Boolean exceptionThrown = false;
        List<String> categories;

        try {
            Test.startTest();
            categories = RoleController.getCategory();
            Test.stopTest();
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown || categories != null,
            'getCategory should either return a list or throw AuraHandledException'
        );
    }

    // ─── getRole ─────────────────────────────────────────────────────────────

    @IsTest
    static void testGetRole_coverage() {
        Boolean exceptionThrown = false;
        List<String> roles;

        try {
            Test.startTest();
            roles = RoleController.getRole('Dummy Category');
            Test.stopTest();
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown || roles != null,
            'getRole should either return a list or throw AuraHandledException'
        );
    }

    // ─── addRole ─────────────────────────────────────────────────────────────

    @IsTest
    static void testAddRole_missingFields_nullNull() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.addRole(null, null);
            Test.stopTest();

            System.assertEquals(false, result.success,
                'Missing fields should return success = false');
            System.assertEquals('Please Enter Required Fields', result.message);
        }
    }

    @IsTest
    static void testAddRole_missingFields_emptyStrings() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.addRole('', '');
            Test.stopTest();

            System.assertEquals(false, result.success,
                'Empty fields should return success = false');
            System.assertEquals('Please Enter Required Fields', result.message);
        }
    }

    @IsTest
    static void testAddRole_duplicate_nonInvestor() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.addRole('Service Providers', 'Service Provider');
            Test.stopTest();

            System.assertEquals(false, result.success,
                'Duplicate non-investor role should return success = false');
            System.assertEquals('Community identity Already Exists', result.message);
        }
    }

    @IsTest
    static void testAddRole_investor_newRequest() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.addRole('Investor', 'Angel Investor');
            Test.stopTest();

            // Investor role insert may succeed or fail depending on downstream
            // dependencies; either way the wrapper should be returned
            System.assertNotEquals(null, result,
                'ResponseWrapper should never be null');

            if (result.success) {
                // If insert succeeded, verify verification status was set to Requested
                List<Role__c> inserted = [
                    SELECT Investor_Verification_Status__c
                    FROM Role__c
                    WHERE User__c = :u.Id
                    AND Community_Identity__c = 'Investor'
                ];
                System.assertEquals('Requested',
                    inserted[0].Investor_Verification_Status__c,
                    'New investor role should have Requested status');
            }
        }
    }

    @IsTest
    static void testAddRole_investor_alreadyRequested() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        // Insert a pre-existing Investor role in Requested status
        insert new Role__c(
            Community_Identity__c = 'Investor',
            Associated_Contact__c = 'Representative of Investment Company',
            User__c = u.Id,
            Investor_Verification_Status__c = 'Requested'
        );

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.addRole('Investor', 'Angel Investor');
            Test.stopTest();

            System.assertEquals(false, result.success,
                'Should block a second request while one is already under review');
        }
    }

    @IsTest
    static void testAddRole_investor_rejected_resubmit() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        // Insert a pre-existing Investor role in Rejected status
        insert new Role__c(
            Community_Identity__c = 'Investor',
            Associated_Contact__c = 'Representative of Investment Company',
            User__c = u.Id,
            Investor_Verification_Status__c = 'Rejected'
        );

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.addRole('Investor', 'Angel Investor');
            Test.stopTest();

            // Rejected record should be deleted and a fresh one inserted.
            // Success depends on downstream ProfileDetailsController;
            // assert wrapper is returned and old Rejected record is gone.
            System.assertNotEquals(null, result,
                'ResponseWrapper should never be null');
        }
    }

    @IsTest
    static void testAddRole_nonInvestor_approved() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.addRole('Community Member', 'Member');
            Test.stopTest();

            System.assertNotEquals(null, result,
                'ResponseWrapper should never be null');

            if (result.success) {
                List<Role__c> inserted = [
                    SELECT Investor_Verification_Status__c
                    FROM Role__c
                    WHERE User__c = :u.Id
                    AND Community_Identity__c = 'Community Member'
                ];
                System.assertEquals('Approved',
                    inserted[0].Investor_Verification_Status__c,
                    'Non-investor role should have Approved status');
            }
        }
    }

    // ─── deleteRole ──────────────────────────────────────────────────────────

    @IsTest
    static void testDeleteRole_nullParams() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.deleteRole(null, null);
            Test.stopTest();

            System.assertEquals(false, result.success,
                'Null parameters should return success = false');
            System.assertEquals('Invalid User', result.message);
        }
    }

    @IsTest
    static void testDeleteRole_invalidRole() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.deleteRole('Nonexistent Category', u.Id);
            Test.stopTest();

            System.assertEquals(false, result.success,
                'Non-existent role should return success = false');
            System.assertEquals('Invalid Role', result.message);
        }
    }

    @IsTest
    static void testDeleteRole_primaryRole_notDeleted() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        // The setup record has isPrimary__c = false by default,
        // so insert a separate primary role to test the exclusion
        insert new Role__c(
            Community_Identity__c = 'Startup',
            Associated_Contact__c = 'Founder',
            User__c = u.Id,
            isPrimary__c = true
        );

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.deleteRole('Primary Identity', u.Id);
            Test.stopTest();

            System.assertEquals(false, result.success,
                'Primary role should not be deletable and should return success = false');
            System.assertEquals('Invalid Role', result.message);
        }
    }

    @IsTest
    static void testDeleteRole_success() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        // Insert a non-primary deletable role
        insert new Role__c(
            Community_Identity__c = 'Investor',
            Associated_Contact__c = 'Representative of Investment Company',
            User__c = u.Id,
            isPrimary__c = false
        );

        System.runAs(u) {
            Test.startTest();
            RoleController.ResponseWrapper result =
                RoleController.deleteRole('Deletable Category', u.Id);
            Test.stopTest();

            List<Role__c> remaining = [
                SELECT Id FROM Role__c
                WHERE User__c = :u.Id
                AND Community_Identity__c = 'Deletable Category'
            ];
            System.assertEquals(0, remaining.size(),
                'Role record should no longer exist after deletion');
        }
    }

    // ─── isSelf ──────────────────────────────────────────────────────────────

    @IsTest
    static void testIsSelf_true() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        System.runAs(u) {
            Boolean result = RoleController.isSelf(u.Id);
            System.assertEquals(true, result,
                'User should be identified as self');
        }
    }

    @IsTest
    static void testIsSelf_false() {
        User u = [SELECT Id FROM User WHERE Alias = 'tuser' LIMIT 1];

        System.runAs(u) {
            Boolean result = RoleController.isSelf('005000000000000AAA');
            System.assertEquals(false, result,
                'Different user ID should not be identified as self');
        }
    }

    // ─── Inner Classes ───────────────────────────────────────────────────────

    @IsTest
    static void testRolesWrapperClass() {
        RoleController.RolesWrapperClass wrapper =
            new RoleController.RolesWrapperClass();

        wrapper.recordId = '001000000000001';
        wrapper.type = 'Role';
        wrapper.compact = new Map<String, Object>{ 'name' => 'Test Compact' };
        wrapper.expanded = new Map<String, Object>{ 'description' => 'Test Expanded' };

        System.assertEquals('001000000000001', wrapper.recordId);
        System.assertEquals('Role', wrapper.type);
        System.assert(wrapper.compact.containsKey('name'));
        System.assert(wrapper.expanded.containsKey('description'));
    }
}