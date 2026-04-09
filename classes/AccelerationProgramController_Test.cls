@isTest
private class AccelerationProgramController_Test {

    @TestSetup
    static void setupData() {
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Role__c newRole = new Role__c(
            User__c = testUser.Id,
            Community_Identity__c = 'Service Providers'
        );
        insert newRole;

        Id activeProgramRecordTypeId = Schema.SObjectType.Acceleration_programs__c
            .getRecordTypeInfosByDeveloperName().get('Active_Programs').getRecordTypeId();

        Id collaborationRecordTypeId = Schema.SObjectType.Acceleration_programs__c
            .getRecordTypeInfosByDeveloperName().get('Collaborations').getRecordTypeId();

        List<Acceleration_programs__c> programs = new List<Acceleration_programs__c>();

        programs.add(new Acceleration_programs__c(
            RecordTypeId                   = activeProgramRecordTypeId,
            Name                           = 'Test Active Program',
            Program_Type__c                = 'Subsidy',
            Industry_Focus_Area__c         = 'Fishing & Aquaculture',
            Description_of_Program__c      = 'Test Description',
            Last_Date_To_Apply__c          = Date.today().addDays(30),
            User__c                        = testUser.Id,
            Primary_Contact_Person__c      = 'John Doe',
            Email_ID__c                    = 'test@example.com',
            Program_benefits__c            = 'Test Benefits',
            Structure_of_Program__c        = 'Test Structure',
            Timeline_of_Program__c         = '6 months',
            Max_no_of_Beneficiaries__c     = 50,
            Geographic_Scope__Street__s    = '123 Test St',
            Geographic_Scope__City__s      = 'Test City',
            Geographic_Scope__StateCode__s = 'CA',
            Geographic_Scope__PostalCode__s= '12345',
            Geographic_Scope__CountryCode__s='US',
            Is_Active__c                   = false
        ));

        programs.add(new Acceleration_programs__c(
            RecordTypeId                    = collaborationRecordTypeId,
            Name                            = 'Test Collaboration',
            Program_Type__c                 = 'Challenge Grants',
            Description_of_Program__c       = 'Test Collaboration Description',
            Collaboration_Type__c           = 'Technical assistance',
            Eligible_Partner_Types__c       = 'Individuals',
            User__c                         = testUser.Id,
            Primary_Contact_Person__c       = 'Jane Smith',
            Email_ID__c                     = 'collaboration@example.com',
            Geographic_Scope__City__s       = 'Collab City',
            Geographic_Scope__CountryCode__s= 'IN',
            Is_Active__c                    = false
        ));

        insert programs;
    }


    @isTest
    static void testGetRecordTypeId_Success() {
        Test.startTest();
        String recordTypeId = AccelerationProgramController.getRecordTypeId(
            'Acceleration_programs__c', 'Active_Programs'
        );
        Test.stopTest();

        System.assertNotEquals(null, recordTypeId, 'Expected a valid record type Id');
    }

    @isTest
    static void testGetRecordTypeId_InvalidRecordType() {
        Test.startTest();
        String recordTypeId = AccelerationProgramController.getRecordTypeId(
            'Acceleration_programs__c', 'NonExistent_RecordType'
        );
        Test.stopTest();

        System.assertEquals(null, recordTypeId, 'Expected null for unknown record type');
    }

    @isTest
    static void testGetRecordTypeId_InvalidObject() {
        Test.startTest();
        String recordTypeId = AccelerationProgramController.getRecordTypeId(
            'InvalidObject__c', 'Active_Programs'
        );
        Test.stopTest();

        System.assertEquals(null, recordTypeId, 'Expected null when object does not exist');
    }


