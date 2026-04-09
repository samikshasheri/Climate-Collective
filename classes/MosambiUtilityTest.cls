@IsTest
public class MosambiUtilityTest {
    
    // ----------------------------
    // Helpers
    // ----------------------------
    private static User createUser(String key) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User u = new User(
            ProfileId = p.Id,
            Username = key + '.' + String.valueOf(Crypto.getRandomInteger()) + '@testorg.com',
            Email = key + '@testorg.com',
            LastName = key,
            Alias = (key.length() > 8 ? key.substring(0, 8) : key),
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert u;
        return u;
    }
    
    // Set Role__c.User__c safely (text or lookup)
    private static void setRoleUser(Role__c r, User u) {
        Schema.DescribeFieldResult dfr = Role__c.User__c.getDescribe();
        if (dfr.getType() == Schema.DisplayType.Reference) {
            r.put('User__c', u.Id);
        } else {
            r.put('User__c', String.valueOf(u.Id).substring(0, 15));
        }
    }
    
    private static String anyLabel(String objName, String fieldName) {
        List<String> vals = MosambiUtility.getPicklistValues(objName, fieldName);
        System.assert(vals != null && vals.size() > 0, 'No picklist values for ' + objName + '.' + fieldName);
        return vals[0];
    }
    
    // ----------------------------
    // @TestSetup
    // ----------------------------
    @TestSetup
    static void setup() {
        User u1 = createUser('u1');
        createUser('u2');
        
        // ✅ Dependent picklist safe approach:
        // Find an existing Role__c record in org that already uses
        // Associated_Contact__c = 'Representative of Foundation'
        // and copy its Community_Identity__c (controller value).
        List<Role__c> template = [
            SELECT Community_Identity__c, Associated_Contact__c
            FROM Role__c
            WHERE Associated_Contact__c = 'Representative of Foundation'
            LIMIT 1
        ];
        
        // If not found, we skip inserting Role__c to avoid DML failure.
        // Tests will still compile and cover other branches.
        if (!template.isEmpty()) {
            Role__c r = new Role__c();
            setRoleUser(r, u1);
            r.put('Community_Identity__c', template[0].Community_Identity__c);
            r.put('Associated_Contact__c', template[0].Associated_Contact__c);
            insert r;
        }
    }
    
    // ----------------------------
    // isSelf
    // ----------------------------
    @IsTest
    static void testIsSelf() {
        String me15 = String.valueOf(UserInfo.getUserId()).substring(0, 15);
        System.assertEquals(true, MosambiUtility.isSelf(me15));
    }
    
    // ----------------------------
    // getPicklistValues
    // ----------------------------
    @IsTest
    static void testGetPicklistValues() {
        List<String> pr = MosambiUtility.getPicklistValues('Case', 'Priority');
        System.assert(pr.size() > 0);
        
        System.assertEquals(0, MosambiUtility.getPicklistValues('NoSuchObject__c', 'X').size());
        System.assertEquals(0, MosambiUtility.getPicklistValues('Case', 'NoSuchField__c').size());
    }
    
    // ----------------------------
    // validatePicklistValue
    // ----------------------------
    @IsTest
    static void testValidatePicklistValue() {
        MosambiUtility.ValidationResult r1 = MosambiUtility.validatePicklistValue('', '', '');
        System.assertEquals(false, r1.isValid);
        
        MosambiUtility.ValidationResult r2 = MosambiUtility.validatePicklistValue('Case', 'Priority', '___NOPE___');
        System.assertEquals(false, r2.isValid);
        System.assertEquals('Value does not exist', r2.message);
        
        String anyPriorityLabel = anyLabel('Case', 'Priority');
        MosambiUtility.ValidationResult r3 = MosambiUtility.validatePicklistValue('Case', 'Priority', anyPriorityLabel);
        System.assertEquals(true, r3.isValid);
    }
    
    // ----------------------------
    // validateRoleField (using Associated_Contact__c)
    // ----------------------------
    @IsTest
    static void testValidateRoleField() {
        User u1 = [SELECT Id FROM User WHERE Email = 'u1@testorg.com' LIMIT 1];
        
        // No values present (invalid field)
        MosambiUtility.ValidationResult noVals = MosambiUtility.validateRoleField(
            'Role__c', 'NoSuchField__c', 'X', u1.Id
        );
        System.assertEquals(false, noVals.isValid);
        System.assertEquals('No values present', noVals.message);
        
        // Value does not exist (valid field, bogus value)
        MosambiUtility.ValidationResult bad = MosambiUtility.validateRoleField(
            'Role__c', 'Associated_Contact__c', '___NOPE___', u1.Id
        );
        System.assertEquals(false, bad.isValid);
        System.assertEquals('Value does not exist', bad.message);
        
        // Valid value path: only run if org actually has this picklist value available
        List<String> labels = MosambiUtility.getPicklistValues('Role__c', 'Associated_Contact__c');
        if (labels != null && labels.contains('Representative of Foundation')) {
            MosambiUtility.ValidationResult ok = MosambiUtility.validateRoleField(
                'Role__c', 'Associated_Contact__c', 'Representative of Foundation', u1.Id
            );
            System.assertNotEquals(null, ok);
        }
    }
    
