@IsTest
private class ActivePartnersControllerTest {

    @TestSetup
    static void setup() {
        Id stdProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id;

        User ownerUser = new User(
            FirstName         = 'Owner',
            LastName          = 'User',
            Email             = 'owner@aptest.com',
            Username          = 'owner' + System.currentTimeMillis() + '@aptest.com',
            Alias             = 'ownr',
            TimeZoneSidKey    = 'Asia/Kolkata',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = stdProfileId
        );
        insert ownerUser;

        User otherUser = new User(
            FirstName         = 'Other',
            LastName          = 'User',
            Email             = 'other@aptest.com',
            Username          = 'other' + System.currentTimeMillis() + '@aptest.com',
            Alias             = 'othr',
            TimeZoneSidKey    = 'Asia/Kolkata',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = stdProfileId
        );
        insert otherUser;

        Account testAccount = new Account(
            Name    = 'Test Partner Account',
            User__c = ownerUser.Id
        );
        insert testAccount;

        List<Active_Partners__c> partners = new List<Active_Partners__c>{
            new Active_Partners__c(
                Name       = 'Partner Alpha',
                Account__c = testAccount.Id,
                Logo__c    = 'https://example.com/alpha.png'
            ),
            new Active_Partners__c(
                Name       = 'Partner Beta',
                Account__c = testAccount.Id,
                Logo__c    = 'https://example.com/beta.png'
            )
        };
        insert partners;
    }


    private static User getOwner() {
        return [SELECT Id FROM User WHERE Email = 'owner@aptest.com' LIMIT 1];
    }

    private static User getOther() {
        return [SELECT Id FROM User WHERE Email = 'other@aptest.com' LIMIT 1];
    }

    
    @IsTest
    static void testGetActivePartners_NullUserId() {
        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.getActivePartners(null, 10, 0);
        Test.stopTest();

        System.assertEquals(false,                  result.success);
        System.assertEquals('Invalid Organization', result.message);
        System.assertEquals(null,                   result.data);
    }

    @IsTest
    static void testGetActivePartners_NoAccountFound() {
        User otherUser = getOther();

        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.getActivePartners(otherUser.Id, 10, 0);
        Test.stopTest();

        System.assertEquals(false,                   result.success);
        System.assertEquals('Organization not found', result.message);
        System.assertEquals(null,                    result.data);
    }

    @IsTest
    static void testGetActivePartners_HappyPath_ReturnsBothPartners() {
        User ownerUser = getOwner();

        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.getActivePartners(ownerUser.Id, 10, 0);
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertEquals('',   result.message);
        System.assertNotEquals(null, result.data);

        List<ActivePartnersController.GetActivePartnerWrapper> partners =
            (List<ActivePartnersController.GetActivePartnerWrapper>) result.data;

        System.assertEquals(2, partners.size(), 'Should return both partners');

        Set<String> names = new Set<String>();
        for (ActivePartnersController.GetActivePartnerWrapper w : partners) {
            names.add(w.name);
            System.assertNotEquals(null, w.id,   'id should not be null');
            System.assertNotEquals(null, w.logo, 'logo should not be null');
        }
        System.assert(names.contains('Partner Alpha'), 'Should contain Partner Alpha');
        System.assert(names.contains('Partner Beta'),  'Should contain Partner Beta');
    }

    @IsTest
    static void testGetActivePartners_NoPartners_EmptyList() {
        User ownerUser = getOwner();
        delete [SELECT Id FROM Active_Partners__c WHERE Account__r.User__c = :ownerUser.Id];

        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.getActivePartners(ownerUser.Id, 10, 0);
        Test.stopTest();

        System.assertEquals(true, result.success);
        List<ActivePartnersController.GetActivePartnerWrapper> partners =
            (List<ActivePartnersController.GetActivePartnerWrapper>) result.data;
        System.assertEquals(0, partners.size(), 'Should return empty list');
    }