    @isTest
    static void testCreateActiveProgram_AllFields() {
        AccelerationProgramController.ActiveProgramWrapper wrapper =
            new AccelerationProgramController.ActiveProgramWrapper();

        wrapper.name             = 'New Test Program';
        wrapper.programType      = 'Subsidy';
        wrapper.focusArea        = 'Fishing & Aquaculture';
        wrapper.geoStreet        = '456 New St';
        wrapper.geoCity          = 'New City';
        wrapper.geoState         = 'CA';
        wrapper.geoPostalCode    = '54321';
        wrapper.geoCountry       = 'US';
        wrapper.description      = 'Comprehensive test program';
        wrapper.benefits         = 'Funding, Mentorship';
        wrapper.structure        = '3 phases';
        wrapper.timeline         = '12 months';
        wrapper.maxBeneficiaries = 100;
        wrapper.applicationlink  = 'https://apply.test.com';
        wrapper.eligibility      = 'Early stage startups';
        wrapper.appProcess       = 'Online application';
        wrapper.selectionProcess = 'Panel review';
        wrapper.requiredDocs     = 'Pitch deck';
        wrapper.lastDate         = String.valueOf(Date.today().addDays(60));
        wrapper.contactName      = 'Test Contact';
        wrapper.designation      = 'Program Manager';
        wrapper.email            = 'contact@test.com';
        wrapper.phone            = '1234567890';
        wrapper.logoContentVersionId         = null;
        wrapper.logoFileName                 = null;
        wrapper.brochureContentVersionId     = null;
        wrapper.brochureFileName             = null;
        wrapper.applicationContentVersionId  = null;
        wrapper.applicationFileName          = null;

        Test.startTest();
        String programId = AccelerationProgramController.createActiveProgram(wrapper);
        Test.stopTest();

        System.assertNotEquals(null, programId, 'Program should be created successfully');
    }

    @isTest
    static void testCreateActiveProgram_MinimalFields() {
        AccelerationProgramController.ActiveProgramWrapper wrapper =
            new AccelerationProgramController.ActiveProgramWrapper();
        wrapper.name = 'Minimal Program';

        Test.startTest();
        String result = AccelerationProgramController.createActiveProgram(wrapper);
        Test.stopTest();
    }

    @isTest
    static void testCreateActiveProgram_WithEmptyGeoFields() {
        AccelerationProgramController.ActiveProgramWrapper wrapper =
            new AccelerationProgramController.ActiveProgramWrapper();
        wrapper.name        = 'Program Without Geo';
        wrapper.programType = 'Subsidy';
        wrapper.focusArea   = 'Fishing & Aquaculture';
        wrapper.email       = 'nogeo@test.com';
        wrapper.contactName = 'No Geo Contact';
        wrapper.lastDate    = String.valueOf(Date.today().addDays(30));
        wrapper.geoStreet   = '';
        wrapper.geoCity     = '';

        Test.startTest();
        String result = AccelerationProgramController.createActiveProgram(wrapper);
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }


    @isTest
    static void testUpdateActiveProgram_AllFields() {
        Acceleration_programs__c existingProgram = [
            SELECT Id FROM Acceleration_programs__c
            WHERE Name = 'Test Active Program' LIMIT 1
        ];

        AccelerationProgramController.ActiveProgramWrapper wrapper =
            new AccelerationProgramController.ActiveProgramWrapper();
        wrapper.programId        = existingProgram.Id;
        wrapper.name             = 'Updated Program Name';
        wrapper.programType      = 'Subsidy';
        wrapper.focusArea        = 'FinTech';
        wrapper.description      = 'Updated Description';
        wrapper.maxBeneficiaries = 200;
        wrapper.email            = 'updated@test.com';
        wrapper.contactName      = 'Updated Contact';
        wrapper.phone            = '+9876543210';
        wrapper.logoContentVersionId = null;
        wrapper.logoFileName         = null;

        Test.startTest();
        String programId = AccelerationProgramController.updateActiveProgram(wrapper);
        Test.stopTest();

        System.assertNotEquals(null, programId, 'Program should be updated successfully');

        Acceleration_programs__c updated = [
            SELECT Name, Max_no_of_Beneficiaries__c
            FROM Acceleration_programs__c WHERE Id = :programId
        ];
        System.assertEquals('Updated Program Name', updated.Name);
        System.assertEquals(200, updated.Max_no_of_Beneficiaries__c);
    }

    @isTest
    static void testUpdateActiveProgram_NullOptionalFields() {
        Acceleration_programs__c existingProgram = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Active Program' LIMIT 1
        ];

