public with sharing class OrganizationController {
    
    
@AuraEnabled
public static ResponseWrapper updateOrganizationDetails(
    String organizationId,
    String aboutUs,
    String website,
    String street,
    String city,
    String state,
    String country,
    String postalCode
) {

    try {

        if (organizationId == null) {
            return (new ResponseWrapper(null, false, 'Invalid Organization'));
        }

        if (aboutUs != null && aboutUs.length() > 300) {
             return (new ResponseWrapper(null, false, 'Describe your organization in up to 300 characters'));
        }

        Account acc = [
            SELECT Id
            FROM Account
            WHERE Id = :organizationId
            LIMIT 1
        ];

        acc.About_Us__c = aboutUs;
        acc.Website = website;
        acc.BillingStreet = street;
        acc.BillingCity = city;
        acc.BillingStateCode = state;
        acc.BillingCountryCode = country;
        acc.BillingPostalCode = postalCode;

        update acc;
        return (new ResponseWrapper(acc, true, ''));

    } catch (Exception e) {
        IntegrationLogs.logIntegration('OrganizationController.updateOrganizationDetails method', e.getMessage() + ' ' + e.getStackTraceString() + ' ' + e.getLineNumber());
        return (new ResponseWrapper(null, false, 'Internal Server Error'));
    }
}
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getOrganizationDetail(String Id) {
        try {
            if(String.isEmpty(Id)) {
                 return (new ResponseWrapper(null, false, 'Invalid Organization'));
            }
            
            List<Account> acc = [
            SELECT Id, RecordType.Name, Name, Website, Company_Email_ID__c,
                   Industry, About_Us__c, BillingCity, BillingState, 
                   BillingCountry, BillingStreet, BillingPostalCode 
            FROM Account 
            WHERE User__c = :Id
        ];
            
            
            List<User> u = [
            SELECT Email, FullPhotoUrl, Banner_image__c
            FROM User 
            WHERE Id = :Id
        ];
            
            Boolean isSelf = MosambiUtility.isSelf(Id);
            Boolean isFollower = false;
            Boolean isFollowing = false;
            
            if(!isSelf) {
                Map<String, Boolean> follow = MosambiUtility.userDataVisiblity(Id);
                isFollower = follow.get('isFollower');
                isFollowing = follow.get('isFollowing');
            }
            
            if(acc.isEmpty()) {
                 return (new ResponseWrapper(null, false, 'Organization not found'));
            }
            
            Map<String, Boolean> types = new Map<String, Boolean>{
                'Investor' => false,
                'Startup' => false,
                'Service Providers' => false,
                'Government Agency' => false,
                'ESO' => false,
                'Foundation' => false,
                'Corporate' => false
            };
            
            if (acc[0].RecordType.Name != null) {
                types.put(acc[0].RecordType.Name, true);
            }
            List<User> con= [SELECT Contact.Approval_Status__c FROM user Where id=:UserInfo.getUserId()];
            Boolean isApproved;
            if(!con.isEmpty()){
                if(con[0].Contact.Approval_Status__c=='Approved'){
                    isApproved = true;
                }
            }

            List<Manage_Financials_Access__c> accessedUsers = [SELECT Id FROM Manage_Financials_Access__c WHERE Account__c =: acc[0].Id AND User__c =: UserInfo.getUserId()];
            Boolean permittedUser = false;
            if(accessedUsers.size() > 0) {
                permittedUser = true;
            }
            
            OrganizationDetailWrapper wrapper = new OrganizationDetailWrapper(acc[0], types, isSelf,isFollowing, isFollower, isApproved, u[0], permittedUser);
            return (new ResponseWrapper(wrapper, true, ''));
            
        }catch (Exception e) {
            IntegrationLogs.logIntegration('OrganizationController.getOrganizationDetail', e.getMessage() + ' ' + e.getStackTraceString() + ' ' + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));  
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static String getAccountRecordTypeName(Id userId) {
        return [
        SELECT RecordType.Name
        FROM Account
        WHERE User__c = :userId
        LIMIT 1
    ].RecordType.Name;
    }
    
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getOrgBasic(String Id){
        try {
            if(String.isEmpty(Id)) {
                return (new ResponseWrapper(null, false, 'Invalid Organization'));
            }
            
            List<Account> acc = [SELECT Id, Name, Description, Social_Media_links__c,
                                Executive_Summary__c, Unique_Value_Proposition__c, Stage_of_Startup__c, Stage_of_Product__c, Customer_Type__c, 
                                Primary_users_customers__c, Are_you_revenue_generating__c, Have_you_applied_for_any_IP__c,Referral__c,Target_Market__c,
                                If_yes_Upload_IP_certificate__c, Company_Pitch_Deck__c, Business_Plan_Doc__c, One_liner_pitch_Elevator_pitch__c,Executive_Summary_File_Name__c,
                                Problem_Statement__c, Proposed_Solution__c, Domain_3__c, Other_Domain__c,Mission__c, Vision__c, Year_of_incorporation__c, Poicy_documents_Name__c,
                                SDG_Alignment__c, Company_Email_ID__c, BillingCountry, BillingState, BillingCity, BillingStreet, BillingPostalCode,Investment_Case_Studies_File_Name__c,
                                Type_of_Activitites__c,Other_Activities__c, Under_which_ministry__c, Industry_Focus__c,Other_industry_focus__c, Fee_Structure__c, Mode_Of_Communication__c,
                                Service_Offering__c, Investment_Case_Studies__c, Poicy_document_link__c, Brochure__c, Brochure_Name__c, Licenses__c, Licenses_Name__c, Team_Size__c,
                                Average_Project_Period__c, Average_Response_Time__c, RecordType.Name, Target_Beneficiaries__c, Accredited_Status__c,Business_Plan_Doc_File_Name__c,Upload_Ip_Certificate_File_Name__c,Company_Pitch_Deck_File_Name__c,
                                X_Plus_Years_Sr_Management__c, Serial_Entrepreneur__c, Early_Stage_Investing_Exp__c, Net_worth_more_than_2_Cr__c , Fee__c,
                                GST_number__c, Company_Structure__c, Licenses_to_Operate__c, Standard_Confidentiality_Agreement__c, Standard_Confidentiality_Agreement_Name__c
                                FROM Account WHERE User__c =: Id];
            if(acc.isEmpty()) {
                return (new ResponseWrapper(null, false, 'Organization not found'));
            }
            
            Decimal jobSuccessRate = 0;
            
            if(acc[0].RecordType.Name == 'Service Providers') {
                List<Service_Providers__c> sp = [SELECT Id FROM Service_Providers__c WHERE Account__c =: acc[0].Id];
                if(sp.size() != 0) {
                    AggregateResult totalResult = [
                        SELECT COUNT(Id) total
                        FROM Service_Provider_Projects__c
                        WHERE Service_Providers__c = :sp[0].Id
                        ];
                    
                    AggregateResult completedResult = [
                        SELECT COUNT(Id) completed
                        FROM Service_Provider_Projects__c
                        WHERE Service_Providers__c = :sp[0].Id
                        AND Project_Completed__c = true
                        ];
                    
                    Integer totalProjects =
                        (Integer) totalResult.get('total');
                    
                    Integer completedProjects =
                        (Integer) completedResult.get('completed');
                    if (totalProjects > 0) {
                        jobSuccessRate =
                            (Decimal.valueOf(completedProjects) / totalProjects) * 10;
                        
                        // cap at 10
                        if (jobSuccessRate > 10) {
                            jobSuccessRate = 10;
                        }
                    }
                    
                    jobSuccessRate = jobSuccessRate.setScale(2);
                    
                }
            }
            
            Set<String> countrySet = new Set<String>();
            
            // Add BillingCountry optionally
            if (String.isNotBlank(acc[0].BillingCountry)) {
                countrySet.add(acc[0].BillingCountry.trim());
            }
            
            // Add CPA countries
            for (ContactPointAddress cpa : [
                SELECT Country
                FROM ContactPointAddress
                WHERE ParentId = :acc[0].Id
                AND isOrg__c = true
            ]) {
                if (String.isNotBlank(cpa.Country)) {
                    countrySet.add(cpa.Country.trim());
                }
            }
            
            List<String> countries = new List<String>();
            countries.addAll(countrySet);
            countries.sort();
            
            List<User> con= [SELECT Contact.Approval_Status__c FROM user Where id=:UserInfo.getUserId()];
            Boolean isApproved;
            if(!con.isEmpty()){
                if(con[0].Contact.Approval_Status__c=='Approved'){
                    isApproved = true;
                }
            }
            
            OrgBasic basic =  new OrgBasic(acc[0], jobSuccessRate, countries, isApproved);
            return (new ResponseWrapper(basic, true, ''));
        } catch (Exception e) {
            IntegrationLogs.logIntegration('OrganizationController.getOrgBasic', e.getMessage() + ' ' + e.getStackTraceString() + ' ' + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper updateOrgBasic(Id accountId, OrgBasicUpdateWrapper wrapper) {
        try {
            if(accountId == null || wrapper == null) {
                return (new ResponseWrapper(null, false, 'Invalid request: Account Id or data missing.'));
            }
            
            // Fetch the account along with RecordType
            Account acc = [
            SELECT Id,
                   RecordType.Name,
                   Domain_3__c,
                   Other_Domain__c,
                   Description,
                   Executive_Summary_File_Name__c,
                   Problem_Statement__c,
                   Proposed_Solution__c,
                   Mission__c,
                   Vision__c,
                   Unique_Value_Proposition__c,
                   Stage_of_Startup__c,
                   Stage_of_Product__c,
                   Customer_Type__c,
                   Primary_users_customers__c,
                   Are_you_revenue_generating__c,
                   Have_you_applied_for_any_IP__c,
                   If_yes_Upload_IP_certificate__c,
                   Upload_Ip_Certificate_File_Name__c, 
                   Company_Pitch_Deck__c,
                   Company_Pitch_Deck_File_Name__c,
                   Business_Plan_Doc__c,
                   Business_Plan_Doc_File_Name__c,
                   One_liner_pitch_Elevator_pitch__c,
                   Social_Media_links__c,
                   Referral__c,
                   Target_Market__c,
                   Year_of_incorporation__c,
                   Company_Email_ID__c,
                   Under_which_ministry__c,
                   Fee_Structure__c,
                   Mode_Of_Communication__c,
                   Service_Offering__c,
                   Poicy_documents_Name__c,
                   Poicy_document_link__c,
                   Investment_Case_Studies__c,
                   Investment_Case_Studies_File_Name__c,
                   Licenses__c,
                   Licenses_Name__c,
                   Brochure__c,
                   Brochure_Name__c,
                   Executive_Summary__c,
                   Average_Project_Period__c,
                   Average_Response_Time__c,
                   Team_Size__c,
                   Target_Beneficiaries__c,
                   Fee__c,
                   GST_number__c,
                   Company_Structure__c,
                   Licenses_to_Operate__c,
                   Standard_Confidentiality_Agreement__c,
                   Standard_Confidentiality_Agreement_Name__c,
                   Industry_Focus__c,
                   Other_industry_focus__c
            FROM Account
            WHERE User__c = :accountId
            LIMIT 1
        ];
            
            String recordTypeName = acc.RecordType.Name;
            
            // ---------- REQUIRED FIELD VALIDATION ----------
            List<String> missingFields = new List<String>();
            
            if(recordTypeName == 'Startup') {
                if(wrapper.stageOfStartup == null) missingFields.add('Stage of Startup');
                if(wrapper.stageOfProduct == null) missingFields.add('Stage of Product');
                if(wrapper.description == null || String.isEmpty(wrapper.description)) missingFields.add('About Us');
            }
            
            if(!missingFields.isEmpty()) {
                return (new ResponseWrapper(null, false, 'Missing required fields: ' + String.join(missingFields, ', ')));
            }
            
            // ---------- UPDATE COMMON FIELDS ----------
            List<String> domainToSave = new List<String>();
            if (wrapper.domain != null) {
                for (String s : wrapper.domain) {
                    if (s != 'Other') domainToSave.add(s);
                }
            }
            acc.Domain_3__c = !domainToSave.isEmpty() ? String.join(domainToSave, ';') : null;
            acc.Other_Domain__c = wrapper.otherDomain;             acc.Description = wrapper.description;
            acc.Problem_Statement__c = wrapper.problemStatement;
            acc.Proposed_Solution__c = wrapper.proposedSolution;
            acc.Unique_Value_Proposition__c = wrapper.uvp;
            acc.One_liner_pitch_Elevator_pitch__c = wrapper.oneLinerPitch;
            acc.Social_Media_links__c = wrapper.socialMedia;
            acc.Referral__c = wrapper.referral;
            acc.Target_Market__c = wrapper.targetMarket;
            acc.Customer_Type__c = wrapper.customerType != null && wrapper.customerType.size() > 0 ? String.join(wrapper.customerType, ';') : null;
            
            acc.Are_you_revenue_generating__c = wrapper.revenueGenerating != null ? wrapper.revenueGenerating : false;
            acc.Have_you_applied_for_any_IP__c = wrapper.hasIP != null ? wrapper.hasIP : false;
            
            // ---------- UPDATE FIELDS BASED ON RECORD TYPE ----------
            if(recordTypeName == 'Startup') {
                acc.Stage_of_Startup__c = wrapper.stageOfStartup;
                acc.Stage_of_Product__c = wrapper.stageOfProduct;
                acc.Mission__c = wrapper.mission;
                acc.Vision__c = wrapper.vision;
                acc.Primary_users_customers__c = wrapper.primaryUsers;
                
                acc.If_yes_Upload_IP_certificate__c = wrapper.ipCertificate != null && wrapper.ipCertificate.contentVersionId != null && String.isNotBlank(wrapper.ipCertificate.contentVersionId) ? handleFileField(wrapper.ipCertificate) : acc.If_yes_Upload_IP_certificate__c;
                acc.Upload_Ip_Certificate_File_Name__c = wrapper.ipCertificate != null ? wrapper.ipCertificate.fileName : acc.Upload_Ip_Certificate_File_Name__c;
                acc.Company_Pitch_Deck__c = wrapper.pitchDeck != null && wrapper.pitchDeck.contentVersionId != null && String.isNotBlank(wrapper.pitchDeck.contentVersionId) ? handleFileField(wrapper.pitchDeck) : acc.Company_Pitch_Deck__c;
                acc.Company_Pitch_Deck_File_Name__c = wrapper.pitchDeck != null ? wrapper.pitchDeck.fileName : acc.Company_Pitch_Deck_File_Name__c;  
                acc.Business_Plan_Doc__c = wrapper.businessPlan != null && wrapper.businessPlan.contentVersionId != null && String.isNotBlank(wrapper.businessPlan.contentVersionId) ? handleFileField(wrapper.businessPlan) : acc.Business_Plan_Doc__c ;
                acc.Business_Plan_Doc_File_Name__c = wrapper.businessPlan != null ? wrapper.businessPlan.fileName : acc.Business_Plan_Doc_File_Name__c; 
                acc.Licenses__c = wrapper.licenses != null && wrapper.licenses.contentVersionId != null && String.isNotBlank(wrapper.licenses.contentVersionId) ? handleFileField(wrapper.licenses) : acc.Licenses__c;
                acc.Licenses_Name__c = wrapper.licenses != null ? wrapper.licenses.fileName : acc.Licenses_Name__c;
                acc.Executive_Summary__c = wrapper.executiveSummary != null && wrapper.executiveSummary.contentVersionId != null && String.isNotBlank(wrapper.executiveSummary.contentVersionId) ? handleFileField(wrapper.executiveSummary) : acc.Executive_Summary__c;
                acc.Executive_Summary_File_Name__c = wrapper.executiveSummary != null ? wrapper.executiveSummary.fileName : acc.Executive_Summary_File_Name__c;
            }
            
            if(recordTypeName == 'Investor') {
                acc.Investment_Case_Studies__c = wrapper.caseStudies != null && wrapper.caseStudies.contentVersionId != null && String.isNotBlank(wrapper.caseStudies.contentVersionId) ? handleFileField(wrapper.caseStudies) : acc.Investment_Case_Studies__c;
                acc.Investment_Case_Studies_File_Name__c = wrapper.caseStudies != null ? wrapper.caseStudies.fileName : acc.Investment_Case_Studies_File_Name__c;
                acc.Accredited_Status__c = wrapper.accreditedStatus;
                acc.Net_worth_more_than_2_Cr__c = wrapper.tangibleNetWork;
                acc.Early_Stage_Investing_Exp__c =  wrapper.investingEarlyStage;
                acc.Serial_Entrepreneur__c = wrapper.serialEntrepreneur;
                acc.X_Plus_Years_Sr_Management__c = wrapper.seniorManagementRoles ;
            }
            
            
            if(recordTypeName == 'Corporate' || recordTypeName == 'Government Agency' || recordTypeName == 'Investor' || recordTypeName == 'ESO' || recordTypeName == 'Foundation') {
                
                acc.Year_of_incorporation__c =wrapper.yearOfIncorporation !=null ?  Date.valueOf(wrapper.yearOfIncorporation):null;
            }
            
            if(recordTypeName != 'Investor'&& recordTypeName != 'Service Providers') {
                acc.Mission__c = wrapper.mission;
                acc.Vision__c = wrapper.vision;
            }
            
            if(recordTypeName == 'Government Agency') {
                acc.Under_which_ministry__c = wrapper.ministry;
                
                if (wrapper.poicyDocuments != null && wrapper.poicyDocuments.contentVersionId != null
                    && String.isNotBlank(wrapper.poicyDocuments.fileName)
                && String.isNotBlank(wrapper.poicyDocuments.contentVersionId)) {
                    
                    FileUploadController.UploadResult file = FileUploadController.generatePublicURL(
                        wrapper.poicyDocuments.contentVersionId
                        );
                    acc.Poicy_document_link__c = file.distributionPublicUrl;
                    acc.Poicy_documents_Name__c = wrapper.poicyDocuments.fileName;
                } else {
                    // No new file uploaded — keep existing values untouched
                    acc.Poicy_document_link__c = acc.Poicy_document_link__c;
                }
            }
            
            if(recordTypeName != 'Investor' && recordTypeName != 'Service Providers' && recordTypeName != 'Startup') {
                acc.Target_Beneficiaries__c = wrapper.targetBeneficiaries;
                acc.SDG_Alignment__c = wrapper.sdg != null && wrapper.sdg.size() > 0
                    ? String.join(wrapper.sdg, ';')
                    : null;
                List<String> activitiesToSave = new List<String>();
                if (wrapper.activities != null) {
                    for (String s : wrapper.activities) {
                        if (s != 'Other') activitiesToSave.add(s);
                    }
                }
                acc.Type_of_Activitites__c = !activitiesToSave.isEmpty() ? String.join(activitiesToSave, ';') : null;
                acc.Other_Activities__c = wrapper.otherActivities;
            }
            
            if(recordTypeName == 'Service Providers') {
                List<String> industryFocusToSave = new List<String>();
                if (wrapper.industryFocus != null) {
                    for (String s : wrapper.industryFocus) {
                        if (s != 'Other') industryFocusToSave.add(s);
                    }
                }
                acc.Industry_Focus__c = !industryFocusToSave.isEmpty() ? String.join(industryFocusToSave, ';') : null;
                acc.Other_industry_focus__c = wrapper.otherIndustryFocus;

                acc.Fee_Structure__c = wrapper.feeStructure;
                acc.Fee__c = wrapper.fee;
                acc.Mode_Of_Communication__c = wrapper.communicationMode;
                acc.Service_Offering__c = wrapper.serviceOffering;
                acc.Brochure__c = wrapper.brochure != null && wrapper.brochure.contentVersionId != null && String.isNotBlank(wrapper.brochure.contentVersionId) ? handleFileField(wrapper.brochure) : acc.Brochure__c;
                acc.Brochure_Name__c = wrapper.brochure != null ? wrapper.brochure.fileName : acc.Brochure_Name__c;
                acc.Primary_users_customers__c = wrapper.primaryUsers;
                acc.Average_Response_Time__c = wrapper.responseTime;
                acc.Average_Project_Period__c = wrapper.projectPeriod;
                acc.Team_Size__c = wrapper.teamSize;
                acc.Licenses__c = wrapper.licenses != null && wrapper.licenses.contentVersionId != null && String.isNotBlank(wrapper.licenses.contentVersionId) ? handleFileField(wrapper.licenses) : acc.Licenses__c;
                acc.Licenses_Name__c = wrapper.licenses != null ? wrapper.licenses.fileName : acc.Licenses_Name__c;
                acc.Standard_Confidentiality_Agreement__c = wrapper.confidentialityAgreement != null && wrapper.confidentialityAgreement.contentVersionId != null && String.isNotBlank(wrapper.confidentialityAgreement.contentVersionId) ? handleFileField(wrapper.confidentialityAgreement) : acc.Standard_Confidentiality_Agreement__c;
                acc.Standard_Confidentiality_Agreement_Name__c = wrapper.confidentialityAgreement != null ? wrapper.confidentialityAgreement.fileName : acc.Standard_Confidentiality_Agreement_Name__c;
                acc.GST_number__c = wrapper.gstNumber;
                acc.Company_Structure__c = wrapper.companyStructure;
                acc.Licenses_to_Operate__c = wrapper.licenseToOperate;
            }
            
            if (recordTypeName != 'Startup' && recordTypeName != 'Investor') {
                
                // Existing CPAs for this org
                List<ContactPointAddress> existingCPAs = [
                        SELECT Id, Country
                        FROM ContactPointAddress
                        WHERE ParentId = :acc.Id
                        AND isOrg__c = true
                    ];
                
                Set<String> existing = new Set<String>();
                for (ContactPointAddress cpa : existingCPAs) {
                    if (String.isNotBlank(cpa.Country)) existing.add(cpa.Country.trim());
                }
                
                // Incoming from UI (labels)
                Set<String> incoming = new Set<String>();
                if (wrapper.countries != null) {
                    for (String c : wrapper.countries) {
                        if (String.isNotBlank(c)) incoming.add(c.trim());
                    }
                }
                
                // INSERT: only values not already in DB
                Set<String> toInsertNames = new Set<String>(incoming);
                toInsertNames.removeAll(existing);
                
                List<ContactPointAddress> toInsert = new List<ContactPointAddress>();
                for (String c : toInsertNames) {
                    toInsert.add(new ContactPointAddress(
                        ParentId = acc.Id,
                    Name = c,
                    Country = c,
                    isOrg__c = true
                        ));
                }
                
                // DELETE: values removed in UI (existing - incoming)
                Set<String> toDeleteNames = new Set<String>(existing);
                toDeleteNames.removeAll(incoming);
                
                List<ContactPointAddress> toDelete = new List<ContactPointAddress>();
                for (ContactPointAddress cpa : existingCPAs) {
                    if (String.isNotBlank(cpa.Country) && toDeleteNames.contains(cpa.Country.trim())) {
                        toDelete.add(cpa);
                    }
                }
                
                if (!toInsert.isEmpty()) insert toInsert;
                if (!toDelete.isEmpty()) delete toDelete;
            }
            
            update acc;
            return (new ResponseWrapper(null, true, ''));
        } catch (Exception e) {
            IntegrationLogs.logIntegration('OrganizationController.updateOrgBaic', e.getMessage() + ' ' + e.getStackTraceString() + ' ' + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @TestVisible
    private static String handleFileField(FileWrapper file) {
        if(file == null || String.isBlank(file.contentVersionId) || String.isBlank(file.fileName)) {
            return null;
        }
        FileUploadController.UploadResult result = FileUploadController.generatePublicURL(file.contentVersionId);
        return result.distributionPublicUrl;
    }
  
    
    private static String uploadPic(String contentVersionId) {
           FileUploadController.UploadResult result = FileUploadController.generatePublicURL(contentVersionId);
            return result.contentDownloadUrl;
    }
    
    @AuraEnabled
    public static ResponseWrapper uploadProfilePic(String contentVersionId, String userId) {
        try{
            
            Boolean isSelf = MosambiUtility.isSelf(userId);
            if(!isSelf) {
                return (new ResponseWrapper(null, false, 'You are not authorized to perform this action'));
            }
            String profileUrl = uploadPic(contentVersionId);
            List<Account> account = [SELECT Id, Organization_Profile_pic__c FROM Account WHERE User__c =: userId];
            if(account.isEmpty()) {
                return (new ResponseWrapper(null, false, 'Invalid Organization'));
            }
            
            account[0].Organization_Profile_pic__c = profileUrl;
            if(!String.isBlank(profileUrl)) {
                ProfileDetailsController.uploadProfilePic(contentVersionId, userId);
            }
            update account;
            
            return (new ResponseWrapper(profileUrl, true, ''));
        } catch (Exception e) {
            IntegrationLogs.logIntegration('OrganizationController.uploadProfilePic', e.getMessage() + ' ' + e.getStackTraceString() + ' ' + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper uploadCoverPhoto(String contentVersionId, String fileName, String userId) {
        try{
            String coverUrl = uploadPic(contentVersionId);
            List<Account> account = [SELECT Id, Organization_Cover_Pic__c FROM Account WHERE User__c =: userId];
            if(account.isEmpty()) {
                return (new ResponseWrapper(null, false, 'Invalid Organization'));
            }
            account[0].Organization_Cover_Pic__c = coverUrl;
            if(!String.isBlank(coverUrl)) {
                ProfileDetailsController.updateBannerPhotoUrl(contentVersionId, userId);
            }
            update account;

            return (new ResponseWrapper(coverUrl, true, ''));
        }catch (Exception e) {
            IntegrationLogs.logIntegration('OrganizationController.uploadCoverPhoto', e.getMessage() + ' ' + e.getStackTraceString() + ' ' + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getOrgPicklists() {
        Map<String, List<String>> result = new Map<String, List<String>>();
        
        result.put(
            'domain',
        getPicklistValues(Account.Domain_3__c)
            );
        result.put(
            'stageOfStartup',
        getPicklistValues(Account.Stage_of_Startup__c)
            );
        result.put(
            'stageOfProduct',
        getPicklistValues(Account.Stage_of_Product__c)
            );
        result.put(
            'customerType',
        getPicklistValues(Account.Customer_Type__c)
            );
        result.put(
            'targetMarket',
        getPicklistValues(Account.Target_Market__c)
            );
        
        return (new ResponseWrapper(result, true, ''));
    }
    
    private static List<String> getPicklistValues(Schema.SObjectField field) {
        List<String> values = new List<String>();
        Schema.DescribeFieldResult dfr = field.getDescribe();
        
        for (Schema.PicklistEntry ple : dfr.getPicklistValues()) {
            if (ple.isActive()) {
                values.add(ple.getLabel());
            }
        }
        return values;
    }
    
    public class OrganizationCreateWrapper {
        @AuraEnabled public String startupName;
        @AuraEnabled public String aboutUs;
        @AuraEnabled public String domain;
        @AuraEnabled public String website;
        @AuraEnabled public String description;
        @AuraEnabled public String socialLinks;
        @AuraEnabled public String problemStatement;
        @AuraEnabled public String proposedSolution;
        @AuraEnabled public String uniqueValue;
        @AuraEnabled public String mission;
        @AuraEnabled public String vision;
        @AuraEnabled public String stageStartup;
        @AuraEnabled public String stageProduct;
        @AuraEnabled public String customerType;
        @AuraEnabled public String primaryUsers;
        @AuraEnabled public String revenueGenerating;
        @AuraEnabled public String oneLiner;
    }
    
    public class OrganizationDetailWrapper {
        @AuraEnabled public Id id {get; set;}
        @AuraEnabled public String email {get; set;}
        @AuraEnabled public String name {get; set;}
        @AuraEnabled public String website {get; set;}
        @AuraEnabled public String industry {get; set;}
        @AuraEnabled public String aboutUs {get; set;}
        @AuraEnabled public String city {get; set;}
        @AuraEnabled public String state {get; set;}
        @AuraEnabled public String country {get; set;}
        @AuraEnabled public String profilePic { get; set; }
        @AuraEnabled public String coverPhoto { get; set; }
        @AuraEnabled public Boolean permittedUser{ get; set; }
        @AuraEnabled public Boolean isInvestor{ get; set; }
        @AuraEnabled public Boolean isStartup{ get; set; }
        @AuraEnabled public Boolean isServiceProvider{ get; set; }
        @AuraEnabled public Boolean isGovernmentAgency{ get; set; }
        @AuraEnabled public Boolean isESO{ get; set; }
        @AuraEnabled public Boolean isFoundation{ get; set; }
        @AuraEnabled public Boolean isCorporate{ get; set; }
        @AuraEnabled public String street { get; set; }
        @AuraEnabled public Boolean isSelf {get; set;}
        @AuraEnabled public Boolean isFollower {get; set;}
        @AuraEnabled public Boolean isFollowing {get; set;}
        @AuraEnabled public String postalCode { get; set; }
        @AuraEnabled public Boolean isApproved;
        
        @AuraEnabled public Map<String, Boolean> types;
        
        
        public OrganizationDetailWrapper(Account acc , Map<String, Boolean> types, Boolean isSelf,  Boolean isFollowing, Boolean isFollower, Boolean isApproved, User u, Boolean permittedUser) {
            this.id = acc.Id;
            this.name = acc.Name;
            this.email = u.email;
            this.website = acc.Website;
            this.industry = acc.Industry;
            this.aboutUs = acc.About_Us__c;
            this.street = acc.BillingStreet;
            this.postalCode = acc.BillingPostalCode;
            this.city = acc.BillingCity;
            this.state = acc.BillingState;
            this.country = acc.BillingCountry;
            this.profilePic = u.FullPhotoUrl;
            this.coverPhoto = u.Banner_image__c ;
            this.isInvestor = types.get('Investor');
            this.isStartup = types.get('Startup');
            this.isServiceProvider = types.get('Service Providers');
            this.isGovernmentAgency = types.get('Government Agency');
            this.isESO = types.get('ESO');
            this.isFoundation = types.get('Foundation');
            this.isCorporate = types.get('Corporate');
            this.types = types;
            this.isSelf = isSelf;
            this.isFollower = isFollower;
            this.isFollowing = isFollowing;
            this.isApproved = isApproved;
            this.permittedUser = permittedUser;
            
        }
    }
    
    public class OrgBasic {
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String executiveSummaryFileName { get; set; }
        @AuraEnabled public String poicyDocumentsName { get; set; }
        @AuraEnabled public List<String> domain { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public String otherDomain { get; set; }  
        @AuraEnabled public String problemStatement { get; set; }
        @AuraEnabled public String proposedSolution { get; set; }
        @AuraEnabled public String mission { get; set; }
        @AuraEnabled public String vision { get; set; }
       @AuraEnabled public String ipCertificateName { get; set; }
       @AuraEnabled public String pitchDeckName { get; set; }
       @AuraEnabled public String businessPlanName { get; set; }
        @AuraEnabled public String uvp { get; set; }
        @AuraEnabled public String stageOfStartup { get; set; }
        @AuraEnabled public String stageOfProduct { get; set; }
        @AuraEnabled public List<String> customerType { get; set; }
        @AuraEnabled public String targetMarket { get; set; }
        @AuraEnabled public String primaryUsers { get; set; }
        @AuraEnabled public Boolean revenueGenerating { get; set; }
        @AuraEnabled public Boolean hasIP { get; set; }
        @AuraEnabled public String ipCertificate { get; set; }
       
        @AuraEnabled public String pitchDeck { get; set; }
 
        @AuraEnabled public String businessPlan { get; set; }
        @AuraEnabled public String oneLinerPitch { get; set; }
        @AuraEnabled public String socialMedia { get; set; }
        @AuraEnabled public String referral { get; set; }
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public Date yearOfIncorporation { get; set; }
        @AuraEnabled public String companyEmail { get; set; }
        @AuraEnabled public List<String> sdg { get; set; }
        @AuraEnabled public String officeCountry { get; set; }
        @AuraEnabled public String officeState { get; set; }
        @AuraEnabled public String officeCity { get; set; }
        @AuraEnabled public String officeStreet { get; set; }
        @AuraEnabled public String officePinCode { get; set; }
        @AuraEnabled public List<String> countries { get; set; }
        @AuraEnabled public List<String> activities { get; set; }
        @AuraEnabled public String otherActivities { get;set;}
        @AuraEnabled public String ministry { get; set; }
        @AuraEnabled public List<String> industryFocus { get; set; }
        @AuraEnabled public String otherIndustryFocus { get; set; }
        @AuraEnabled public String teamSize { get; set; }
        @AuraEnabled public String feeStructure { get; set; }
        @AuraEnabled public Decimal fee { get; set; }
        @AuraEnabled public String serviceOffering { get; set; }
        @AuraEnabled public String communicationMode { get; set; }
        @AuraEnabled public String responseTime { get; set; }
        @AuraEnabled public String projectPeriod { get; set; }
        @AuraEnabled public String targetBeneficiaries { get; set; }
        @AuraEnabled public String accreditedStatus { get; set; }
        @AuraEnabled public Boolean tangibleNetWork { get; set; }
        @AuraEnabled public Boolean investingEarlyStage { get; set; }
        @AuraEnabled public Boolean serialEntrepreneur { get; set; }
        @AuraEnabled public Boolean seniorManagementRoles { get; set; }
        @AuraEnabled public String licenseToOperate { get; set; }
        @AuraEnabled public String companyStructure { get; set; }
        @AuraEnabled public String gstNumber { get; set; }
        @AuraEnabled public String confidentialityAgreement { get; set; }
        @AuraEnabled public String confidentialityAgreementFileName { get; set; }
        
        @AuraEnabled public String executiveSummary { get; set; } 
        @AuraEnabled public String poicyDocuments { get; set; }
        @AuraEnabled public String caseStudies { get; set; }
        @AuraEnabled public String caseStudiesFileName { get; set; } 
        @AuraEnabled public String licenses { get; set; }
        @AuraEnabled public String licensesName { get; set; }
        @AuraEnabled public String brochure { get; set; }
        @AuraEnabled public String brochureName { get; set; }
        @AuraEnabled public Decimal jobSuccessRate { get; set; }
        @AuraEnabled public Boolean isApproved;
        
        // Constructor to map Account record to wrapper
        public OrgBasic(Account acc, Decimal jobSuccessRate,List<String> countries, Boolean isApproved) {
            this.id = acc.Id;
            this.name = acc.Name;
            this.domain = acc.Domain_3__c != null ? acc.Domain_3__c.split(';')
                : new List<String>();
                this.otherDomain = acc.Other_Domain__c != null ? acc.Other_Domain__c : ''; 

            this.description = acc.Description != null ? acc.Description : '';
            this.problemStatement = acc.Problem_Statement__c != null ? acc.Problem_Statement__c : '';
            this.proposedSolution = acc.Proposed_Solution__c != null ? acc.Proposed_Solution__c : '';
            this.mission = acc.Mission__c != null ? acc.Mission__c : '';
            this.vision = acc.Vision__c != null ? acc.Vision__c : '';
            this.uvp = acc.Unique_Value_Proposition__c != null ? acc.Unique_Value_Proposition__c : '';
            this.oneLinerPitch = acc.One_liner_pitch_Elevator_pitch__c != null ? acc.One_liner_pitch_Elevator_pitch__c : '';
            
            /* ===== STAGE & MARKET ===== */
            this.stageOfStartup = acc.Stage_of_Startup__c != null ? acc.Stage_of_Startup__c : '';
            this.stageOfProduct = acc.Stage_of_Product__c != null ? acc.Stage_of_Product__c : '';
            this.customerType = acc.Customer_Type__c != null ? acc.Customer_Type__c.split(';') : new List<String>();
            this.primaryUsers = acc.Primary_users_customers__c != null ? acc.Primary_users_customers__c : '';
            this.targetMarket = acc.Target_Market__c != null ? acc.Target_Market__c : '';
            
            /* ===== BUSINESS INFO ===== */
            this.revenueGenerating = acc.Are_you_revenue_generating__c != null ? acc.Are_you_revenue_generating__c : FALSE;
            this.hasIP = acc.Have_you_applied_for_any_IP__c != null ? acc.Have_you_applied_for_any_IP__c : FALSE;
            this.yearOfIncorporation = acc.Year_of_incorporation__c != null ? acc.Year_of_incorporation__c : null;
            this.companyEmail = acc.Company_Email_ID__c != null ? acc.Company_Email_ID__c : '';
            this.referral = acc.Referral__c != null ? acc.Referral__c : '';
            this.feeStructure = acc.Fee_Structure__c != null ? acc.Fee_Structure__c : '';
            this.fee = acc.Fee__c != null ? acc.Fee__c : 0;
            this.serviceOffering = acc.Service_Offering__c != null ? acc.Service_Offering__c : '';
            this.communicationMode = acc.Mode_Of_Communication__c != null ? acc.Mode_Of_Communication__c : '';
            this.ministry = acc.Under_which_ministry__c != null ? acc.Under_which_ministry__c : '';
            this.teamSize = acc.Team_Size__c !=null ? acc.Team_Size__c : '';
            
            /* ===== MULTI-SELECT PICKLISTS ===== */
            this.sdg = acc.SDG_Alignment__c != null
                ? acc.SDG_Alignment__c.split(';')
                : new List<String>();
            
            this.activities = String.isBlank(acc.Type_of_Activitites__c)
            ? new List<String>()
            : new List<String>(acc.Type_of_Activitites__c.split(';'));
            this.otherActivities = acc.Other_Activities__c != null ? acc.Other_Activities__c : '';
            if (!String.isBlank(acc.Other_Activities__c)) {
                for (String str : acc.Other_Activities__c.split(',')) { 
                    String trimmed = str.trim();
                    if (!String.isBlank(trimmed) && !this.activities.contains(trimmed)) {
                        this.activities.add(trimmed);
                    }
                }
            }

            this.industryFocus = String.isBlank(acc.Industry_Focus__c)
            ? new List<String>()
            : new List<String>(acc.Industry_Focus__c.split(';'));
            this.otherIndustryFocus = acc.Other_industry_focus__c != null ? acc.Other_industry_focus__c : '';
            if (!String.isBlank(acc.Other_industry_focus__c)) {
                for (String str : acc.Other_industry_focus__c.split(',')) {
                    String trimmed = str.trim();
                    if (!String.isBlank(trimmed) && !this.industryFocus.contains(trimmed)) {
                        this.industryFocus.add(trimmed);
                    }
                }
            }
            
            /* ===== ADDRESS ===== */
            this.officeCountry = acc.BillingCountry != null ? acc.BillingCountry : '';
            this.officeState = acc.BillingState != null ? acc.BillingState : '';
            this.officeCity = acc.BillingCity != null ? acc.BillingCity : '';
            this.officeStreet = acc.BillingStreet != null ? acc.BillingStreet : '';
            this.officePinCode = acc.BillingPostalCode != null ? acc.BillingPostalCode : '';
            
            /* ===== FILE FIELDS ===== */
            this.ipCertificate = acc.If_yes_Upload_IP_certificate__c != null ? acc.If_yes_Upload_IP_certificate__c : '';
            this.ipCertificateName = acc.If_yes_Upload_IP_certificate__c != null ? acc.If_yes_Upload_IP_certificate__c : '';
            this.ipCertificateName = acc.Upload_Ip_Certificate_File_Name__c != null ? acc.Upload_Ip_Certificate_File_Name__c : '';
            
            this.pitchDeck = acc.Company_Pitch_Deck__c != null ? acc.Company_Pitch_Deck__c : '';
            this.pitchDeckName = acc.Company_Pitch_Deck_File_Name__c != null ? acc.Company_Pitch_Deck_File_Name__c : '';
            
            this.businessPlan = acc.Business_Plan_Doc__c != null ? acc.Business_Plan_Doc__c : '';
            this.businessPlanName = acc.Business_Plan_Doc_File_Name__c != null ? acc.Business_Plan_Doc_File_Name__c : '';
            
            this.executiveSummary = acc.Executive_Summary__c != null ? acc.Executive_Summary__c : '';
            this.executiveSummaryFileName = acc.Executive_Summary_File_Name__c != null ? acc.Executive_Summary_File_Name__c : '';
            this.caseStudies = acc.Investment_Case_Studies__c != null ? acc.Investment_Case_Studies__c : '';
            this.caseStudiesFileName = acc.Investment_Case_Studies_File_Name__c != null ? acc.Investment_Case_Studies_File_Name__c : '';
            this.poicyDocuments = acc.Poicy_document_link__c != null ? acc.Poicy_document_link__c : '';
            this.poicyDocumentsName = acc.Poicy_documents_Name__c != null ? acc.Poicy_documents_Name__c : '';
            this.brochure = acc.Brochure__c != null ? acc.Brochure__c : '';
            this.brochureName = acc.Brochure_Name__c != null ? acc.Brochure_Name__c : '';
            this.licenses = acc.Licenses__c != null ? acc.Licenses__c : '';
            this.licensesName = acc.Licenses_Name__c != null ? acc.Licenses_Name__c : '';
            this.socialMedia = acc.Social_Media_links__c != null ? acc.Social_Media_links__c : '';
            this.responseTime = acc.Average_Response_Time__c != null ? acc.Average_Response_Time__c : '';
            this.projectPeriod = acc.Average_Project_Period__c != null ? acc.Average_Project_Period__c : '';
            this.targetBeneficiaries = acc.Target_Beneficiaries__c != null ? acc.Target_Beneficiaries__c : '';
            this.jobSuccessRate = jobSuccessRate;
            this.licenseToOperate = acc.Licenses_to_Operate__c != null ? acc.Licenses_to_Operate__c : '';
            this.gstNumber = acc.GST_number__c != null ? acc.GST_number__c : '';
            this.companyStructure = acc.Company_Structure__c != null ? acc.Company_Structure__c : '';
            this.confidentialityAgreement = acc.Standard_Confidentiality_Agreement__c != null ? acc.Standard_Confidentiality_Agreement__c : '';
            this.confidentialityAgreementFileName = acc.Standard_Confidentiality_Agreement_Name__c != null ? acc.Standard_Confidentiality_Agreement_Name__c : '';
            
            this.countries = countries;
            this.isApproved = isApproved;
            this.accreditedStatus = acc.Accredited_Status__c != null ? acc.Accredited_Status__c : '';
            this.tangibleNetWork = acc.Net_worth_more_than_2_Cr__c != null ? acc.Net_worth_more_than_2_Cr__c : false;
            this.investingEarlyStage = acc.Early_Stage_Investing_Exp__c != null ? acc.Early_Stage_Investing_Exp__c : false;
            this.serialEntrepreneur = acc.Serial_Entrepreneur__c != null ? acc.Serial_Entrepreneur__c : false;
            this.seniorManagementRoles = acc.X_Plus_Years_Sr_Management__c != null ? acc.X_Plus_Years_Sr_Management__c : false;
        }
        
    }
    
    public class FileWrapper {
        @AuraEnabled public String fileName { get; set; }
        @AuraEnabled public String contentVersionId { get; set; }
       
        public FileWrapper() {}
       
        public FileWrapper(String fileName, String contentVersionId) {
            this.fileName = fileName;
            this.contentVersionId = String.isNotBlank(contentVersionId) ? contentVersionId : null;
        }
    }
    
    public class AddressWrapper {
        @AuraEnabled public String country { get; set; }
        @AuraEnabled public String state { get; set; }
        @AuraEnabled public String city { get; set; }
        @AuraEnabled public String street { get; set; }
        @AuraEnabled public String pincode { get; set; }
        AddressWrapper(AddressWrapper location) {
            this.country = location.country;
            this.state = location.state;
            this.city = location.city;
            this.street = location.street;
            this.pincode = location.pincode;
        }
    }
    
    public class OrgBasicUpdateWrapper {
        
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public List<String> domain { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public String problemStatement { get; set; }
        @AuraEnabled public String proposedSolution { get; set; }
        @AuraEnabled public String mission { get; set; }
        @AuraEnabled public String vision { get; set; }
        @AuraEnabled public String uvp { get; set; }
        @AuraEnabled public String otherDomain { get; set; }  
        
        @AuraEnabled public String stageOfStartup { get; set; }
        @AuraEnabled public String stageOfProduct { get; set; }
        @AuraEnabled public List<String> customerType { get; set; }
        
        @AuraEnabled public String primaryUsers { get; set; }
        @AuraEnabled public Boolean revenueGenerating { get; set; }
        @AuraEnabled public Boolean hasIP { get; set; }
        
        @AuraEnabled public String oneLinerPitch { get; set; }
        @AuraEnabled public String socialMedia { get; set; }
        @AuraEnabled public String referral { get; set; }
        @AuraEnabled public String targetMarket { get; set; }
        @AuraEnabled public String yearOfIncorporation { get; set; }
        @AuraEnabled public String companyEmail { get; set; }
        @AuraEnabled public List<String> sdg { get; set; }
        @AuraEnabled public String officeCountry { get; set; }
        @AuraEnabled public String officeState { get; set; }
        @AuraEnabled public String officeCity { get; set; }
        @AuraEnabled public String officeStreet { get; set; }
        @AuraEnabled public String officePinCode { get; set; }
        @AuraEnabled public List<String> countries { get; set; }
        @AuraEnabled public List<String> activities { get; set; }
        @AuraEnabled public String otherActivities { get;set;}
        @AuraEnabled public String ministry { get; set; }
        @AuraEnabled public List<String> industryFocus { get; set; }
        @AuraEnabled public String otherIndustryFocus { get; set; } 

        @AuraEnabled public String teamSize { get; set; }
        @AuraEnabled public String feeStructure { get; set; }
        @AuraEnabled public Decimal fee { get; set; }
        @AuraEnabled public String serviceOffering { get; set; }
        @AuraEnabled public String communicationMode { get; set; }
        @AuraEnabled public String responseTime { get; set; }
        @AuraEnabled public String projectPeriod { get; set; }
        @AuraEnabled public String targetBeneficiaries { get; set; }
        @AuraEnabled public String accreditedStatus { get; set; }
        @AuraEnabled public String licenseToOperate { get; set; }
        @AuraEnabled public String companyStructure { get; set; }
        @AuraEnabled public String gstNumber { get; set; }
        @AuraEnabled public Boolean tangibleNetWork { get; set; }
        @AuraEnabled public Boolean investingEarlyStage { get; set; }
        @AuraEnabled public Boolean serialEntrepreneur { get; set; }
        @AuraEnabled public Boolean seniorManagementRoles { get; set; }
        
        
        // File wrappers
        @AuraEnabled public FileWrapper ipCertificate { get; set; }
        @AuraEnabled public FileWrapper pitchDeck { get; set; }
        @AuraEnabled public FileWrapper businessPlan { get; set; }
        @AuraEnabled public FileWrapper executiveSummary { get; set; }
        @AuraEnabled public FileWrapper poicyDocuments { get; set; }
        @AuraEnabled public FileWrapper caseStudies { get; set; }
        @AuraEnabled public FileWrapper licenses { get; set; }
        @AuraEnabled public FileWrapper brochure { get; set; }
        @AuraEnabled public FileWrapper confidentialityAgreement { get; set; }
    }

    public class ResponseWrapper {
        @AuraEnabled public Object data {get; set;}
        @AuraEnabled public Boolean success {get; set;}
        @AuraEnabled public String message {get; set;}
        
        ResponseWrapper( Object data, Boolean success, String message) {
            this.data = data;
            this.success = success;
            this.message = message;
        }
    }
    
}