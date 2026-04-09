public without sharing class LinkOrganizationController {
    
    // Constants for configuration
    private static final String SITE_NAME = 'Mosambi';
    private static final Integer SEARCH_LIMIT = 20;
    private static final Integer MIN_SEARCH_LENGTH = 2;
    
    /**
     * @description Search for Mosambi organization accounts
     * @param searchTerm The search term to filter accounts
     * @return List of AccountSearchWrapper results
     */
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper searchAccounts(String searchTerm) {
        try {
            if (String.isBlank(searchTerm) || searchTerm.length() < MIN_SEARCH_LENGTH) {
                return new ResponseWrapper(new List<AccountSearchWrapper>(), true, '');
            }
            String safeTerm = '%' + String.escapeSingleQuotes(searchTerm) + '%';
            List<Role__c> role = [SELECT Community_Identity__c FROM Role__c WHERE User__c =: UserInfo.getUserId() AND isPrimary__c = true];
            if(role.size() == 0) {
                return new ResponseWrapper(null, false, 'Please assign yourself a primary role first');
            }
            
            List<Account> accounts = [
            SELECT Id, Name, Description
            FROM Account
            WHERE Name LIKE :safeTerm
            AND IsMosambiOrg__c = true
            AND RecordType.Name =: role[0].Community_Identity__c
                ORDER BY Name
                LIMIT :SEARCH_LIMIT
                ];
            
            List<AccountSearchWrapper> results = new List<AccountSearchWrapper>();
            for (Account acc : accounts) {
                results.add(new AccountSearchWrapper(acc));
            }
            
            return new ResponseWrapper(results, true, '');
        } catch (Exception e) {
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    /**
     * @description Get available designation picklist values
     * @return List of designation values
     */
    @AuraEnabled
    public static ResponseWrapper getDesignation() {
        try {
            List<String> designation = MosambiUtility.getPicklistValues('Member__c', 'Designation__c');
             return new ResponseWrapper(designation, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationControllerOptimized.getDesignation', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    /**
     * @description Link a user to an existing organization
     * @param userId The user ID to link
     * @param accountId The account ID to link to
     */
    @AuraEnabled
    public static ResponseWrapper linkOrganization(String userId, String accountId, OrganizationWrapper wrap) {
        try {
            // Validate inputs
            if (String.isEmpty(userId) || String.isEmpty(accountId)) {
                return new ResponseWrapper(null, false, 'Invalid parameters provided');
            }
            
            
            // Verify user authorization
            if (!MosambiUtility.isSelf(userId)) {
                return new ResponseWrapper(null, false, 'You are not authorized to perform this action');
            }
            
            // Query all required data in optimized queries
            ResponseWrapper wrapper = getLinkOrganizationData(userId, accountId);
            if(!wrapper.success) {
                return new ResponseWrapper(null, false, wrapper.message);
            }
            LinkOrganizationData data = (LinkOrganizationData) wrapper.data;
            
            List<Role__c> role = [SELECT Id, Community_Identity__c FROM Role__c WHERE User__c =: userId AND isPrimary__c = true];
            if(role.isEmpty()) {
                return new ResponseWrapper(null, false, 'Please assign yourself a primary role first');
            }
            
            if(role[0].Community_Identity__c != data.account.RecordType.Name) {
                return new ResponseWrapper(null, false, 'You can only link to the organizations related to you primary role');
            }
            
            // Validate data
            ResponseWrapper isValid = validateLinkOrganizationData(data, userId);
            if(!isValid.success) {
                return new ResponseWrapper(null, false, isValid.message);
            }
            Boolean memberDelinked = DelinkExistingMember(data, userId, wrap.memberType, wrap.linkedin);
            
            if(!memberDelinked) {
                // Create team member
                Member__c teamMember = createTeamMember(userId, data, wrap.memberType, wrap.linkedin);
                
                insert teamMember;
            }

            return new ResponseWrapper(null, true, '');
            
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.linkOrganization', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getCountries(){
        try {
            List<String> countries = MosambiUtility.getCountryPick();
             return new ResponseWrapper(countries, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getCountries', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getStates(String country){
        try {
            List<String> states = MosambiUtility.getStatePick(country);
             return new ResponseWrapper(states, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getStates', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getIndustryFocus(){
        try {
            List<String> industries = MosambiUtility.getPicklistValues('Account', 'Industry_Focus__c');
             return new ResponseWrapper(industries, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getIndustryFocus', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getTeamSize(){
        try {
            List<String> teamSize = MosambiUtility.getPicklistValues('Account', 'Team_Size__c');
             return new ResponseWrapper(teamSize, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getTeamSize', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getFeeStructure(){
        try {
            List<String> feeStructure = MosambiUtility.getPicklistValues('Account', 'Fee_Structure__c');
             return new ResponseWrapper(feeStructure, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getFeeStructure', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getModeOfCommunication(){
        try {
            List<String> communication = MosambiUtility.getPicklistValues('Account', 'Mode_Of_Communication__c');
             return new ResponseWrapper(communication, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getModeOfCommunication', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    @AuraEnabled
    public static ResponseWrapper getStageOfStartup(){
        try {
            List<String> startUpStage = MosambiUtility.getPicklistValues('Account', 'Stage_of_Startup__c');
             return new ResponseWrapper(startUpStage, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getStageOfStartup', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getDomain(){
        try {
            List<String> domain3 = MosambiUtility.getPicklistValues('Account', 'Domain_3__c');
             return new ResponseWrapper(domain3, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getDomain', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getStageofProduct(){
        try {
            List<String> stageOfProduct = MosambiUtility.getPicklistValues('Account', 'Stage_of_Product__c');
             return new ResponseWrapper(stageOfProduct, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getStageofProduct', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getCustomerType(){
        try {
            List<String> customerType = MosambiUtility.getPicklistValues('Account', 'Customer_Type__c');
             return new ResponseWrapper(customerType, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getCustomerType', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getTargetMarket(){
        try {
            List<String> targetMarket = MosambiUtility.getPicklistValues('Account', 'Target_Market__c');
             return new ResponseWrapper(targetMarket, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getTargetMarket', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getTypeOfActiivty(){
        try {
            List<String> activities = MosambiUtility.getPicklistValues('Account', 'Type_of_Activitites__c');
            return new ResponseWrapper(activities, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getDomain', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server getTypeOfActiivty'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getSDGAlignment(){
        try {
            List<String> sdg = MosambiUtility.getPicklistValues('Account', 'SDG_Alignment__c');
             return new ResponseWrapper(sdg, true, '');
        }catch (Exception e) {
            IntegrationLogs.logIntegration('LinkOrganizationController.getSDGAlignment', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getMemberType(){
        try {
            List<String> memberType = MosambiUtility.getPicklistValues('Member__c', 'memberType__c');
            return new ResponseWrapper(memberType, true, '');
        }catch (Exception e) {
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    // ==================== PRIVATE HELPER METHODS ====================
    
    // Get all required data for linking organization in optimized queries
    private static ResponseWrapper getLinkOrganizationData(String userId, String accountId) {
        LinkOrganizationData data = new LinkOrganizationData();
        
        // Get Account with RecordType in one query
        List<Account> accounts = [
            SELECT Id, Name, RecordType.Name, RecordType.DeveloperName
            FROM Account 
            WHERE Id = :accountId 
            AND IsMosambiOrg__c = true
            LIMIT 1
        ];
        
        if (accounts.isEmpty()) {
            return new ResponseWrapper(null, false, 'Organization not found');
        }
        data.account = accounts[0];
        
        // Get User Basic info
        List<User_Basic__c> userBasics = [
            SELECT Id, Name, Designation__c 
            FROM User_Basic__c 
            WHERE User__c = :userId
            LIMIT 1
        ];
        
        if (userBasics.isEmpty()) {
            return new ResponseWrapper(null, false, 'Please complete your user profile before linking to an organization');
        }
        data.userBasic = userBasics[0];
        
        // Get the related organization record ID using the optimized method
        Map<String, Id> record = getOrganizationRecordId(accountId, data.account.RecordType.Name);
        data.organizationRecordId = record.get('Teams__c');
        if (data.organizationRecordId == null) {
            return new ResponseWrapper(null, false, 'Organization not found');
        }
        
        // Get Teams record using dynamic SOQL
        data.team = getTeamsRecord(data.account.RecordType.Name, data.organizationRecordId);
        if(data.team == null) {
            return new ResponseWrapper(null, false, 'Organization team not found');
        }
        
        //  Get Site info in one relationship query
        data.profileUrl = getSiteProfileUrl(userId);
        
        return new ResponseWrapper(data, true, '');
    }
    
    // Validate link organization data and check for existing membership
    
    private static ResponseWrapper validateLinkOrganizationData(LinkOrganizationData data, String userId) {
        // Check for existing membership
        List<Member__c> currentMember = [
            SELECT Id, Approval_Status__c 
            FROM Member__c 
            WHERE User__c = :userId 
            AND Teams__c = :data.team.Id 
            AND Approval_Status__c = 'Accepted'
            AND isCurrentMember__c = true
            LIMIT 1
        ];
        List<Member__c> requestMember = [
            SELECT Id, Approval_Status__c 
            FROM Member__c 
            WHERE User__c = :userId 
            AND Teams__c = :data.team.Id 
            AND Approval_Status__c = 'Requested'
            AND isCurrentMember__c = false
            LIMIT 1
        ];
        
        ResponseWrapper wrap;
        if (!currentMember.isEmpty()) {
            wrap =  new ResponseWrapper(null, false, 'You are already a member of this organization');
            wrap.isInfo = true;
            return wrap;
        }
        if (!requestMember.isEmpty()) {
            wrap = new ResponseWrapper(null, false, 'You have already requested to join this organization');
            wrap.isInfo = true;
            return wrap;
        }

        return (new ResponseWrapper(null, true, ''));
        
    }
    
    private static Boolean DelinkExistingMember(LinkOrganizationData data, String userId, String memberType, String linkedin) {
        
        List<Member__c> member = [
            SELECT Id, isCurrentMember__c, memberType__c, Linkedin__c, Approval_Status__c, Approval_Requested_Date__c FROM Member__c WHERE User__c =: userId AND Teams__c =: data.team.Id AND isCurrentMember__c = false
            ];
        
        if(member.size() > 0) {
            member[0].Approval_Status__c = 'Requested';
            member[0].memberType__c = memberType;
            member[0].Linkedin__c = linkedin;
            member[0].Approval_Requested_Date__c = System.today();
            update member;
        }
            
            return member.size() > 0;
            
        }
        
        /**
         * @description Get Teams record using safe dynamic SOQL
         * @param recordTypeName The RecordType Name
         * @param organizationRecordId The organization record ID
         * @return Teams__c record
         */
        private static Teams__c getTeamsRecord(String recordTypeName, Id teamId) {
            
            List<Teams__c> teams = [SELECT Id FROM Teams__c WHERE Id =: teamId LIMIT 1];
            
            if (teams.isEmpty()) {
                return null;
            }
            
            return teams[0];
        }
        
        //Get organization record ID by type
        
        public static Map<String, Id> getOrganizationRecordId(String accountId, String recordTypeName) {
            // Map RecordType Name to method
            if (recordTypeName == 'Startup') {
                return getStartup(accountId);
            } else if (recordTypeName == 'Investor') {
                return getInvestor(accountId);
            } else if (recordTypeName == 'Service Providers') {
                return getServiceProvider(accountId);
            } else if (recordTypeName == 'Foundation') {
                return getFoundation(accountId);
            } else if (recordTypeName == 'Corporate') {
                return getCorporate(accountId);
            } else if (recordTypeName == 'Government Agency') {
                return getAgency(accountId);
            } else if (recordTypeName == 'ESO') {
                return getESO(accountId);
            }
            return null;
        }
        
        //  Get Startup
        private static Map<String, Id> getStartup(String accountId) {
            List<Startup__c> records = [SELECT Id, Teams__c FROM Startup__c WHERE Account__c = :accountId LIMIT 1];
            Map<String, Id> record = new Map<String, Id>{'Id' => records[0].Id, 'Teams__c' => records[0].Teams__c};
            return records.isEmpty() ? null : record;
        }
        
        //  Get Investor
        private static Map<String, Id> getInvestor(String accountId) {
            List<Investor__c> records = [SELECT Id, Teams__c FROM Investor__c WHERE Account__c = :accountId LIMIT 1];
            Map<String, Id> record = new Map<String, Id>{'Id' => records[0].Id, 'Teams__c' => records[0].Teams__c};
            return records.isEmpty() ? null : record;
        }
        
        // Get Service Provider
        private static Map<String, Id> getServiceProvider(String accountId) {
            List<Service_Providers__c> records = [SELECT Id, Teams__c FROM Service_Providers__c WHERE Account__c = :accountId LIMIT 1];
            Map<String, Id> record = new Map<String, Id>{'Id' => records[0].Id, 'Teams__c' => records[0].Teams__c};
            return records.isEmpty() ? null : record;
        }
        
        // Get Foundation
        private static Map<String, Id> getFoundation(String accountId) {
            List<Foundation__c> records = [SELECT Id, Teams__c FROM Foundation__c WHERE Account__c = :accountId LIMIT 1];
            Map<String, Id> record = new Map<String, Id>{'Id' => records[0].Id, 'Teams__c' => records[0].Teams__c};
            return records.isEmpty() ? null : record;
        }
        
        // Get Corporate
        private static Map<String, Id> getCorporate(String accountId) {
            List<Corporate__c> records = [SELECT Id, Teams__c FROM Corporate__c WHERE Account__c = :accountId LIMIT 1];
            Map<String, Id> record = new Map<String, Id>{'Id' => records[0].Id, 'Teams__c' => records[0].Teams__c};
            return records.isEmpty() ? null : record;
        }
        
        // Get Government Agency
        private static Map<String, Id> getAgency(String accountId) {
            List<Government_Agency__c> records = [SELECT Id, Teams__c FROM Government_Agency__c WHERE Account__c = :accountId LIMIT 1];
            Map<String, Id> record = new Map<String, Id>{'Id' => records[0].Id, 'Teams__c' => records[0].Teams__c};
            return records.isEmpty() ? null : record;
        }
        
        //  Get ESO record
        private static Map<String, Id> getESO(String accountId) {
            List<ESO__c> records = [SELECT Id, Teams__c FROM ESO__c WHERE Account__c = :accountId LIMIT 1];
            Map<String, Id> record = new Map<String, Id>{'Id' => records[0].Id, 'Teams__c' => records[0].Teams__c};
            return records.isEmpty() ? null : record;
        }
        
        //  Get site profile URL
        
        public static String getSiteProfileUrl(String userId) {
            
            List<Site> site = [SELECT Id FROM Site WHERE Name = :SITE_NAME];
            if(site.isEmpty()) {
                throw new AuraHandledException('Site not found');
            }
            List<SiteDetail> siteDetail = [SELECT SecureUrl FROM SiteDetail  WHERE DurableId =: site[0].Id];
            if(siteDetail.isEmpty()) {
                throw new AuraHandledException('Site not found');
            }
            
            return siteDetail[0].SecureUrl + '/s/profile/' + userId;
        }
        
        // Create team member record from LinkOrganizationData
        
        public static Member__c createTeamMember(String userId, LinkOrganizationData data, String memberType, String linkedin) {
            return createTeamMember(
                userId,
            data.team.Id,
            memberType,
            data.profileUrl,
            linkedin
                );
        }
        
        //  Create team member record with all parameters
        
        public static Member__c createTeamMember(String userId, Id teamId, String designation, String profileUrl, String linkedin) {
            User u = [SELECT FirstName, LastName, Email FROM User WHERE Id =: userId];
            Member__c teamMember = new Member__c();
            teamMember.User__c = userId;
            teamMember.Teams__c = teamId;
            teamMember.Approval_Status__c = 'Requested';
            teamMember.Approval_Requested_Date__c = System.today();
            teamMember.Mosambi_Profile__c = profileUrl;
            teamMember.memberType__c = String.isNotBlank(designation) ? designation : '';
            teamMember.Name = u.FirstName + ' ' + u.LastName;
            teamMember.Email__c = u.Email;
            teamMember.Linkedin__c = linkedin;

            // try {
            
            return teamMember;
        }
        
        
        public static ResponseWrapper createRoleJunctionRecord(Account account, Id roleId, String recordType, Id teamId) {
            ResponseWrapper wrap;
            Id recordId;
            // Type-specific fields
            switch on recordType {
                when 'Startup' {
                    wrap = createStartUp(account, roleId, teamId);
                }
                when 'Investor' {
                    wrap = createInvestor(account, roleId, teamId);
                }
                when 'Service Providers' {
                    wrap = createServiceProvider(account, roleId, teamId);
                }
                when 'Foundation' {
                    wrap = createFoundation(account, roleId, teamId);
                }
                when 'Corporate' {
                    wrap = createCorporate(account, roleId, teamId);
                }
                when 'Government Agency' {
                    wrap = createGovtAgency(account, roleId, teamId);
                }
                when 'ESO' {
                    wrap = createESO(account, roleId, teamId);
                }
                when else {
                    return (new ResponseWrapper(null, false, 'Unsupported organization type'));
                }
            }
            recordId = (Id) wrap.data;
            return new ResponseWrapper(recordId, true, '');
        }
        
        public static ResponseWrapper createStartUp(Account account, Id roleId, Id teamId) {
            try {
                Startup__c startup = new Startup__c(
                    Account__c = account.id,
                Role__c = roleId,
                Teams__c = teamId
                    );
                
                insert startup;
                 return new ResponseWrapper(startup.Id, true, '');
            } catch (Exception e) {
                IntegrationLogs.logIntegration('LinkOrganizationController.createStartUp', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
            }
        }
        
        public static ResponseWrapper createInvestor(Account account, Id roleId, Id teamId) {
            try {
                Investor__c investor = new Investor__c(
                    Account__c = account.Id,
                Name = account.Name,
                Role__c = roleId,
                Teams__c = teamId
                    );
                insert investor;
                 return new ResponseWrapper(investor.Id, true, '');
            } catch (Exception e) {
                IntegrationLogs.logIntegration('LinkOrganizationController.createInvestor', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
            }
        }
        
        public static ResponseWrapper createServiceProvider(Account account, Id roleId, Id teamId) {
            try {
                Service_Providers__c serviceProvider = new Service_Providers__c();
                serviceProvider.Account__c = account.Id;
                serviceProvider.Name = account.Name;
                serviceProvider.Role__c = roleId;
                serviceProvider.Teams__c = teamId;

                insert serviceProvider;
                 return new ResponseWrapper(serviceProvider.Id, true, '');
            } catch (Exception e) {
                IntegrationLogs.logIntegration('LinkOrganizationController.createServiceProvider', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
            }
        }
        
        public static ResponseWrapper createFoundation(Account account, Id roleId, Id teamId) {
            try {
                Foundation__c foundation = new Foundation__c(
                    Account__c = account.Id,
                Name = account.Name,
                Role__c = roleId,
                Teams__c = teamId
                    );
                insert foundation;
                 return new ResponseWrapper(foundation.Id, true, '');
            } catch (Exception e) {
                IntegrationLogs.logIntegration('LinkOrganizationController.createFoundation', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
            }
        }
        
        public static ResponseWrapper createCorporate(Account account, Id roleId, Id teamId) {
            try {
                Corporate__c corporate = new Corporate__c(
                    Account__c = account.Id,
                Name = account.Name,
                Role__c = roleId,
                Teams__c = teamId
                    );
                insert corporate;
                return new ResponseWrapper(corporate.Id, true, '');
            } catch (Exception e) {
                IntegrationLogs.logIntegration('LinkOrganizationController.createCorporate', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
            }
        }
        
        public static ResponseWrapper createGovtAgency(Account account, Id roleId, Id teamId) {
            try {
                Government_Agency__c govtAgency = new Government_Agency__c(
                    Account__c = account.Id,
                Name = account.Name,
                Role__c = roleId,
                Teams__c = teamId
                    );
                insert govtAgency;
                 return new ResponseWrapper(govtAgency.Id, true, '');
            } catch (Exception e) {
                IntegrationLogs.logIntegration('LinkOrganizationController.createGovtAgency', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
            }
        }
        
        public static ResponseWrapper createESO(Account account, Id roleId, Id teamId) {
            try {
                ESO__c eso = new ESO__c(
                    Account__c = account.Id,
                Name = account.Name,
                Role__c = roleId,
                Teams__c = teamId
                    );
                
                insert eso;
                 return new ResponseWrapper(eso.Id, true, '');
            } catch (Exception e) {
                IntegrationLogs.logIntegration('LinkOrganizationController.createESO', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
                return (new ResponseWrapper(null, false, 'Internal Server Error'));
            }
        }
        
        //Create Teams record
        public static Teams__c createTeamsRecord(Account account, String recordTypeName) {
            Teams__c team = new Teams__c(
                Name = account.Name
                );
            
            return team;
        }

        @AuraEnabled
        public static ResponseWrapper fetchOrganizationRequest() {
            try{

            Id userId = UserInfo.getUserId();
            List<Member__c> requestMembers = new List<Member__c>();

            List<Account> acc = [
                SELECT Id,Name, RecordType.Name, RecordType.DeveloperName
                FROM Account
                WHERE User__c = :userId
                AND IsMosambiOrg__c = true
                AND RecordTypeId != null          // ← exclude accounts with no record type
                LIMIT 1
            ];

            if(acc[0].Name == 'Individual Account'){
                acc[0].RecordType.Name = 'Account Default Record type';
            }

            if (acc.isEmpty()) {
                return new ResponseWrapper(requestMembers, true, '');            // ← return empty list gracefully
            }

            // Map RecordType Name to the correct junction object API name
            Map<String, String> recordTypeToObject = new Map<String, String>{
                'Startup'          => 'Startup__c',
                'Investor'         => 'Investor__c',
                'Service Provider' => 'Service_Providers__c',
                'Foundation'       => 'Foundation__c',
                'Corporate'        => 'Corporate__c',
                'Government Agency'=> 'Government_Agency__c',
                'ESO'              => 'ESO__c',
                'Account Default Record type'=> 'Account_Default_Record_Type__c'
            };

            String recordTypeName = acc[0].RecordType.Name;

            // Guard: if RecordType name not in our map, return empty
            if (String.isBlank(recordTypeName) || !recordTypeToObject.containsKey(recordTypeName)) {
                return new ResponseWrapper(requestMembers, true, '');
            }

            String objectName = recordTypeToObject.get(recordTypeName); // ← safe lookup, never null__c

            String query = 'SELECT Id, Teams__c FROM ' + objectName
                        + ' WHERE Account__c = \'' + acc[0].Id + '\'';

            List<SObject> junctionObject = Database.query(query);

            if (!junctionObject.isEmpty()) {
                Id teamId = (Id) junctionObject[0].get('Teams__c');

                if (teamId != null) {
                    requestMembers = [
                        SELECT Id, Name,
                            Approval_Status__c,
                            Approval_Requested_Date__c,
                            User__c,
                            User__r.SmallPhotoUrl,
                            UserName__c,
                            memberType__c,
                            Email__c,
                            Mosambi_Profile__c
                        FROM Member__c
                        WHERE Teams__c = :teamId
                        AND Approval_Status__c = 'Requested'
                        AND isCurrentMember__c = false
                        ORDER BY Approval_Requested_Date__c DESC
                    ];
                }
            }

            return new ResponseWrapper(requestMembers, true, null);
            } catch(Exception e) {
                IntegrationLogs.logIntegration('LinkOrganizationController.fetchOrganizationRequest', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
                return (new ResponseWrapper(null, false, 'Internal Server Error'));
            }
        }

        // Update the member approval status
        @AuraEnabled
        public static ResponseWrapper statusUpdate(String memberId, String newStatus, String comments) {
            try{
                if(newStatus != 'Accepted' && newStatus != 'Rejected'){
                throw new AuraHandledException('Invalid status value');
                }

                Member__c member = [
                    SELECT Id, Approval_Status__c
                    FROM Member__c
                    WHERE Id = :memberId
                    LIMIT 1
                ];

                member.Approval_Status__c = newStatus;
                member.Approval_Comment__c = comments;

                update member;
                return new ResponseWrapper(null, true, '');
            } catch(Exception e) {
                IntegrationLogs.logIntegration('LinkOrganizationController.statusUpdate', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
                return (new ResponseWrapper(null, false, 'Internal Server Error'));
            }
            
        }
        
        // ==================== WRAPPER CLASSES ====================
        
        public class InfoWrapper {
            @AuraEnabled public Boolean success;
            @AuraEnabled public String message;
        }
        
        private class LinkOrganizationData {
            public Account account;
            public User_Basic__c userBasic;
            public Id organizationRecordId;
            public Teams__c team;
            public String profileUrl;
        }
        
        private class CreateOrganizationData {
            public Role__c role;
            public User_Basic__c userBasic;
        }
        
        public class AccountSearchWrapper {
            @AuraEnabled public Id id;
            @AuraEnabled public String name;
            @AuraEnabled public String description;
            
            public AccountSearchWrapper(Account acc) {
                this.id = acc.Id;
                this.name = acc.Name;
                this.description = acc.Description;
            }
        }
        
        public class OrganizationWrapper {
            @AuraEnabled public String linkedin {get; set;}
            @AuraEnabled public String memberType {get; set;}
        }

        public class ResponseWrapper {
        @AuraEnabled public Object data {get; set;}
        @AuraEnabled public Boolean isInfo {get; set;}
        @AuraEnabled public Boolean success {get; set;}
        @AuraEnabled public String message {get; set;}
        
        ResponseWrapper( Object data, Boolean success, String message) {
            this.data = data;
            this.success = success;
            this.message = message;
        }
    }
    }