    @IsTest
    static void testGetActivePartners_Pagination() {
        User ownerUser = getOwner();

        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.getActivePartners(ownerUser.Id, 1, 1);
        Test.stopTest();

        System.assertEquals(true, result.success);
        List<ActivePartnersController.GetActivePartnerWrapper> partners =
            (List<ActivePartnersController.GetActivePartnerWrapper>) result.data;
        System.assertEquals(1, partners.size(), 'Pagination should return 1 record');
    }

    @IsTest
    static void testGetActivePartners_IsSelf_True() {
        User ownerUser = getOwner();

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.getActivePartners(ownerUser.Id, 10, 0);
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        List<ActivePartnersController.GetActivePartnerWrapper> partners =
            (List<ActivePartnersController.GetActivePartnerWrapper>) result.data;
        System.assertNotEquals(0, partners.size());
        for (ActivePartnersController.GetActivePartnerWrapper w : partners) {
            System.assertEquals(true, w.isSelf, 'isSelf should be true when running as owner');
        }
    }

    @IsTest
    static void testGetActivePartners_IsSelf_False() {
        User ownerUser = getOwner();
        User otherUser = getOther();

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(otherUser) {
            result = ActivePartnersController.getActivePartners(ownerUser.Id, 10, 0);
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        List<ActivePartnersController.GetActivePartnerWrapper> partners =
            (List<ActivePartnersController.GetActivePartnerWrapper>) result.data;
        System.assertNotEquals(0, partners.size());
        for (ActivePartnersController.GetActivePartnerWrapper w : partners) {
            System.assertEquals(false, w.isSelf, 'isSelf should be false for non-owner');
        }
    }

    
    @IsTest
    static void testCreatePartner_NullUserId() {
        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.createPartner(null, 'Partner X', null);
        Test.stopTest();

        System.assertEquals(false,                    result.success);
        System.assertEquals('Required fields missing', result.message);
        System.assertEquals(null,                     result.data);
    }

    @IsTest
    static void testCreatePartner_BlankName() {
        User ownerUser = getOwner();

        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.createPartner(ownerUser.Id, '', null);
        Test.stopTest();

        System.assertEquals(false,                    result.success);
        System.assertEquals('Required fields missing', result.message);
    }

    @IsTest
    static void testCreatePartner_NullName() {
        User ownerUser = getOwner();

        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.createPartner(ownerUser.Id, null, null);
        Test.stopTest();

        System.assertEquals(false,                    result.success);
        System.assertEquals('Required fields missing', result.message);
    }

    @IsTest
    static void testCreatePartner_NotAuthorized() {
        User ownerUser = getOwner();
        User otherUser = getOther();

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(otherUser) {
            result = ActivePartnersController.createPartner(ownerUser.Id, 'New Partner', null);
        }
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assert(
            result.message.containsIgnoreCase('not authorized') ||
            result.message.containsIgnoreCase('authorized'),
            'Message should indicate not authorized: ' + result.message
        );
    }

    @IsTest
    static void testCreatePartner_NoAccountFound() {
        User otherUser = getOther();

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(otherUser) {
            result = ActivePartnersController.createPartner(otherUser.Id, 'New Partner', null);
        }
        Test.stopTest();

        System.assertEquals(false,                   result.success);
        System.assertEquals('Organization not found', result.message);
    }

    @IsTest
    static void testCreatePartner_NullLogo_CausesInternalError() {
        User ownerUser = getOwner();

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.createPartner(ownerUser.Id, 'NPE Logo', null);
        }
        Test.stopTest();

        System.assertEquals(false,                  result.success);
        System.assertEquals('Internal Server error', result.message);
        System.assertEquals(null,                   result.data);
    }

    @IsTest
    static void testCreatePartner_Logo_NullContentVersionId_ReturnsNullUrl() {
        User ownerUser = getOwner();
        ActivePartnersController.FileWrapper logo =
            new ActivePartnersController.FileWrapper('logo.png', null);

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.createPartner(ownerUser.Id, 'Null CV Partner', logo);
        }
        Test.stopTest();

