public with sharing class UserBasicController {
    
    private static final String SITE_NAME = 'Mosambi';
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getUserBasic(String userId) {

        try{
            if (String.isBlank(userId)) return null;
        
            Boolean isSelf = MosambiUtility.isSelf(userId);
            
            Map<String, Boolean> roles = resolveUserRoles(userId);
            
            List<User_Basic__c> records = [
                SELECT Id, Name, Account__c, Account__r.User__c, Account__r.Name,
                    Approval_Status__c, Designation__c, Working_Type__c,
                    Currently_working_here__c, StartDate__c, EndDate__c,
                    Workplace_Location__City__s,
                    Workplace_Location__StateCode__s,
                    Workplace_Location__CountryCode__s,
                    Workplace_Location__Street__s, Workplace_Location__PostalCode__s,
                    Job_Decription__c, Education_Details__c, Skills__c,Other_Skills__c,
                    Domain__c, Social_Media_Link__c, How_to_reach__c,
                    Preferred_Contact_Mode__c, Expected_Response_time__c,
                    Comfortable_with_stakeholders__c, Referral__c,
                    Application_of_investment__c, Pitch_Deck_Format__c,
                    Application_of_Investment_File_Name__c, Pitch_Deck_Format_File_Name__c,
                    Business_Model__c, One_Liner_Pitch__c, PreferredContactLink__c
                FROM User_Basic__c
                WHERE User__c = :userId
                LIMIT 1
            ];
            
            if (records.isEmpty()) {
                return (new ResponseWrapper(null, false, 'User Basic not found. It seem\'s  an issue has been occured during registration. Please contact the Support Team.'));
            }
            
            List<Site> site = [SELECT Id FROM Site WHERE Name = :SITE_NAME];
            if(site.isEmpty()) {
                return (new ResponseWrapper(null, false, 'Site not found'));
            }
            List<SiteDetail> siteDetail = [SELECT SecureUrl FROM SiteDetail  WHERE DurableId =: site[0].Id];
            if(siteDetail.isEmpty()) {
                return (new ResponseWrapper(null, false, 'Site not found'));
            }
            String orgUrl;
            if(records[0].Account__r.Name== 'Individual Account' || records[0].Account__c == null){
                orgUrl = '';
            } else {
                orgUrl = siteDetail[0].SecureUrl + '/s/profile/' + records[0].Account__r.User__c;
            }
            return (new ResponseWrapper(new UserBasicWrapper(records[0], roles, orgUrl, isSelf), true, ''));
        } catch(Exception e) {
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    
    @AuraEnabled
    public static ResponseWrapper saveOrUpdateUserBasic(String userId, UserFormWrapper formData) {
        try {
            if (String.isBlank(userId)) {
                return (new ResponseWrapper(null, false, 'Invalid user'));
            }
            
            Boolean isSelf = MosambiUtility.isSelf(userId);
            if(!isSelf) {
                return (new ResponseWrapper(null, false, 'You are not authorized to perform this action'));
            }
            
            List<User_Basic__c> existing = [
            SELECT Id, Account__r.Name, Account__c FROM User_Basic__c WHERE User__c = :userId LIMIT 1
        ];
            
            if(existing.size() == 0) {
                return (new ResponseWrapper(null, false, 'Invalid user'));
            }
            
            Map<String, Boolean> roles = resolveUserRoles(userId);
            Boolean isIndividual = existing[0].Account__r.Name == 'Individual Account';
            ResponseWrapper isValid = validateRequiredFields(formData, roles, isIndividual);
            if(!isValid.success) {
                return new ResponseWrapper(null, false, isValid.message);
            }
            
            User_Basic__c record;
            
            if (existing.isEmpty()) {
                record = new User_Basic__c(User__c = userId);
            } else {
                record = existing[0];
            }
            
            populateFields(record, formData);
            handleFileUploads(record, formData);
            
            upsert record;
            
            // Sync designation to active Member records
            if (String.isNotBlank(formData.designation)) {
            List<Member__c> activeMembers = [
                SELECT Id, memberType__c
                FROM Member__c
                WHERE User__c = :userId
                AND isCurrentMember__c = true
            ];

            if (!activeMembers.isEmpty()) {
                for (Member__c m : activeMembers) {
                    m.memberType__c = formData.designation;
                    m.Designation__c = formData.designation;
                }
                update activeMembers;
            }
        } 

        return new ResponseWrapper(record.Id, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('UserBasicController.getDomain', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getSkills(){
        try {
            List<String> skills = MosambiUtility.getPicklistValues('User_Basic__c', 'Skills__c');
            return (new ResponseWrapper(skills, true, ''));
        } catch (Exception e) {
            IntegrationLogs.logIntegration('UserBasicController.Skills', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getWorkType(){
        try {
            List<String> workType = MosambiUtility.getPicklistValues('User_Basic__c', 'Working_Type__c');
            return (new ResponseWrapper(workType, true, ''));
        } catch (Exception e) {
            IntegrationLogs.logIntegration('UserBasicController.getWorkType', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    } 
    @AuraEnabled 
    public static ResponseWrapper getDomain(){
        try {
            List<String> domain = MosambiUtility.getPicklistValues('User_Basic__c', 'Domain__c');
            return (new ResponseWrapper(domain, true, ''));
        } catch (Exception e) {
            IntegrationLogs.logIntegration('UserBasicController.getDomain', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    } 
    @AuraEnabled
    public static ResponseWrapper getCountryPick(){
        try {
            List<String> countries = MosambiUtility.getPicklistValues('User_Basic__c', 'Workplace_Location__CountryCode__s');
            return (new ResponseWrapper(countries, true, ''));
        } catch (Exception e) {
            IntegrationLogs.logIntegration('UserBasicController.getCountryPick', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    private static ResponseWrapper validateRequiredFields(
        UserFormWrapper formData,
    Map<String, Boolean> roles,
    Boolean isIndividual
    ) {
        List<String> missing = new List<String>();
        
        if (formData.skills == null || formData.skills.size() == 0)
            missing.add('Skills');

        if (!missing.isEmpty()) {
            return new ResponseWrapper(null, false, 'Please fill required fields ' + String.join(missing, ', '));
        }
        return new ResponseWrapper(null, true, '');
    }
    
    private static void populateFields(User_Basic__c rec, UserFormWrapper f) {
        
        rec.Domain__c = f.domains != null && f.domains.size() > 0 ? String.join(f.domains, ';'): null;
        rec.Job_Decription__c      = f.jobDescription;
        rec.Designation__c         = f.designation;
        rec.Currently_working_here__c = f.currentlyWorking;
        rec.Skills__c              = f.skills != null && f.skills.size() > 0? String.join(f.skills, ';'): null;
        rec.Other_Skills__c = f.otherSkills;
        rec.Working_Type__c              = f.workingType;
        rec.StartDate__c           = parseDate(f.startDate);
        rec.EndDate__c             = parseDate(f.endDate);
        rec.Education_Details__c   = f.educationDetails;
        rec.Social_Media_Link__c   = f.socialMedia;
        rec.How_to_reach__c        = f.howToReach;
        rec.Preferred_Contact_Mode__c = f.preferredContactMode;
        rec.Expected_Response_time__c = f.responseTime;
        rec.Comfortable_with_stakeholders__c = f.stakeholderContact;
        rec.Referral__c            = f.referral;
        rec.Business_Model__c      = f.businessModelPitch;
        rec.One_Liner_Pitch__c     = f.oneLinePitch;
        rec.PreferredContactLink__c = f.preferredContactLink;
        rec.Workplace_Location__City__s = f.workplaceCity;
        rec.Workplace_Location__StateCode__s = f.workplaceState;
        rec.Workplace_Location__CountryCode__s = f.workplaceCountry;
        rec.Workplace_Location__Street__s = f.workplaceStreet;
        rec.Workplace_Location__PostalCode__s = f.workplacePostalCode;
    }
    
    
    private static void handleFileUploads(User_Basic__c rec, UserFormWrapper f) {
        if (!isEmptyFile(f.pitchDeckFormat)) {
            rec.Pitch_Deck_Format__c = uploadFile(f.pitchDeckFormat);
            rec.Pitch_Deck_Format_File_Name__c = f.pitchDeckFormat.fileName;
        }
        if (!isEmptyFile(f.investmentAppLink)) {
            rec.Application_of_investment__c =uploadFile(f.investmentAppLink);
            rec.Application_of_Investment_File_Name__c = f.investmentAppLink.fileName;
        }
    }
    
    
    private static String uploadFile(
        UserFileWrapper file
    ) {
        FileUploadController.UploadResult result = FileUploadController.generatePublicURL(file.contentVersionId);
        return result.success ? result.distributionPublicUrl : null;
    }
    
    private static Boolean isEmptyFile(UserFileWrapper f) {
        return f == null ||
            String.isBlank(f.fileName) ||
            String.isBlank(f.contentVersionId);
    }
    
    private static Date parseDate(String val) {
        return String.isBlank(val) ? null : Date.valueOf(val);
    }
    
    private static Map<String, Boolean> resolveUserRoles(String userId) {
        Map<String, Boolean> roles = new Map<String, Boolean>();
        
        for (String r :
        MosambiUtility.getPicklistValues('Role__c', 'Community_Identity__c')) {
            roles.put(r, false);
        }
        
        for (Role__c r :
        [SELECT Community_Identity__c,Investor_Verification_Status__c  FROM Role__c WHERE User__c = :userId]) {
            if (r.Community_Identity__c == 'Investor') {
            if (r.Investor_Verification_Status__c == 'Approved') {
                roles.put('Investor', true);
            }
            // else leave it false — fields stay hidden
        } else {
            roles.put(r.Community_Identity__c, true);
        }
        }
        
        return roles;
    }
    
    public class UserBasicWrapper {
        
        // --- Basic Info
        @AuraEnabled public String contactName;
        @AuraEnabled public String currentCompany;
        @AuraEnabled public String designation;
        @AuraEnabled public Boolean currentlyWorking;
        @AuraEnabled public String workingType;
        @AuraEnabled public List<String> domains;
        @AuraEnabled public String jobDescription;
        @AuraEnabled public String educationDetails;
        @AuraEnabled public String preferredContactLink;
        @AuraEnabled public String startDate;
        @AuraEnabled public String endDate;
        @AuraEnabled public List<String> skills;
        @AuraEnabled public String otherSkills;
        
        // --- Contact Info
        @AuraEnabled public Boolean hasSocial;
        @AuraEnabled public String socialMedia;
        @AuraEnabled public String howToReach;
        @AuraEnabled public String preferredContactMode;
        @AuraEnabled public String responseTime;
        @AuraEnabled public Boolean stakeholderContact;
        
        // --- Investor Info
        @AuraEnabled public String investmentAppLink;
        @AuraEnabled public String pitchDeckFormat;
        @AuraEnabled public String pitchDeckFormatFileName;
        @AuraEnabled public String investmentAppLinkFileName;
        @AuraEnabled public String businessModelPitch;
        @AuraEnabled public String oneLinePitch;
        
        // --- Workplace Location
        @AuraEnabled public String workplaceCity;
        @AuraEnabled public String workplaceState;
        @AuraEnabled public String workplaceCountry;
        @AuraEnabled public String workplaceStreet;
        @AuraEnabled public String workplacePostalCode;
        
        // --- Misc
        @AuraEnabled public String referral;
        @AuraEnabled public String orgUrl;
        
        // --- Roles
        @AuraEnabled public Boolean isSelf;
        @AuraEnabled public Boolean isInvestor;
        @AuraEnabled public Boolean isStartup;
        @AuraEnabled public Boolean isServiceProvider;
        @AuraEnabled public Boolean isGovernmentAgency;
        @AuraEnabled public Boolean isESO;
        @AuraEnabled public Boolean isFoundation;
        @AuraEnabled public Boolean isCorporate;
        @AuraEnabled public Boolean isApproved;
        @AuraEnabled public Boolean isIndividual;
        
        public UserBasicWrapper(User_Basic__c ub, Map<String, Boolean> roles, String orgUrl, Boolean isSelf) {
            
            this.orgUrl = orgUrl;
            this.isSelf = isSelf;
            this.isApproved = ub.Approval_Status__c == 'Approved';
            
            // --- Roles
            this.isInvestor         = roles != null && roles.containsKey('Investor')
                ? roles.get('Investor') : false;
            this.isStartup          = roles != null && roles.containsKey('Startup')
                ? roles.get('Startup') : false;
            this.isIndividual          = roles != null && roles.containsKey('Individuals')
                ? roles.get('Individuals') : false;
            this.isServiceProvider  = roles != null && roles.containsKey('Service Providers')
                ? roles.get('Service Providers') : false;
            this.isGovernmentAgency = roles != null && roles.containsKey('Government Agency')
                ? roles.get('Government Agency') : false;
            this.isESO              = roles != null && roles.containsKey('ESO')
                ? roles.get('ESO') : false;
            this.isFoundation       = roles != null && roles.containsKey('Foundation')
                ? roles.get('Foundation') : false;
            this.isCorporate        = roles != null && roles.containsKey('Corporate')
                ? roles.get('Corporate') : false;
            
            // --- Basic Info
            this.contactName      = ub.Name != null ? ub.Name : '';
            this.currentCompany   = ub.Account__r != null && ub.Approval_Status__c == 'Approved'? ub.Account__r.Name : '';
            this.designation      = ub.Designation__c != null && ub.Approval_Status__c == 'Approved'? ub.Designation__c : '';
            this.currentlyWorking = ub.Currently_working_here__c != null && ub.Approval_Status__c == 'Approved'?ub.Currently_working_here__c : false;
            this.workingType      = ub.Working_Type__c;
            this.jobDescription   = ub.Job_Decription__c;
            this.educationDetails = ub.Education_Details__c;
            this.preferredContactLink = ub.PreferredContactLink__c;
            this.startDate = String.valueOf(ub.StartDate__c);
            this.endDate = String.valueOf(ub.EndDate__c);
            this.skills = String.isBlank(ub.Skills__c)
                ? new List<String>()
                : new List<String>(ub.Skills__c.split(';'));  
            this.otherSkills = ub.Other_Skills__c;
            if (!String.isBlank(ub.Other_Skills__c)) {
                for (String s : ub.Other_Skills__c.split(',')) {
                    String trimmed = s.trim();
                    if (!String.isBlank(trimmed) && !this.skills.contains(trimmed)) {
                        this.skills.add(trimmed);
                    }
                }
            }

            
            // --- Domain
            if (this.isInvestor || this.isStartup || this.isServiceProvider || this.isIndividual) {
                this.domains = String.isBlank(ub.Domain__c)
                    ? new List<String>()
                    : ub.Domain__c.split(';');
            }
            
            // --- Social Media
            if (this.isInvestor || this.isStartup || this.isServiceProvider
            || this.isGovernmentAgency || this.isESO || this.isFoundation) {
                
                this.hasSocial   = !String.isBlank(ub.Social_Media_Link__c);
                this.socialMedia = this.hasSocial ? ub.Social_Media_Link__c : '';
            }
            
            // --- How to Reach
            if (this.isInvestor || this.isCorporate
            || this.isGovernmentAgency || this.isESO || this.isFoundation) {
                
                this.howToReach = ub.How_to_reach__c;
            }
            
            // --- Contact Mode & Response Time
            if (this.isInvestor || this.isGovernmentAgency
            || this.isESO || this.isFoundation || this.isCorporate) {
                
                this.preferredContactMode = ub.Preferred_Contact_Mode__c;
                this.responseTime         = ub.Expected_Response_time__c;
            }
            
            // --- Investor Info
            if (this.isInvestor) {
                this.investmentAppLink  = ub.Application_of_investment__c;
                this.pitchDeckFormat    = ub.Pitch_Deck_Format__c;
                this.businessModelPitch = ub.Business_Model__c;
                this.pitchDeckFormatFileName    = ub.Pitch_Deck_Format_File_Name__c;
                this.investmentAppLinkFileName  = ub.Application_of_Investment_File_Name__c;
                this.oneLinePitch       = ub.One_Liner_Pitch__c;
            }
            
            this.workplaceCity    = ub.Workplace_Location__City__s;
            this.workplaceState   = ub.Workplace_Location__StateCode__s;
            this.workplaceCountry = ub.Workplace_Location__CountryCode__s;
            this.workplaceStreet = ub.Workplace_Location__Street__s;
            this.workplacePostalCode = ub.Workplace_Location__PostalCode__s;
            
            // --- Misc
            this.stakeholderContact = ub.Comfortable_with_stakeholders__c;
            this.referral           = ub.Referral__c;
        }
    }
    
    
    public class UserFileWrapper {
        @AuraEnabled public String fileName { get; set; }
        @AuraEnabled public String contentVersionId { get; set; }
        
        public UserFileWrapper() {}
        
        public UserFileWrapper(String fileName, String contentVersionId) {
            this.fileName = fileName;
            this.contentVersionId = String.isNotBlank(contentVersionId) ? contentVersionId : null;
        }
    }
    
    public class UserFormWrapper {
        @AuraEnabled public List<String> domains { get; set; }
        @AuraEnabled public String jobDescription { get; set; }
        @AuraEnabled public String designation { get; set; }
        @AuraEnabled public String workingType { get; set; }
        @AuraEnabled public Boolean currentlyWorking { get; set; }
        @AuraEnabled public List<String> skills { get; set; }
        @AuraEnabled public String otherSkills { get; set; }
        @AuraEnabled public String currentCompany { get; set; }
        @AuraEnabled public String startDate { get; set; }
        @AuraEnabled public String endDate { get; set; }
        @AuraEnabled public String educationDetails { get; set; }
        @AuraEnabled public String socialMedia { get; set; }
        @AuraEnabled public String preferredContactLink { get; set; }
        @AuraEnabled public Boolean stakeholderContact { get; set; }
        @AuraEnabled public String preferredContactMode { get; set; }
        @AuraEnabled public String responseTime { get; set; }
        @AuraEnabled public String howToReach { get; set; }
        @AuraEnabled public String referral { get; set; }
        @AuraEnabled public String businessModelPitch { get; set; }
        @AuraEnabled public String oneLinePitch { get; set; }
        @AuraEnabled public String workplaceCity { get; set; }
        @AuraEnabled public String workplaceState { get; set; }
        @AuraEnabled public String workplaceCountry { get; set; }
        @AuraEnabled public String workplaceStreet { get; set; }
        @AuraEnabled public String workplacePostalCode { get; set; }
        @AuraEnabled public UserFileWrapper pitchDeckFormat { get; set; }
        @AuraEnabled public UserFileWrapper investmentAppLink { get; set; }
        
    }

    public class ResponseWrapper {
        @AuraEnabled public Object data {get; set;}
        @AuraEnabled public List<String> getBusinessModel {get; set;}
        @AuraEnabled public Boolean success {get; set;}
        @AuraEnabled public String message {get; set;}
        
        ResponseWrapper( Object data, Boolean success, String message) {
            this.data = data;
            this.success = success;
            this.message = message;
        }
    }
}