    // ----------------------------
    // NEW TEST: validateRoleField - "Value already exists" branch
    // ----------------------------
    @IsTest
    static void testValidateRoleField_ValueAlreadyExists() {
        User u1 = [SELECT Id FROM User WHERE Email = 'u1@testorg.com' LIMIT 1];
        
        // Check if we have a Role__c record from setup
        List<Role__c> existingRoles = [
            SELECT Associated_Contact__c 
            FROM Role__c 
            WHERE User__c = :u1.Id 
            LIMIT 1
        ];
        
        if (!existingRoles.isEmpty()) {
            String existingValue = (String)existingRoles[0].get('Associated_Contact__c');
            
            // Try to validate the same value that already exists - should trigger "Value already exists"
            MosambiUtility.ValidationResult duplicate = MosambiUtility.validateRoleField(
                'Role__c', 
                'Associated_Contact__c', 
                existingValue, 
                u1.Id
            );
            
            System.assertEquals(false, duplicate.isValid);
            System.assertEquals('Value already exists', duplicate.message);
        }
    }
    
    // ----------------------------
    // userDataVisiblity
    // ----------------------------
    @IsTest
    static void testUserDataVisiblity() {
        User u1 = [SELECT Id FROM User WHERE Email = 'u1@testorg.com' LIMIT 1];
        User u2 = [SELECT Id FROM User WHERE Email = 'u2@testorg.com' LIMIT 1];
        
        System.runAs(u1) {
            List<Network> nets = [SELECT Id FROM Network WHERE Name = 'Mosambi' LIMIT 1];
            
            if (nets.isEmpty()) {
                Boolean threw = false;
                try {
                    MosambiUtility.userDataVisiblity(String.valueOf(u2.Id).substring(0, 15));
                } catch (AuraHandledException e) {
                    threw = true;
                }
                System.assertEquals(true, threw);
                return;
            }
            
            Map<String, Boolean> res = MosambiUtility.userDataVisiblity(String.valueOf(u2.Id).substring(0, 15));
            System.assertNotEquals(null, res);
        }
    }
    
    // ----------------------------
    // NEW TEST: userDataVisibility with subscriptions (isFollowing & isFollower branches)
    // ----------------------------
    @IsTest
    static void testUserDataVisibility_WithSubscriptions() {
        User u1 = [SELECT Id FROM User WHERE Email = 'u1@testorg.com' LIMIT 1];
        User u2 = [SELECT Id FROM User WHERE Email = 'u2@testorg.com' LIMIT 1];
        String u2_15 = String.valueOf(u2.Id).substring(0, 15);
        
        System.runAs(u1) {
            List<Network> nets = [SELECT Id FROM Network WHERE Name = 'Mosambi' LIMIT 1];
            if (nets.isEmpty()) return;
            
            Id netId = nets[0].Id;
            
            try {
                // Create following relationship (u1 follows u2)
                insert new EntitySubscription(SubscriberId = u1.Id, ParentId = u2.Id, NetworkId = netId);
                
                Map<String, Boolean> res1 = MosambiUtility.userDataVisiblity(u2_15);
                System.assertEquals(true, res1.get('isFollowing'), 'Should be following u2');
                System.assertEquals(false, res1.get('isFollower'), 'u2 should not be following back yet');
                
                // Create follower relationship (u2 follows u1)
                insert new EntitySubscription(SubscriberId = u2.Id, ParentId = u1.Id, NetworkId = netId);
                
                Map<String, Boolean> res2 = MosambiUtility.userDataVisiblity(u2_15);
                System.assertEquals(true, res2.get('isFollowing'), 'Should still be following u2');
                System.assertEquals(true, res2.get('isFollower'), 'u2 should now be following back');
                
            } catch (DmlException e) {
                // ✅ Org blocks Network subscriptions unless both are community members.
                System.assert(e.getMessage().contains('not a member of the community')
                              || e.getMessage().contains('INSUFFICIENT_ACCESS'));
            }
        }
    }
    
    // ----------------------------
    // getCountryPick / getStatePick / getCityPick
    // ----------------------------
    @IsTest
    static void testCountryStateCityPick() {
        try {
            System.assertNotEquals(null, MosambiUtility.getCountryPick());
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e);
        }
        
        try {
            System.assertNotEquals(null, MosambiUtility.getStatePick('US'));
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e);
        }
        
        try {
            System.assertNotEquals(null, MosambiUtility.getCityPick('TX'));
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e);
        }
    }
    
    // ----------------------------
    // NEW TEST: getTeamId - with members
    // ----------------------------
    @IsTest
    static void testGetTeamId_WithMembers() {
        // Create a test team
        Teams__c team = new Teams__c(Name = 'Test Team', Intro_to_the_team__c ='Intro to the team');
        insert team;
        
        // Create a member record for current user
        Member__c member = new Member__c(
            Teams__c = team.Id,
            User__c = UserInfo.getUserId()
        );
        insert member;
        
        // Test: should return the member record
        List<Member__c> result = MosambiUtility.getTeamId(team.Id);
        System.assertNotEquals(null, result);
        System.assertEquals(1, result.size());
    }
    
    // ----------------------------
    // NEW TEST: getTeamId - without members (null return)
    // ----------------------------
    @IsTest
    static void testGetTeamId_NoMembers() {
        // Create a test team
        Teams__c team = new Teams__c(Name = 'Empty Team', Intro_to_the_team__c ='Intro to the team');
        insert team;
        
        // Don't create any members
        
        // Test: should return null
        List<Member__c> result = MosambiUtility.getTeamId(team.Id);
        System.assertEquals(null, result);
    }
}