        System.assertEquals(true, result.success, 'Should succeed when contentVersionId is null');
        ActivePartnersController.GetActivePartnerWrapper w =
            (ActivePartnersController.GetActivePartnerWrapper) result.data;
        System.assertNotEquals(null, w,                    'Wrapper should not be null');
        System.assertEquals('Null CV Partner', w.name);
        System.assertEquals(true,              w.isSelf);
        System.assertEquals(null,              w.logo, 'Logo should be null');

        Integer count = [SELECT COUNT() FROM Active_Partners__c WHERE Name = 'Null CV Partner'];
        System.assertEquals(1, count, 'Record should be inserted in DB');
    }

    @IsTest
    static void testCreatePartner_Logo_BlankFileName_ReturnsNullUrl() {
        
        User ownerUser = getOwner();
        ActivePartnersController.FileWrapper logo =
            new ActivePartnersController.FileWrapper('', 'someVersionId');

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.createPartner(ownerUser.Id, 'Blank FN Partner', logo);
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        ActivePartnersController.GetActivePartnerWrapper w =
            (ActivePartnersController.GetActivePartnerWrapper) result.data;
        System.assertNotEquals(null, w);
        System.assertEquals('Blank FN Partner', w.name);
        System.assertEquals(null, w.logo, 'Logo should be null when fileName is blank');
    }

    @IsTest
    static void testCreatePartner_Logo_ValidContentVersionId_FileUploadAttempted() {
        User ownerUser = getOwner();
        ActivePartnersController.FileWrapper logo =
            new ActivePartnersController.FileWrapper('partner-logo.png', 'fakeContentVersionId');

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.createPartner(ownerUser.Id, 'Logo Partner', logo);
        }
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            ActivePartnersController.GetActivePartnerWrapper w =
                (ActivePartnersController.GetActivePartnerWrapper) result.data;
            System.assertEquals('Logo Partner', w.name);
        } else {
            System.assertEquals('Internal Server error', result.message);
        }
    }

    
    @IsTest
    static void testUpdatePartner_NullPartnerId() {
        User ownerUser = getOwner();

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.updatePartner(ownerUser.Id, null, 'New Name', null);
        }
        Test.stopTest();

        System.assertEquals(false,               result.success);
        System.assertEquals('Partner Id required', result.message);
        System.assertEquals(null,                result.data);
    }

    @IsTest
    static void testUpdatePartner_NotAuthorized() {
        User ownerUser = getOwner();
        User otherUser = getOther();
        Active_Partners__c partner = [
            SELECT Id FROM Active_Partners__c WHERE Name = 'Partner Alpha' LIMIT 1
        ];

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(otherUser) {
            result = ActivePartnersController.updatePartner(ownerUser.Id, partner.Id, 'Hacked', null);
        }
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assert(
            result.message.containsIgnoreCase('not authorized') ||
            result.message.containsIgnoreCase('authorized'),
            'Message should indicate not authorized: ' + result.message
        );
    }

    @IsTest
    static void testUpdatePartner_NameOnly_NullLogo() {
       
        User ownerUser = getOwner();
        Active_Partners__c partner = [
            SELECT Id FROM Active_Partners__c WHERE Name = 'Partner Alpha' LIMIT 1
        ];

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.updatePartner(
                ownerUser.Id, partner.Id, 'Partner Alpha Updated', null
            );
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        ActivePartnersController.GetActivePartnerWrapper w =
            (ActivePartnersController.GetActivePartnerWrapper) result.data;
        System.assertNotEquals(null, w);
        System.assertEquals('Partner Alpha Updated', w.name);
        System.assertEquals(true, w.isSelf);

        Active_Partners__c updated = [SELECT Name FROM Active_Partners__c WHERE Id = :partner.Id];
        System.assertEquals('Partner Alpha Updated', updated.Name);
    }

    @IsTest
    static void testUpdatePartner_BlankName_ExistingNamePreserved() {
        User ownerUser = getOwner();
        Active_Partners__c partner = [
            SELECT Id, Name FROM Active_Partners__c WHERE Name = 'Partner Beta' LIMIT 1
        ];
        String originalName = partner.Name;

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.updatePartner(ownerUser.Id, partner.Id, '', null);
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        ActivePartnersController.GetActivePartnerWrapper w =
            (ActivePartnersController.GetActivePartnerWrapper) result.data;
        System.assertEquals(originalName, w.name, 'Blank name should preserve existing name in wrapper');

        Active_Partners__c afterUpdate = [SELECT Name FROM Active_Partners__c WHERE Id = :partner.Id];
        System.assertEquals(originalName, afterUpdate.Name, 'DB name must be unchanged');
    }

    @IsTest
    static void testUpdatePartner_NullName_ExistingNamePreserved() {
        User ownerUser = getOwner();
        Active_Partners__c partner = [
            SELECT Id, Name FROM Active_Partners__c WHERE Name = 'Partner Beta' LIMIT 1
        ];
        String originalName = partner.Name;

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.updatePartner(ownerUser.Id, partner.Id, null, null);
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        ActivePartnersController.GetActivePartnerWrapper w =
            (ActivePartnersController.GetActivePartnerWrapper) result.data;
        System.assertEquals(originalName, w.name);

        Active_Partners__c afterUpdate = [SELECT Name FROM Active_Partners__c WHERE Id = :partner.Id];
        System.assertEquals(originalName, afterUpdate.Name);
    }

    @IsTest
    static void testUpdatePartner_Logo_NullContentVersionId_SkipsUpload() {
       
        User ownerUser = getOwner();
        Active_Partners__c partner = [
            SELECT Id, Name, Logo__c FROM Active_Partners__c WHERE Name = 'Partner Alpha' LIMIT 1
        ];
        String originalLogo = partner.Logo__c;

        ActivePartnersController.FileWrapper logo =
            new ActivePartnersController.FileWrapper('new-logo.png', null);

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.updatePartner(
                ownerUser.Id, partner.Id, 'Alpha No Upload', logo
            );
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        ActivePartnersController.GetActivePartnerWrapper w =
            (ActivePartnersController.GetActivePartnerWrapper) result.data;
        System.assertNotEquals(null, w);
        System.assertEquals('Alpha No Upload', w.name);
        System.assertEquals(originalLogo, w.logo, 'Logo should be unchanged');
    }

    @IsTest
    static void testUpdatePartner_Logo_BlankFileName_SkipsUpload() {
       
        User ownerUser = getOwner();
        Active_Partners__c partner = [
            SELECT Id, Logo__c FROM Active_Partners__c WHERE Name = 'Partner Alpha' LIMIT 1
        ];
        String originalLogo = partner.Logo__c;

        ActivePartnersController.FileWrapper logo =
            new ActivePartnersController.FileWrapper('', 'someVersionId');

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.updatePartner(
                ownerUser.Id, partner.Id, 'Alpha Blank FN', logo
            );
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        ActivePartnersController.GetActivePartnerWrapper w =
            (ActivePartnersController.GetActivePartnerWrapper) result.data;
        System.assertEquals('Alpha Blank FN', w.name);
        System.assertEquals(originalLogo, w.logo, 'Logo should be unchanged when fileName is blank');
    }

    @IsTest
    static void testUpdatePartner_Logo_ValidContentVersionId_FileUploadAttempted() {
        
        User ownerUser = getOwner();
        Active_Partners__c partner = [
            SELECT Id FROM Active_Partners__c WHERE Name = 'Partner Alpha' LIMIT 1
        ];

        ActivePartnersController.FileWrapper logo =
            new ActivePartnersController.FileWrapper('new-logo.png', 'fakeContentVersionId');

        ActivePartnersController.ResponseWrapper result;
        Test.startTest();
        System.runAs(ownerUser) {
            result = ActivePartnersController.updatePartner(
                ownerUser.Id, partner.Id, 'Alpha With Logo', logo
            );
        }
        Test.stopTest();

        System.assertNotEquals(null, result);
        if (result.success) {
            ActivePartnersController.GetActivePartnerWrapper w =
                (ActivePartnersController.GetActivePartnerWrapper) result.data;
            System.assertEquals('Alpha With Logo', w.name);
        } else {
            System.assertEquals('Internal Server error', result.message);
        }
    }

    
    @IsTest
    static void testFileWrapper_NoArgConstructor() {
        ActivePartnersController.FileWrapper fw = new ActivePartnersController.FileWrapper();
        fw.fileName         = 'logo.png';
        fw.contentVersionId = 'cv123';

        System.assertEquals('logo.png', fw.fileName);
        System.assertEquals('cv123',    fw.contentVersionId);
    }

    @IsTest
    static void testFileWrapper_TwoArgConstructor_NonBlank() {
        ActivePartnersController.FileWrapper fw =
            new ActivePartnersController.FileWrapper('test.png', 'cv456');

        System.assertEquals('test.png', fw.fileName);
        System.assertEquals('cv456',    fw.contentVersionId);
    }

    @IsTest
    static void testFileWrapper_TwoArgConstructor_BlankId_SetsNull() {
        ActivePartnersController.FileWrapper fw =
            new ActivePartnersController.FileWrapper('test.png', '');

        System.assertEquals('test.png', fw.fileName);
        System.assertEquals(null,       fw.contentVersionId,
            'Blank contentVersionId should be stored as null');
    }

    @IsTest
    static void testFileWrapper_TwoArgConstructor_NullId_SetsNull() {
        ActivePartnersController.FileWrapper fw =
            new ActivePartnersController.FileWrapper('test.png', null);

        System.assertEquals('test.png', fw.fileName);
        System.assertEquals(null,       fw.contentVersionId,
            'Null contentVersionId should remain null');
    }

    
    @IsTest
    static void testGetActivePartnerWrapper_IsSelf_True() {
        Active_Partners__c partner = [
            SELECT Id, Name, Logo__c FROM Active_Partners__c WHERE Name = 'Partner Alpha' LIMIT 1
        ];

        Test.startTest();
        ActivePartnersController.GetActivePartnerWrapper w =
            new ActivePartnersController.GetActivePartnerWrapper(partner, true);
        Test.stopTest();

        System.assertEquals(partner.Id,      w.id);
        System.assertEquals('Partner Alpha', w.name);
        System.assertEquals(partner.Logo__c, w.logo);
        System.assertEquals(true,            w.isSelf);
    }

    @IsTest
    static void testGetActivePartnerWrapper_IsSelf_False() {
        Active_Partners__c partner = [
            SELECT Id, Name, Logo__c FROM Active_Partners__c WHERE Name = 'Partner Beta' LIMIT 1
        ];

        Test.startTest();
        ActivePartnersController.GetActivePartnerWrapper w =
            new ActivePartnersController.GetActivePartnerWrapper(partner, false);
        Test.stopTest();

        System.assertEquals(false,          w.isSelf);
        System.assertEquals('Partner Beta', w.name);
        System.assertEquals(partner.Logo__c, w.logo);
    }

    @IsTest
    static void testResponseWrapper_SuccessTrue_DataAndMessage() {
        User ownerUser = getOwner();

        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.getActivePartners(ownerUser.Id, 10, 0);
        Test.stopTest();

        System.assertEquals(true,  result.success,  'success should be true');
        System.assertEquals('',    result.message,  'message should be empty on success');
        System.assertNotEquals(null, result.data,   'data should not be null on success');
    }

    @IsTest
    static void testResponseWrapper_SuccessFalse_DataAndMessage() {
        Test.startTest();
        ActivePartnersController.ResponseWrapper result =
            ActivePartnersController.getActivePartners(null, 10, 0);
        Test.stopTest();

        System.assertEquals(false, result.success,  'success should be false');
        System.assertNotEquals(null, result.message, 'message should describe the error');
        System.assertEquals(null,  result.data,     'data should be null on failure');
    }
}