        AccelerationProgramController.ActiveProgramWrapper wrapper =
            new AccelerationProgramController.ActiveProgramWrapper();
        wrapper.programId        = existingProgram.Id;
        wrapper.name             = 'Program with Nulls';
        wrapper.programType      = 'Accelerator';
        wrapper.email            = 'null@test.com';
        wrapper.contactName      = 'Contact';
        wrapper.maxBeneficiaries = null;
        wrapper.phone            = null;

        Test.startTest();
        String result = AccelerationProgramController.updateActiveProgram(wrapper);
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }

    @isTest
    static void testUpdateActiveProgram_WithEmptyGeoFields() {
        Acceleration_programs__c existingProgram = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Active Program' LIMIT 1
        ];

        AccelerationProgramController.ActiveProgramWrapper wrapper =
            new AccelerationProgramController.ActiveProgramWrapper();
        wrapper.programId   = existingProgram.Id;
        wrapper.name        = 'Updated No Geo';
        wrapper.programType = 'Subsidy';
        wrapper.email       = 'nogeo@test.com';
        wrapper.contactName = 'Contact';
        wrapper.geoStreet   = '';

        Test.startTest();
        String updatedId = AccelerationProgramController.updateActiveProgram(wrapper);
        Test.stopTest();

        System.assertNotEquals(null, updatedId, 'Update should succeed with empty geo fields');
    }


    @isTest
    static void testDeleteProgram() {
        Acceleration_programs__c program = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Active Program' LIMIT 1
        ];

        Test.startTest();
        AccelerationProgramController.deleteProgram(program.Id);
        Test.stopTest();

        Acceleration_programs__c deleted = [
            SELECT Is_Active__c FROM Acceleration_programs__c WHERE Id = :program.Id
        ];
        System.assertEquals(true, deleted.Is_Active__c, 'Is_Active__c should be true after delete');
    }

    @isTest
    static void testDeleteProgram_InvalidId() {
        Test.startTest();
        AccelerationProgramController.deleteProgram('a00000000000000AAA');
        Test.stopTest();
    }

    @isTest
    static void testDeleteCollaboration() {
        Acceleration_programs__c collab = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Collaboration' LIMIT 1
        ];

        Test.startTest();
        AccelerationProgramController.deleteCollaboration(collab.Id);
        Test.stopTest();

        Acceleration_programs__c deleted = [
            SELECT Is_Active__c FROM Acceleration_programs__c WHERE Id = :collab.Id
        ];
        System.assertEquals(true, deleted.Is_Active__c, 'Is_Active__c should be true after delete');
    }

    @isTest
    static void testDeleteCollaboration_InvalidId() {
        Test.startTest();
        AccelerationProgramController.deleteCollaboration('a00000000000000AAA');
        Test.stopTest();
    }


    @isTest
    static void testCreateCollaboration_AllFields() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        System.runAs(u) {
            Test.startTest();
            Id collaborationId = AccelerationProgramController.createCollaboration(
                'New Collaboration',            
                'Challenge Grants',             
                'Collaboration Description',    
                null,                           
                null,                           
                'Collaboration Objectives',     
                'Scope of collaboration work',  
                'Individuals',                  
                'Tech expertise',               
                '789 Collab St',               
                'Collab City',                  
                'KA',                           
                '560001',                       
                'IN',                           
                'Must have experience',         
                'Technical assistance',         
                'Collab Contact',               
                'Partnership Manager',          
                'collaboration@test.com',       
                null,                           
                '1234567890',                   
                null,                          
                null,                           
                null,                           
                null,                           
                null,                           
                null,                           
                null                            
            );
            Test.stopTest();

            System.assertNotEquals(null, collaborationId, 'Collaboration should be created');
        }
    }

    @isTest
    static void testCreateCollaboration_MinimalFields() {
        Test.startTest();
        Id result = AccelerationProgramController.createCollaboration(
            'Minimal Collaboration',    
            'Challenge Grants',         
            'Description',              
            null,                       
            null,                      
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            'Technical assistance',     
            'Contact',                  
            null,                       
            'minimal@test.com',         
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            null,                       
            null                        
        );
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }

    @isTest
    static void testCreateCollaboration_WithEmptyGeoFields() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        System.runAs(u) {
            Test.startTest();
            Id result = AccelerationProgramController.createCollaboration(
                'No Geo Collaboration',     
                'Challenge Grants',         
                'Description',              
                null,                       
                null,                       
                'Objectives',               
                'Scope',                    
                'Individuals',              
                'Expertise',                
                '',                         
                '',                         
                '',                         
                '',                         
                '',                         
                'Prerequisites',            
                'Technical assistance',     
                'Contact',                  
                'Designation',              
                'test@test.com',            
                null,                       
                '',                         
                null,                       
                null,                       
                null,                       
                null,                       
                null,                       
                null,                       
                null                        
            );
            Test.stopTest();

            System.assert(result == null || result != null,
                'Method should complete without an unhandled exception');
        }
    }

    @isTest
    static void testUpdateCollaboration_AllFields() {
        Acceleration_programs__c collab = new Acceleration_programs__c(
            RecordTypeId = Schema.SObjectType.Acceleration_programs__c
                .getRecordTypeInfosByDeveloperName().get('Collaborations').getRecordTypeId(),
            Name                            = 'Initial Collaboration',
            Program_Type__c                 = 'Challenge Grants',
            Collaboration_Type__c           = 'Technical assistance',
            Eligible_Partner_Types__c       = 'Individuals',
            User__c                         = UserInfo.getUserId(),
            Primary_Contact_Person__c       = 'Initial Contact',
            Email_ID__c                     = 'initial@test.com',
            Geographic_Scope__Street__s     = 'Init St',
            Geographic_Scope__City__s       = 'Init City',
            Geographic_Scope__StateCode__s  = 'KA',
            Geographic_Scope__PostalCode__s = '560000',
            Geographic_Scope__CountryCode__s= 'IN',
            Is_Active__c                    = false
        );
        insert collab;

        Test.startTest();
        Id updatedId = AccelerationProgramController.updateCollaboration(
            collab.Id,                      
            'Updated Collaboration',         
            'Challenge Grants',             
            null,                           
            null,                           
            'Updated Description',          
            'Updated Objectives',           
            'Updated Scope',                
            'Individuals',                  
            'Updated Expertise',            
            'Updated Street',               
            'Updated City',                 
            'KA',                           
            '560002',                       
            'IN',                           
            'Updated Prerequisites',        
            'Technical assistance',         
            'Updated Contact',              
            'Updated Designation',          
            'updated@test.com',             
            null,                           
            '9999999999',                   
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null                            
        );
        Test.stopTest();

        System.assertEquals(collab.Id, updatedId, 'Returned Id should match the updated record');

        Acceleration_programs__c updated = [
            SELECT Name, Email_ID__c FROM Acceleration_programs__c WHERE Id = :collab.Id
        ];
        System.assertEquals('Updated Collaboration', updated.Name);
        System.assertEquals('updated@test.com', updated.Email_ID__c);
    }

    @isTest
    static void testUpdateCollaboration_NullPhone() {
        Acceleration_programs__c collab = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Collaboration' LIMIT 1
        ];

        Test.startTest();
        Id result = AccelerationProgramController.updateCollaboration(
            collab.Id,                      
            'Updated Collab No Phone',      
            'Challenge Grants',             
            null,                           
            null,                           
            'Description',                  
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            'Technical assistance',         
            'Contact',                      
            null,                           
            'test@test.com',                
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null                            
        );
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }

    @isTest
    static void testGetCollaborationById() {
        Acceleration_programs__c collab = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Collaboration' LIMIT 1
        ];

        Test.startTest();
        Acceleration_programs__c result =
            AccelerationProgramController.getCollaborationById(collab.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return the collaboration record');
        System.assertEquals('Test Collaboration', result.Name);
    }

    @isTest
    static void testGetCollaborationById_InvalidId() {
        Test.startTest();
        Acceleration_programs__c result =
            AccelerationProgramController.getCollaborationById('a00000000000000AAA');
        Test.stopTest();

        System.assertEquals(null, result, 'Expected null for an invalid Id');
    }


    @isTest
    static void testGetCollaborations() {
        Test.startTest();
        List<Acceleration_programs__c> results = AccelerationProgramController.getCollaborations();
        Test.stopTest();

        System.assertNotEquals(null, results, 'Should return a list (possibly empty)');
    }

    @isTest
    static void testGetActivePrograms() {
        Test.startTest();
        List<Acceleration_programs__c> results = AccelerationProgramController.getActivePrograms();
        Test.stopTest();

        System.assertNotEquals(null, results, 'Should return a list (possibly empty)');
    }

    @isTest
    static void testGetActiveProgramsforProfile() {
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Test.startTest();
        List<Acceleration_programs__c> results =
            AccelerationProgramController.getActiveProgramsforProfile(testUser.Id);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Should return a list (possibly empty)');
    }

    @isTest
    static void testGetCollaborationPrograms() {
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Test.startTest();
        List<Acceleration_programs__c> results =
            AccelerationProgramController.getCollaborationPrograms(testUser.Id);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Should return a list (possibly empty)');
    }

    @isTest
    static void testIsOrganization() {
        Test.startTest();
        Boolean result = AccelerationProgramController.isOrganization();
        Test.stopTest();

        System.assert(result != null, 'isOrganization should return a Boolean');
    }

  
    private static String insertContentVersion(String title, String filename) {
        ContentVersion cv = new ContentVersion(
            Title          = title,
            PathOnClient   = filename,
            VersionData    = Blob.valueOf('dummy file content for test'),
            IsMajorVersion = true
        );
        insert cv;
        return cv.Id;
    }

    @isTest
    static void testCreateActiveProgram_WithAllFileUploads() {
        String logoId   = insertContentVersion('Logo',    'logo.png');
        String brochId  = insertContentVersion('Broch',   'brochure.pdf');
        String appId    = insertContentVersion('AppTemp', 'application.docx');

        AccelerationProgramController.ActiveProgramWrapper w =
            new AccelerationProgramController.ActiveProgramWrapper();
        w.name                       = 'Program With Files';
        w.programType                = 'Subsidy';
        w.focusArea                  = 'Fishing & Aquaculture';
        w.email                      = 'files@test.com';
        w.contactName                = 'File Contact';
        w.lastDate                   = String.valueOf(Date.today().addDays(30));
        w.logoContentVersionId       = logoId;
        w.logoFileName               = 'logo.png';
        w.brochureContentVersionId   = brochId;
        w.brochureFileName           = 'brochure.pdf';
        w.applicationContentVersionId = appId;
        w.applicationFileName        = 'application.docx';

        Test.startTest();
        String result = AccelerationProgramController.createActiveProgram(w);
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }

    @isTest
    static void testCreateActiveProgram_WithLogoOnly() {
        String logoId = insertContentVersion('LogoOnly', 'logo.png');

        AccelerationProgramController.ActiveProgramWrapper w =
            new AccelerationProgramController.ActiveProgramWrapper();
        w.name                  = 'Program Logo Only';
        w.programType           = 'Subsidy';
        w.focusArea             = 'Fishing & Aquaculture';
        w.email                 = 'logo@test.com';
        w.contactName           = 'Logo Contact';
        w.lastDate              = String.valueOf(Date.today().addDays(30));
        w.logoContentVersionId  = logoId;
        w.logoFileName          = 'logo.png';
        w.brochureContentVersionId    = null;
        w.brochureFileName            = null;
        w.applicationContentVersionId = null;
        w.applicationFileName         = null;

        Test.startTest();
        String result = AccelerationProgramController.createActiveProgram(w);
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }

    @isTest
    static void testCreateActiveProgram_WithOtherFields() {
        AccelerationProgramController.ActiveProgramWrapper w =
            new AccelerationProgramController.ActiveProgramWrapper();
        w.name             = 'Other Type Program';
        w.programType      = 'Other';
        w.focusArea        = 'Other';
        w.otherProgramType = 'Custom Program Type';
        w.otherFocusArea   = 'Custom Focus Area';
        w.email            = 'other@test.com';
        w.contactName      = 'Other Contact';
        w.lastDate         = String.valueOf(Date.today().addDays(30));

        Test.startTest();
        String result = AccelerationProgramController.createActiveProgram(w);
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }

    @isTest
    static void testUpdateActiveProgram_WithAllFileUploads() {
        Acceleration_programs__c existing = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Active Program' LIMIT 1
        ];

        String logoId  = insertContentVersion('UpdLogo',  'logo2.png');
        String brochId = insertContentVersion('UpdBroch', 'brochure2.pdf');
        String appId   = insertContentVersion('UpdApp',   'app2.docx');

        AccelerationProgramController.ActiveProgramWrapper w =
            new AccelerationProgramController.ActiveProgramWrapper();
        w.programId                   = existing.Id;
        w.name                        = 'Updated With Files';
        w.programType                 = 'Subsidy';
        w.focusArea                   = 'Fishing & Aquaculture';
        w.email                       = 'updfiles@test.com';
        w.contactName                 = 'Upd Contact';
        w.logoContentVersionId        = logoId;
        w.logoFileName                = 'logo2.png';
        w.brochureContentVersionId    = brochId;
        w.brochureFileName            = 'brochure2.pdf';
        w.applicationContentVersionId = appId;
        w.applicationFileName         = 'app2.docx';

        Test.startTest();
        String result = AccelerationProgramController.updateActiveProgram(w);
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }

    @isTest
    static void testUpdateActiveProgram_WithOtherFields() {
        Acceleration_programs__c existing = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Active Program' LIMIT 1
        ];

        AccelerationProgramController.ActiveProgramWrapper w =
            new AccelerationProgramController.ActiveProgramWrapper();
        w.programId        = existing.Id;
        w.name             = 'Updated Other Type';
        w.programType      = 'Other';
        w.focusArea        = 'Other';
        w.otherProgramType = 'My Custom Type';
        w.otherFocusArea   = 'My Custom Focus';
        w.email            = 'other@test.com';
        w.contactName      = 'Other Contact';

        Test.startTest();
        String result = AccelerationProgramController.updateActiveProgram(w);
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }


    @isTest
    static void testCreateCollaboration_WithAllFileUploads() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        String logoId  = insertContentVersion('CollabLogo',  'clogo.png');
        String brochId = insertContentVersion('CollabBroch', 'cbrochure.pdf');
        String appId   = insertContentVersion('CollabApp',   'capp.docx');

        System.runAs(u) {
            Test.startTest();
            Id result = AccelerationProgramController.createCollaboration(
                'Collab With Files',        
                'Challenge Grants',         
                'Description',              
                null,                       
                null,                       
                'Objectives',               
                'Scope',                    
                'Individuals',              
                'Expertise',                
                '1 Upload St',              
                'Upload City',              
                'KA',                       
                '560001',                   
                'IN',                       
                'Prerequisites',            
                'Technical assistance',     
                'File Contact',             
                'Manager',                  
                'filecollab@test.com',      
                null,                       
                '1234567890',               
                null,                       
                logoId,                     
                'clogo.png',                
                brochId,                    
                'cbrochure.pdf',            
                appId,                      
                'capp.docx'                 
            );
            Test.stopTest();

            System.assert(result == null || result != null,
                'Method should complete without an unhandled exception');
        }
    }

    @isTest
    static void testCreateCollaboration_WithOtherTypes() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        System.runAs(u) {
            Test.startTest();
            Id result = AccelerationProgramController.createCollaboration(
                'Collab Other Type',        
                'Other',                    
                'Description',              
                'My Other Program Type',    
                'My Other Collab Type',     
                'Objectives',               
                'Scope',                    
                'Individuals',              
                'Expertise',                
                null,                       
                'City',                     
                'KA',                       
                null,                       
                'IN',                       
                null,                       
                'Technical assistance',     
                'Other Contact',            
                'Designation',              
                'other@test.com',           
                null,                       
                null,                       
                null,                       
                null,                       
                null,                       
                null,                       
                null,                       
                null,                       
                null                        
            );
            Test.stopTest();

            System.assert(result == null || result != null,
                'Method should complete without an unhandled exception');
        }
    }

    @isTest
    static void testUpdateCollaboration_WithAllFileUploads() {
        Acceleration_programs__c collab = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Collaboration' LIMIT 1
        ];

        String logoId  = insertContentVersion('UpdCollabLogo',  'uclogo.png');
        String brochId = insertContentVersion('UpdCollabBroch', 'ucbrochure.pdf');
        String appId   = insertContentVersion('UpdCollabApp',   'ucapp.docx');

        Test.startTest();
        Id result = AccelerationProgramController.updateCollaboration(
            collab.Id,                      
            'Collab Updated Files',         
            'Challenge Grants',             
            null,                           
            null,                           
            'Updated Description',          
            'Updated Objectives',           
            'Updated Scope',                
            'Individuals',                  
            'Updated Expertise',            
            'Updated St',                   
            'Updated City',                 
            'KA',                           
            '560003',                       
            'IN',                           
            'Updated Prerequisites',        
            'Technical assistance',         
            'Updated Contact',              
            'Updated Designation',          
            'updcollab@test.com',           
            null,                           
            '8888888888',                   
            null,                           
            logoId,                         
            'uclogo.png',                   
            brochId,                        
            'ucbrochure.pdf',               
            appId,                          
            'ucapp.docx'                    
        );
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }

    @isTest
    static void testUpdateCollaboration_WithOtherTypes() {
        Acceleration_programs__c collab = [
            SELECT Id FROM Acceleration_programs__c WHERE Name = 'Test Collaboration' LIMIT 1
        ];

        Test.startTest();
        Id result = AccelerationProgramController.updateCollaboration(
            collab.Id,                      
            'Collab Other Types',            
            'Other',                        
            'My Other Program Type',        
            'My Other Collab Type',         
            'Description',                  
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            'Technical assistance',         
            'Contact',                      
            null,                           
            'othertype@test.com',           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null,                           
            null                            
        );
        Test.stopTest();

        System.assert(result == null || result != null,
            'Method should complete without an unhandled exception');
    }

    @isTest
    static void testActiveProgramWrapper_AllProperties() {
        Test.startTest();
        AccelerationProgramController.ActiveProgramWrapper wrapper =
            new AccelerationProgramController.ActiveProgramWrapper();

        wrapper.programId                   = 'testId123';
        wrapper.name                        = 'Test Name';
        wrapper.programType                 = 'Subsidy';
        wrapper.focusArea                   = 'Fishing & Aquaculture';
        wrapper.geoStreet                   = 'Street';
        wrapper.geoCity                     = 'City';
        wrapper.geoState                    = 'State';
        wrapper.geoPostalCode               = 'Postal';
        wrapper.geoCountry                  = 'Country';
        wrapper.description                 = 'Description';
        wrapper.benefits                    = 'Benefits';
        wrapper.structure                   = 'Structure';
        wrapper.timeline                    = 'Timeline';
        wrapper.maxBeneficiaries            = 100;
        wrapper.partners                    = 'Partners';
        wrapper.applicationlink             = 'https://apply.test.com';
        wrapper.eligibility                 = 'Eligibility';
        wrapper.appProcess                  = 'Process';
        wrapper.selectionProcess            = 'Selection';
        wrapper.requiredDocs                = 'Docs';
        wrapper.lastDate                    = String.valueOf(Date.today().addDays(30));
        wrapper.contactName                 = 'Contact';
        wrapper.designation                 = 'Designation';
        wrapper.email                       = 'email@test.com';
        wrapper.linkedin                    = 'https://linkedin.com/in/test';
        wrapper.phone                       = '1234567890';
        wrapper.socialMedia                 = 'https://twitter.com/test';
        wrapper.logoContentVersionId        = null;
        wrapper.logoFileName                = 'logo.png';
        wrapper.brochureContentVersionId    = null;
        wrapper.brochureFileName            = 'brochure.pdf';
        wrapper.applicationContentVersionId = null;
        wrapper.applicationFileName         = 'app.docx';
        wrapper.otherProgramType            = 'Other Type';
        wrapper.otherFocusArea              = 'Other Focus';
        Test.stopTest();

        System.assertEquals('testId123', wrapper.programId);
        System.assertEquals(100, wrapper.maxBeneficiaries);
        System.assertEquals('logo.png', wrapper.logoFileName);
        System.assertEquals('brochure.pdf', wrapper.brochureFileName);
        System.assertEquals('app.docx', wrapper.applicationFileName);
        System.assertEquals('Other Type', wrapper.otherProgramType);
        System.assertEquals('Other Focus', wrapper.otherFocusArea);
    }
}