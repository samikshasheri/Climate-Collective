public with sharing class AccelerationProgramController {

    public class ActiveProgramWrapper {
        @AuraEnabled public String programId { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String programType { get; set; }
        @AuraEnabled public String focusArea { get; set; }
        @AuraEnabled public String geoStreet { get; set; }
        @AuraEnabled public String otherProgramType { get; set; }
        @AuraEnabled public String otherFocusArea { get; set; }
        @AuraEnabled public String geoCity { get; set; }
        @AuraEnabled public String geoState { get; set; }
        @AuraEnabled public String geoPostalCode { get; set; }
        @AuraEnabled public String geoCountry { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public String benefits { get; set; }
        @AuraEnabled public String structure { get; set; }
        @AuraEnabled public String timeline { get; set; }
        @AuraEnabled public Decimal maxBeneficiaries { get; set; }
        @AuraEnabled public String partners { get; set; }
        @AuraEnabled public String applicationlink { get; set; }
        @AuraEnabled public String eligibility { get; set; }
        @AuraEnabled public String appProcess { get; set; }
        @AuraEnabled public String selectionProcess { get; set; }
        @AuraEnabled public String requiredDocs { get; set; }
        @AuraEnabled public String lastDate { get; set; }
        @AuraEnabled public String contactName { get; set; }
        @AuraEnabled public String designation { get; set; }
        @AuraEnabled public String email { get; set; }
        @AuraEnabled public String linkedin { get; set; }
        @AuraEnabled public String phone { get; set; }
        @AuraEnabled public String socialMedia { get; set; }
        @AuraEnabled public String logocontentVersionId { get; set; }
        @AuraEnabled public String logoFileName { get; set; }
        @AuraEnabled public String brochureContentVersionId { get; set; }
        @AuraEnabled public String brochureFileName { get; set; }
        @AuraEnabled public String applicationContentVersionId { get; set; }
        @AuraEnabled public String applicationFileName { get; set; }
    }


    @AuraEnabled(cacheable=true)
    public static String getRecordTypeId(String objectName, String recordTypeDeveloperName) {
        try {
            Schema.SObjectType targetType = Schema.getGlobalDescribe().get(objectName);
            Schema.DescribeSObjectResult describe = targetType.getDescribe();
            Map<String, Schema.RecordTypeInfo> recordTypeMap = describe.getRecordTypeInfosByDeveloperName();
            if (recordTypeMap.containsKey(recordTypeDeveloperName)) {
                return recordTypeMap.get(recordTypeDeveloperName).getRecordTypeId();
            }
        } catch (Exception e) {
        }
        return null;
    }

    
    @AuraEnabled
    public static String createActiveProgram(ActiveProgramWrapper data) {
        try {
            Id currentUserId = UserInfo.getUserId();
            Role__c userRole = [
                SELECT Id, Community_Identity__c, User__c
                FROM Role__c WHERE User__c = :currentUserId LIMIT 1
            ];
            Id activeProgramRecordTypeId = Schema.SObjectType.Acceleration_programs__c
                .getRecordTypeInfosByDeveloperName().get('Active_Programs').getRecordTypeId();

            Acceleration_programs__c program = new Acceleration_programs__c();
            program.RecordTypeId                = activeProgramRecordTypeId;
            program.Name                        = data.name;
            program.Program_Type__c             = data.programType;
            program.Industry_Focus_Area__c      = data.focusArea;
            program.Description_of_Program__c   = data.description;
            program.User__c                     = userRole.User__c;

            if (!String.isBlank(data.geoStreet))        { program.Geographic_Scope__Street__s     = data.geoStreet; }
            if (!String.isBlank(data.geoCity))          { program.Geographic_Scope__City__s        = data.geoCity; }
            if (!String.isBlank(data.geoState))         { program.Geographic_Scope__StateCode__s   = data.geoState; }
            if (!String.isBlank(data.geoPostalCode))    { program.Geographic_Scope__PostalCode__s  = data.geoPostalCode; }
            if (!String.isBlank(data.geoCountry))       { program.Geographic_Scope__CountryCode__s = data.geoCountry; }
            if (!String.isBlank(data.otherProgramType)) { program.Other_Program_Type__c            = data.otherProgramType; }
            if (!String.isBlank(data.otherFocusArea))   { program.Other_Industry_Focus_Area__c     = data.otherFocusArea; }

            program.Program_benefits__c      = data.benefits;
            program.Structure_of_Program__c  = data.structure;
            program.Timeline_of_Program__c   = data.timeline;
            program.Key_Partners__c          = data.partners;
            program.Application_Link__c      = data.applicationlink;
            program.Application_Process__c   = data.appProcess;
            program.Selection_Process__c     = data.selectionProcess;
            program.Eligibility_Criteria__c  = data.eligibility;
            program.Required_Documents__c    = data.requiredDocs;
            program.Social_Media_Links__c    = data.socialMedia;

            if (data.maxBeneficiaries != null)  { program.Max_no_of_Beneficiaries__c = data.maxBeneficiaries; }
            if (!String.isBlank(data.lastDate)) { program.Last_Date_To_Apply__c = Date.valueOf(data.lastDate); }

            program.Primary_Contact_Person__c = data.contactName;
            program.Designation__c            = data.designation;
            program.Email_ID__c               = data.email;
            program.LinkedIn_Profile__c       = data.linkedin;
            if (!String.isBlank(data.phone)) { program.Phone_no__c = data.phone; }

            if (!String.isBlank(data.logoContentVersionId) && !String.isBlank(data.logoFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.generatePublicURL(data.logoContentVersionId);
                if (result != null && result.success) {
                    program.Program_Logo__c              = result.distributionPublicUrl;
                    program.Program_Logo_Download_Url__c = result.contentDownloadUrl;
                }
            }

            insert program;

            Boolean needsUpdate = false;

            if (!String.isBlank(data.brochureContentVersionId) && !String.isBlank(data.brochureFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.generatePublicURL(data.brochureContentVersionId);
                if (result != null && result.success) {
                    program.Program_Brochure__c          = result.distributionPublicUrl;
                    program.Program_Brochure_filename__c = data.brochureFileName;
                    needsUpdate = true;
                }
            }

            if (!String.isBlank(data.applicationContentVersionId) && !String.isBlank(data.applicationFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.generatePublicURL(data.applicationContentVersionId);
                if (result != null && result.success) {
                    program.Application_Template__c          = result.distributionPublicUrl;
                    program.Application_template_filename__c = data.applicationFileName;
                    needsUpdate = true;
                }
            }

            if (needsUpdate) { update program; }

            return program.Id;

        } catch (Exception e) {
            IntegrationLogs.logIntegration('AccelerationProgramController.createActiveProgram',
                'Error creating program:' + e.getTypeName() + ' | Line ' + e.getLineNumber()
                + ' | ' + e.getMessage() + ' | ' + e.getStackTraceString());
            return null;
        }
    }


    @AuraEnabled
    public static String updateActiveProgram(ActiveProgramWrapper data) {
        try {
            Acceleration_programs__c program = [
                SELECT Id, RecordTypeId FROM Acceleration_programs__c
                WHERE Id = :data.programId LIMIT 1
            ];

            program.Name                        = data.name;
            program.Program_Type__c             = data.programType;
            program.Industry_Focus_Area__c      = data.focusArea;
            program.Description_of_Program__c   = data.description;

            if (!String.isBlank(data.geoStreet))        { program.Geographic_Scope__Street__s     = data.geoStreet; }
            if (!String.isBlank(data.geoCity))          { program.Geographic_Scope__City__s        = data.geoCity; }
            if (!String.isBlank(data.geoState))         { program.Geographic_Scope__StateCode__s   = data.geoState; }
            if (!String.isBlank(data.geoPostalCode))    { program.Geographic_Scope__PostalCode__s  = data.geoPostalCode; }
            if (!String.isBlank(data.geoCountry))       { program.Geographic_Scope__CountryCode__s = data.geoCountry; }
            if (!String.isBlank(data.otherProgramType)) { program.Other_Program_Type__c            = data.otherProgramType; }
            if (!String.isBlank(data.otherFocusArea))   { program.Other_Industry_Focus_Area__c     = data.otherFocusArea; }

            program.Program_benefits__c      = data.benefits;
            program.Structure_of_Program__c  = data.structure;
            program.Timeline_of_Program__c   = data.timeline;
            program.Key_Partners__c          = data.partners;
            program.Application_Link__c      = data.applicationlink;
            program.Application_Process__c   = data.appProcess;
            program.Selection_Process__c     = data.selectionProcess;
            program.Eligibility_Criteria__c  = data.eligibility;
            program.Required_Documents__c    = data.requiredDocs;
            program.Social_Media_Links__c    = data.socialMedia;

            program.Max_no_of_Beneficiaries__c = (data.maxBeneficiaries != null) ? data.maxBeneficiaries : null;

            if (!String.isBlank(data.lastDate)) { program.Last_Date_To_Apply__c = Date.valueOf(data.lastDate); }

            program.Primary_Contact_Person__c = data.contactName;
            program.Designation__c            = data.designation;
            program.Email_ID__c               = data.email;
            program.LinkedIn_Profile__c       = data.linkedin;
            program.Phone_no__c               = !String.isBlank(data.phone) ? data.phone : null;

            if (!String.isBlank(data.logoContentVersionId) && !String.isBlank(data.logoFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.generatePublicURL(data.logoContentVersionId);
                if (result != null && result.success) {
                    program.Program_Logo__c              = result.distributionPublicUrl;
                    program.Program_Logo_Download_Url__c = result.contentDownloadUrl;
                }
            }

            update program;

            if (!String.isBlank(data.brochureContentVersionId) && !String.isBlank(data.brochureFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.uploadFileAndGenerateLink(
                        data.brochureContentVersionId, data.brochureFileName,
                        'Acceleration_Programs__c', 'Program_Brochure__c', program.Id);
                if (result != null && result.success) {
                    update new Acceleration_programs__c(
                        Id = program.Id,
                        Program_Brochure__c          = result.distributionPublicUrl,
                        Program_Brochure_filename__c = data.brochureFileName
                    );
                }
            }

            if (!String.isBlank(data.applicationContentVersionId) && !String.isBlank(data.applicationFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.uploadFileAndGenerateLink(
                        data.applicationContentVersionId, data.applicationFileName,
                        'Acceleration_Programs__c', 'Application_Template__c', program.Id);
                if (result != null && result.success) {
                    update new Acceleration_programs__c(
                        Id = program.Id,
                        Application_Template__c          = result.distributionPublicUrl,
                        Application_template_filename__c = data.applicationFileName
                    );
                }
            }

            return program.Id;

        } catch (Exception e) {
            IntegrationLogs.logIntegration('AccelerationProgramController.updateActiveProgram',
                'Error updating program:' + e.getTypeName() + ' | Line ' + e.getLineNumber()
                + ' | ' + e.getMessage() + ' | ' + e.getStackTraceString());
            return null;
        }
    }

 
    @AuraEnabled
    public static void deleteProgram(String programId) {
        try {
            Acceleration_programs__c program = [
                SELECT Id, Is_Active__c FROM Acceleration_programs__c WHERE Id = :programId LIMIT 1
            ];
            program.Is_Active__c = true;
            update program;
        } catch (Exception e) {
            IntegrationLogs.logIntegration('AccelerationProgramController.deleteProgram',
                'Error deleting program:' + e.getTypeName() + ' | Line ' + e.getLineNumber()
                + ' | ' + e.getMessage() + ' | ' + e.getStackTraceString());
        }
    }

    @AuraEnabled
    public static void deleteCollaboration(String collaborationId) {
        try {
            Acceleration_programs__c collaboration = [
                SELECT Id, Is_Active__c FROM Acceleration_programs__c WHERE Id = :collaborationId LIMIT 1
            ];
            collaboration.Is_Active__c = true;
            update collaboration;
        } catch (Exception e) {
            IntegrationLogs.logIntegration('AccelerationProgramController.deleteCollaboration',
                'Error deleting collaboration:' + e.getTypeName() + ' | Line ' + e.getLineNumber()
                + ' | ' + e.getMessage() + ' | ' + e.getStackTraceString());
        }
    }

  
    @AuraEnabled
    public static String createCollaboration(
        String programName, String programType, String description, String otherProgramType, String otherCollaborationType,
        String objectives, String scopeOfWork, String eligiblePartnerTypes,
        String expertiseNeeded, String geoStreet, String geoCity,
        String geoState, String geoPostalCode, String geoCountry,
        String prerequisites, String collaborationType, String contactPerson,
        String designation, String email, String linkedin,
        String phone, String socialMedia,
        String logocontentversionId, String logoFileName,
        String brochureContentVersionId, String brochureFileName,
        String applicationContentVersionId, String applicationFileName
    ) {
        try {
            Id currentUserId = UserInfo.getUserId();
            List<Role__c> roles = [
                SELECT Id, Community_Identity__c, User__c FROM Role__c
                WHERE User__c = :currentUserId LIMIT 1
            ];
            if (roles.isEmpty()) {
                IntegrationLogs.logIntegration('AccelerationProgramController.createCollaboration',
                    'Error: role not assigned to user');
            }

            Role__c userRole = roles[0];
            Id collaborationRecordTypeId = Schema.SObjectType.Acceleration_programs__c
                .getRecordTypeInfosByDeveloperName().get('Collaborations').getRecordTypeId();

            Acceleration_programs__c collaboration = new Acceleration_programs__c();
            collaboration.RecordTypeId              = collaborationRecordTypeId;
            collaboration.Name                      = programName;
            collaboration.Program_Type__c           = programType;
            collaboration.Description_of_Program__c = description;
            collaboration.Objectives_of_Program__c  = objectives;
            collaboration.Scope_of_Work__c          = scopeOfWork;
            collaboration.Eligible_Partner_Types__c = eligiblePartnerTypes;
            collaboration.Expertise_Needed__c       = expertiseNeeded;
            collaboration.User__c                   = userRole.User__c;

            if (!String.isBlank(geoStreet))        { collaboration.Geographic_Scope__Street__s     = geoStreet; }
            if (!String.isBlank(geoCity))          { collaboration.Geographic_Scope__City__s        = geoCity; }
            if (!String.isBlank(geoState))         { collaboration.Geographic_Scope__StateCode__s   = geoState; }
            if (!String.isBlank(geoPostalCode))    { collaboration.Geographic_Scope__PostalCode__s  = geoPostalCode; }
            if (!String.isBlank(geoCountry))       { collaboration.Geographic_Scope__CountryCode__s = geoCountry; }
            if (!String.isBlank(otherProgramType)) { collaboration.Other_Program_Type__c            = otherProgramType; }
            if (!String.isBlank(otherCollaborationType)){ collaboration.Other_Collaboration_Type__c  = otherCollaborationType; }  

            collaboration.Prerequisites__c          = prerequisites;
            collaboration.Collaboration_Type__c     = collaborationType;
            collaboration.Primary_Contact_Person__c = contactPerson;
            collaboration.Designation__c            = designation;
            collaboration.Email_ID__c               = email;
            collaboration.LinkedIn_Profile__c       = linkedin;
            collaboration.Social_Media_Links__c     = socialMedia;
            if (!String.isBlank(phone)) { collaboration.Phone_no__c = phone; }

            if (!String.isBlank(logocontentversionId) && !String.isBlank(logoFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.generatePublicURL(logocontentversionId);
                if (result != null && result.success) {
                    collaboration.Program_Logo__c              = result.distributionPublicUrl;
                    collaboration.Program_Logo_Download_Url__c = result.contentDownloadUrl;
                }
            }

            insert collaboration;

            Boolean needsUpdate = false;

            if (!String.isBlank(brochureContentVersionId) && !String.isBlank(brochureFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.generatePublicURL(brochureContentVersionId);
                if (result != null && result.success) {
                    collaboration.Program_Brochure__c          = result.distributionPublicUrl;
                    collaboration.Program_Brochure_filename__c = brochureFileName;
                    needsUpdate = true;
                }
            }

            if (!String.isBlank(applicationContentVersionId) && !String.isBlank(applicationFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.generatePublicURL(applicationContentVersionId);
                if (result != null && result.success) {
                    collaboration.Application_Template__c          = result.distributionPublicUrl;
                    collaboration.Application_template_filename__c = applicationFileName;
                    needsUpdate = true;
                }
            }

            if (needsUpdate) { update collaboration; }

            return collaboration.Id;

        } catch (Exception e) {
            IntegrationLogs.logIntegration('AccelerationProgramController.createCollaboration',
                'Error creating collaboration:' + e.getTypeName() + ' | Line ' + e.getLineNumber()
                + ' | ' + e.getMessage() + ' | ' + e.getStackTraceString());
            return null;
        }
    }


    @AuraEnabled
    public static String updateCollaboration(
        String collaborationId, String programName, String programType,
        String otherProgramType,String otherCollaborationType,
        String description, String objectives, String scopeOfWork,
        String eligiblePartnerTypes, String expertiseNeeded,
        String geoStreet, String geoCity, String geoState,
        String geoPostalCode, String geoCountry, String prerequisites,
        String collaborationType, String contactPerson, String designation,
        String email, String linkedin, String phone, String socialMedia,
        String logocontentversionId, String logoFileName,
        String brochureContentVersionId, String brochureFileName,
        String applicationContentVersionId, String applicationFileName
    ) {
        try {
            Acceleration_programs__c collaboration = [
                SELECT Id, RecordTypeId FROM Acceleration_programs__c
                WHERE Id = :collaborationId LIMIT 1
            ];

            collaboration.Name                      = programName;
            collaboration.Program_Type__c           = programType;
            collaboration.Description_of_Program__c = description;
            collaboration.Objectives_of_Program__c  = objectives;
            collaboration.Scope_of_Work__c          = scopeOfWork;
            collaboration.Eligible_Partner_Types__c = eligiblePartnerTypes;
            collaboration.Expertise_Needed__c       = expertiseNeeded;

            if (!String.isBlank(geoStreet))        { collaboration.Geographic_Scope__Street__s     = geoStreet; }
            if (!String.isBlank(geoCity))          { collaboration.Geographic_Scope__City__s        = geoCity; }
            if (!String.isBlank(geoState))         { collaboration.Geographic_Scope__StateCode__s   = geoState; }
            if (!String.isBlank(geoPostalCode))    { collaboration.Geographic_Scope__PostalCode__s  = geoPostalCode; }
            if (!String.isBlank(geoCountry))       { collaboration.Geographic_Scope__CountryCode__s = geoCountry; }
            if (!String.isBlank(otherProgramType)) { collaboration.Other_Program_Type__c            = otherProgramType; }
            if (!String.isBlank(otherCollaborationType)){ collaboration.Other_Collaboration_Type__c  = otherCollaborationType; }  


            collaboration.Prerequisites__c          = prerequisites;
            collaboration.Collaboration_Type__c     = collaborationType;
            collaboration.Primary_Contact_Person__c = contactPerson;
            collaboration.Designation__c            = designation;
            collaboration.Email_ID__c               = email;
            collaboration.LinkedIn_Profile__c       = linkedin;
            collaboration.Social_Media_Links__c     = socialMedia;
            collaboration.Phone_no__c               = !String.isBlank(phone) ? phone : null;

            if (!String.isBlank(logocontentversionId) && !String.isBlank(logoFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.generatePublicURL(logocontentversionId);
                if (result != null && result.success) {
                    collaboration.Program_Logo__c              = result.distributionPublicUrl;
                    collaboration.Program_Logo_Download_Url__c = result.contentDownloadUrl;
                }
            }

            update collaboration;

            if (!String.isBlank(brochureContentVersionId) && !String.isBlank(brochureFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.uploadFileAndGenerateLink(
                        brochureContentVersionId, brochureFileName,
                        'Acceleration_Programs__c', 'Program_Brochure__c', collaboration.Id);
                if (result != null && result.success) {
                    update new Acceleration_programs__c(
                        Id = collaboration.Id,
                        Program_Brochure__c          = result.distributionPublicUrl,
                        Program_Brochure_filename__c = brochureFileName
                    );
                }
            }

            if (!String.isBlank(applicationContentVersionId) && !String.isBlank(applicationFileName)) {
                FileUploadController.UploadResult result =
                    FileUploadController.uploadFileAndGenerateLink(
                        applicationContentVersionId, applicationFileName,
                        'Acceleration_Programs__c', 'Application_Template__c', collaboration.Id);
                if (result != null && result.success) {
                    update new Acceleration_programs__c(
                        Id = collaboration.Id,
                        Application_Template__c          = result.distributionPublicUrl,
                        Application_template_filename__c = applicationFileName
                    );
                }
            }

            return collaboration.Id;

        } catch (Exception e) {
            IntegrationLogs.logIntegration('AccelerationProgramController.updateCollaboration',
                'Error updating collaboration:' + e.getTypeName() + ' | Line ' + e.getLineNumber()
                + ' | ' + e.getMessage() + ' | ' + e.getStackTraceString());
            return null;
        }
    }


    @AuraEnabled(cacheable=false)
    public static Acceleration_programs__c getCollaborationById(String collaborationId) {
        try {
            return [
                SELECT Id, Name, Program_Type__c, Other_Program_Type__c,
                       Description_of_Program__c,Other_Collaboration_Type__c,
                       Objectives_of_Program__c, Scope_of_Work__c,
                       Eligible_Partner_Types__c, Expertise_Needed__c,
                       Geographic_Scope__Street__s, Geographic_Scope__City__s,
                       Geographic_Scope__StateCode__s, Geographic_Scope__PostalCode__s,
                       Geographic_Scope__CountryCode__s, Prerequisites__c,
                       Collaboration_Type__c, Primary_Contact_Person__c,
                       Designation__c, Email_ID__c, Linkedin_profile__c,
                       Phone_no__c, Social_Media_Links__c,
                       Program_Logo_Download_Url__c
                FROM Acceleration_programs__c
                WHERE Id = :collaborationId AND Is_Active__c = false
                LIMIT 1
            ];
        } catch (Exception e) {
            IntegrationLogs.logIntegration('AccelerationProgramController.getCollaborationById',
                'Error fetching collaboration:' + e.getTypeName() + ' | Line ' + e.getLineNumber()
                + ' | ' + e.getMessage() + ' | ' + e.getStackTraceString());
            return null;
        }
    }


    @AuraEnabled(cacheable=true)
    public static List<Acceleration_programs__c> getCollaborations() {
        try {
            return [
                SELECT Id, Name, Description_of_Program__c, Primary_Contact_Person__c,Program_Type__c,Other_Collaboration_Type__c,
                       Linkedin_profile__c, Collaboration_Type__c, Eligible_Partner_Types__c,Other_Program_Type__c,
                       Primary_Role__c, Program_Logo_Download_Url__c
                FROM Acceleration_programs__c
                WHERE Record_Type_Name__c = 'Collaborations' AND Is_Active__c = false
                ORDER BY CreatedDate DESC LIMIT 100
            ];
        } catch (Exception e) {
            return null;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Acceleration_programs__c> getActivePrograms() {
        return [
            SELECT Id, Name, Description_of_Program__c, Program_Type__c,
                   Other_Program_Type__c, Other_Industry_Focus_Area__c,
                   Linkedin_profile__c, Application_Link__c, Last_Date_To_Apply__c,
                   Primary_Role__c, Industry_Focus_Area__c, Primary_Contact_Person__c,
                   Program_Logo_Download_Url__c
            FROM Acceleration_programs__c
            WHERE Record_Type_Name__c = 'Active Programs'
            AND Last_Date_To_Apply__c >= :Date.today() AND Is_Active__c = false
            ORDER BY Last_Date_To_Apply__c DESC
        ];
    }

    @AuraEnabled(cacheable=true)
    public static List<Acceleration_programs__c> getActiveProgramsforProfile(Id userId) {
        return [
            SELECT Id, Name, Description_of_Program__c, Program_Type__c,
                   Other_Program_Type__c, Other_Industry_Focus_Area__c,
                   Application_Link__c, Last_Date_To_Apply__c, Primary_Role__c,
                   Industry_Focus_Area__c, Primary_Contact_Person__c,
                   Program_Logo_Download_Url__c, Linkedin_profile__c,
                   Geographic_Scope__Street__s, Geographic_Scope__City__s,
                   Geographic_Scope__StateCode__s, Geographic_Scope__PostalCode__s,
                   Geographic_Scope__CountryCode__s, Program_benefits__c,
                   Structure_of_Program__c, Timeline_of_Program__c,
                   Max_no_of_Beneficiaries__c, Key_Partners__c,
                   Application_Process__c, Selection_Process__c,
                   Eligibility_Criteria__c, Required_Documents__c,
                   Designation__c, Email_ID__c, Is_Active__c,
                   Phone_no__c, Social_Media_Links__c
            FROM Acceleration_programs__c
            WHERE Record_Type_Name__c = 'Active Programs'
            AND Last_Date_To_Apply__c >= :Date.today()
            AND User__c = :userId AND Is_Active__c = false
            ORDER BY Last_Date_To_Apply__c DESC
        ];
    }

    @AuraEnabled(cacheable=true)
    public static Boolean isOrganization() {
        User currentUser = [
            SELECT isOrganization__c FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1
        ];
        return currentUser.isOrganization__c;
    }

    @AuraEnabled(cacheable=true)
    public static List<Acceleration_programs__c> getCollaborationPrograms(Id userId) {
        try {
            return [
                SELECT Id, Name, Description_of_Program__c, Collaboration_Type__c,Other_Program_Type__c,Other_Collaboration_Type__c,
                       Eligible_Partner_Types__c, Primary_Role__c, Program_Logo_Download_Url__c,
                       Linkedin_profile__c, Primary_Contact_Person__c, Is_Active__c
                FROM Acceleration_programs__c
                WHERE Record_Type_Name__c = 'Collaborations'
                AND User__c = :userId AND Is_Active__c = false
                ORDER BY CreatedDate DESC LIMIT 100
            ];
        } catch (Exception e) {
            return null;
        }
    }
}