public without sharing class FinancialsController {
    
    @AuraEnabled
    public static ResponseWrapper createFinancials(FinancialsWrapper wrapper) {
        try {
            if (String.isEmpty(wrapper.userId)) {
                return new ResponseWrapper(new List<FinancialsDisplayWrapper>(), false, 'Invalid Organization');
            }
            
            List<Startup__c> accountRelation = [SELECT Id, Teams__c FROM Startup__c WHERE Account__r.User__c =: wrapper.userId];
            if (accountRelation.isEmpty()) {
                return new ResponseWrapper(new List<FinancialsDisplayWrapper>(), false, 'Invalid Organization');
            }
            
            if (!MosambiUtility.isSelf(wrapper.userId)) {
                return new ResponseWrapper(new List<FinancialsDisplayWrapper>(), false, 'You are not authorized to perform this action');
            }
            
            List<Financials__c> exisitingFinancials = [SELECT Id, Date_As__c FROM Financials__c WHERE Startup__c =: accountRelation[0].Id AND Date_As__c =: wrapper.dateAs];
            if(!exisitingFinancials.isEmpty()) {
                return new ResponseWrapper(null, false, 'Fianancial Detail with entered Data As On already exists');
            }
            
            Financials__c fin = new Financials__c();
            mapWrapperToFinancials(wrapper, fin);
            fin.Startup__c = accountRelation[0].Id;
            insert fin;
            
            return new ResponseWrapper(new FinancialsDisplayWrapper(fin), true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('FinancialsController.createFinancials method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
    
    
    @AuraEnabled
    public static ResponseWrapper updateFinancials(Id financialsId, FinancialsWrapper wrapper) {
        try {
            Financials__c fin = [
                SELECT Id, Name, Startup__c, Investor__c, ARR__c, MRR__c, MAU__c, DAU__c, CAC__c, LTV__c,
                       spend_as_revenue__c, Number_of_paying_customers__c, Revenue_YTD__c,
                       Revenue_Last_financial_year__c, Revenue_Growth_Rate__c, Multiple_of_Revenue__c,
                       Gross_Profit_Margin__c, Net_Profit_Margins__c, EBITDA_Margins__c, PAT__c,
                       Burn_Rate__c, Cash_in_hand__c, Cash_Flow_Statement__c, Cash_Flow_projections__c,
                       Profit_and_Loss__c, Profit_Loss_projections__c, Balance_Sheet__c,
                       Balance_Sheet_Projections__c, Current_Valuation__c, Interest_Coverage_ratio__c,
                       Yearly_Interest_Payments__c, Cash_Flow_statement_File_Name__c,
                       Profit_Loss_Statement_File_Name__c, Statement_of_Balance_Sheet_File_Name__c,
                       Cash_Flow_projections_File_Name__c, Profit_Loss_projections_File_Name__c,
                       Balance_Sheet_Projections_File_Name__c, Date_As__c
                FROM Financials__c
                WHERE Id = :financialsId
                LIMIT 1
            ];
            
            if (fin == null) {
                return new ResponseWrapper(new List<FinancialsDisplayWrapper>(), false, 'Invalid Financials');
            }
            
            List<Startup__c> accountRelation = [SELECT Id, Teams__c FROM Startup__c WHERE Account__r.User__c =: wrapper.userId];
            if (accountRelation.isEmpty()) {
                return new ResponseWrapper(new List<FinancialsDisplayWrapper>(), false, 'Invalid Organization');
            }
            
            if (!MosambiUtility.isSelf(wrapper.userId)) {
                return new ResponseWrapper(new List<FinancialsDisplayWrapper>(), false, 'You are not authorized to perform this action');
            }
            
            if(wrapper.dateAs != fin.Date_As__c) {
                List<Financials__c> exisitingFinancials = [SELECT Id, Date_As__c FROM Financials__c WHERE Startup__c =: accountRelation[0].Id AND Date_As__c =: wrapper.dateAs AND Id !=: financialsId];
                if(!exisitingFinancials.isEmpty()) {
                    return new ResponseWrapper(null, false, 'Fianancial Detail with entered Data As On already exists');
                }
            }
            
            mapWrapperToFinancials(wrapper, fin);
            update fin;
            
            return new ResponseWrapper(new FinancialsDisplayWrapper(fin), true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('FinancialsController.updateFinancials method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(new List<FinancialsDisplayWrapper>(), false, 'Internal Server error');
        }
    }
    
    
    @TestVisible
    private static void mapWrapperToFinancials(FinancialsWrapper wrapper, Financials__c fin) {
        fin.ARR__c = wrapper.arr;
        fin.Multiple_of_Revenue__c = wrapper.multipleOfRevenue;
        fin.Burn_Rate__c = wrapper.burnRate;
        fin.CAC__c = wrapper.cac;
        fin.Cash_in_hand__c = wrapper.cashInHand;
        fin.Current_Valuation__c = wrapper.currentValuation;
        fin.DAU__c = wrapper.dau;
        fin.EBITDA_Margins__c = wrapper.ebitda;
        fin.Gross_Profit_Margin__c = wrapper.grossProfitMargin;
        fin.Interest_Coverage_ratio__c = wrapper.interestCoverageRatio;
        fin.LTV__c = wrapper.ltv;
        fin.spend_as_revenue__c = wrapper.marketingSpendPctRevenue;
        fin.MAU__c = wrapper.mau;
        fin.MRR__c = wrapper.mrr;
        fin.Net_Profit_Margins__c = wrapper.netProfitMargin;
        fin.Number_of_paying_customers__c = wrapper.numberOfPayingCustomers;
        fin.PAT__c = wrapper.pat;
        fin.Debt_value__c = wrapper.debtValue;
        fin.Revenue_Growth_Rate__c = wrapper.revenueGrowthRate;
        fin.Revenue_Last_financial_year__c = wrapper.revenueLastFY;
        fin.Revenue_YTD__c = wrapper.revenueYtd;
        fin.Date_As__c = wrapper.dateAs;
        fin.Yearly_Interest_Payments__c = wrapper.yearlyInterestPayments;
        fin.Cash_Flow_Statement__c           = wrapper.cashFlowStatement != null          ? uploadFinancialsFiles(wrapper.cashFlowStatement)          : fin.Cash_Flow_Statement__c;
        fin.Profit_and_Loss__c               = wrapper.profitAndLoss != null              ? uploadFinancialsFiles(wrapper.profitAndLoss)               : fin.Profit_and_Loss__c;
        fin.Balance_Sheet__c                 = wrapper.balanceSheet != null               ? uploadFinancialsFiles(wrapper.balanceSheet)                : fin.Balance_Sheet__c;
        fin.Cash_Flow_projections__c         = wrapper.cashFlowProjection != null         ? uploadFinancialsFiles(wrapper.cashFlowProjection)          : fin.Cash_Flow_projections__c;
        fin.Profit_Loss_projections__c       = wrapper.profitAndLossProjection != null    ? uploadFinancialsFiles(wrapper.profitAndLossProjection)     : fin.Profit_Loss_projections__c;
        fin.Balance_Sheet_Projections__c     = wrapper.balanceSheetProjection != null     ? uploadFinancialsFiles(wrapper.balanceSheetProjection)      : fin.Balance_Sheet_Projections__c;
        fin.Cash_Flow_statement_File_Name__c          = wrapper.cashFlowStatement != null          ? wrapper.cashFlowStatement.fileName          : fin.Cash_Flow_statement_File_Name__c;
        fin.Profit_Loss_Statement_File_Name__c        = wrapper.profitAndLoss != null              ? wrapper.profitAndLoss.fileName               : fin.Profit_Loss_Statement_File_Name__c;
        fin.Statement_of_Balance_Sheet_File_Name__c   = wrapper.balanceSheet != null               ? wrapper.balanceSheet.fileName               : fin.Statement_of_Balance_Sheet_File_Name__c;
        fin.Cash_Flow_projections_File_Name__c        = wrapper.cashFlowProjection != null         ? wrapper.cashFlowProjection.fileName         : fin.Cash_Flow_projections_File_Name__c;
        fin.Profit_Loss_projections_File_Name__c      = wrapper.profitAndLossProjection != null    ? wrapper.profitAndLossProjection.fileName    : fin.Profit_Loss_projections_File_Name__c;
        fin.Balance_Sheet_Projections_File_Name__c    = wrapper.balanceSheetProjection != null     ? wrapper.balanceSheetProjection.fileName     : fin.Balance_Sheet_Projections_File_Name__c;
    }
    
    
    private static String uploadFiles(String contentVersionId) {
        if (contentVersionId == null || String.isBlank(contentVersionId)) {
            return null;
        }
        FileUploadController.UploadResult result = FileUploadController.generatePublicURL(contentVersionId);
        return result.distributionPublicUrl;
    }
    
    private static String uploadFinancialsFiles(FileWrapper file) {
        if (file.contentVersionId == null || String.isBlank(file.contentVersionId) || String.isBlank(file.fileName)) {
            return null;
        }
        FileUploadController.UploadResult result = FileUploadController.generatePublicURL(file.contentVersionId);
        return result.distributionPublicUrl;
    }
    
    
    @AuraEnabled
    public static ResponseWrapper getFinancialsForStartup(Id userId, Integer limitSize, Integer offsetSize) {
        try {
            if (userId == null) {
                return new ResponseWrapper(null, false, 'Account Id is required');
            }
            
            Startup__c startup = [SELECT Id, Teams__c FROM Startup__c WHERE Account__r.User__c = :userId LIMIT 1];
            
            List<Financials__c> records = [
                SELECT Id, ARR__c, Balance_Sheet_Projections__c, Multiple_of_Revenue__c, Burn_Rate__c, CAC__c,
                       Cash_Flow_projections__c, Cash_in_hand__c, Current_Valuation__c, DAU__c, EBITDA_Margins__c,
                       Gross_Profit_Margin__c, Interest_Coverage_ratio__c, LTV__c, spend_as_revenue__c, MAU__c,
                       MRR__c, Net_Profit_Margins__c, Number_of_paying_customers__c, PAT__c,
                       Profit_Loss_projections__c, Revenue_Growth_Rate__c, Revenue_Last_financial_year__c,
                       Revenue_YTD__c, Yearly_Interest_Payments__c, Cash_Flow_Statement__c, Profit_and_Loss__c,
                       Balance_Sheet__c, Profit_Loss_projections_File_Name__c, Cash_Flow_projections_File_Name__c,
                       Balance_Sheet_Projections_File_Name__c, Balance_Sheet_File_Name__c,
                       Statement_of_Balance_Sheet_File_Name__c, Profit_Loss_Statement_File_Name__c,
                       Cash_Flow_statement_File_Name__c, Debt_value__c, Investor__c, Startup__c, CreatedDate, Date_As__c
                FROM Financials__c
                WHERE Startup__c = :startup.Id
                ORDER BY CreatedDate DESC
                LIMIT :limitSize
                OFFSET :offsetSize
            ];
            
            List<FinancialsDisplayWrapper> result = new List<FinancialsDisplayWrapper>();
            for (Financials__c f : records) {
                result.add(new FinancialsDisplayWrapper(f));
            }
            
            return new ResponseWrapper(result, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('FinancialsController.getFinancialsForStartup method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getSingleFinancial(Id financialId) {
        try {
            if (financialId == null) {
                return new ResponseWrapper(null, false, 'Invalid financialId');
            }
            
            List<Financials__c> records = [
                SELECT Id, ARR__c, Balance_Sheet_Projections__c, Multiple_of_Revenue__c, Burn_Rate__c, CAC__c,
                       Cash_Flow_projections__c, Cash_in_hand__c, Current_Valuation__c, DAU__c, EBITDA_Margins__c,
                       Gross_Profit_Margin__c, Interest_Coverage_ratio__c, LTV__c, spend_as_revenue__c, MAU__c,
                       MRR__c, Net_Profit_Margins__c, Number_of_paying_customers__c, PAT__c,
                       Profit_Loss_projections__c, Revenue_Growth_Rate__c, Revenue_Last_financial_year__c,
                       Revenue_YTD__c, Yearly_Interest_Payments__c, Cash_Flow_Statement__c, Profit_and_Loss__c,
                       Balance_Sheet__c, Profit_Loss_projections_File_Name__c, Cash_Flow_projections_File_Name__c,
                       Balance_Sheet_Projections_File_Name__c, Balance_Sheet_File_Name__c,
                       Statement_of_Balance_Sheet_File_Name__c, Profit_Loss_Statement_File_Name__c,
                       Cash_Flow_statement_File_Name__c, Debt_value__c, Investor__c, Startup__c, CreatedDate, Date_As__c
                FROM Financials__c
                WHERE Id = :financialId
            ];

            if(records.size() == 0) {
                return new ResponseWrapper(null, false, 'Invalid financialId');
            }
            
            return new ResponseWrapper(new FinancialsDisplayWrapper(records[0]), true, '');
        } catch (Exception e) {

            IntegrationLogs.logIntegration('FinancialsController.getSingleFinancial method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getAccessedUsers(Id userId) {
        try {
            if (userId == null) {
                return new ResponseWrapper(null, false, 'Invalid Data');   
            }
            
            if (!MosambiUtility.isSelf(userId)) {
                return new ResponseWrapper(null, true, '');                
            }
            
            List<Account> acc = [SELECT Id FROM Account WHERE User__c =: userId];
            if (acc.isEmpty()) {
                return new ResponseWrapper(null, false, 'Invalid Organization'); 
            }
            
            List<Manage_Financials_Access__c> relations = [
                SELECT User__c, User__r.Username, User__r.FirstName, User__r.LastName, Name, User__r.Email, Organisation_Logo__c
                FROM Manage_Financials_Access__c
                WHERE Account__c =: acc[0].Id
                ];

            Set<Id> userIds = new Set<Id>();
            for(Manage_Financials_Access__c rel: relations) {
                    userIds.add(rel.User__c);
            }
            Map<Id, User> user = new Map<Id, User>([SELECT Id, Username, FirstName, LastName, Email FROM User WHERE Id IN: userIds]);
            
            List<UserWrapper> accessedUsers = new List<UserWrapper>();
            for (Manage_Financials_Access__c rel : relations) {
                User u = user.get(rel.User__c);
                if(u != null) {
                String fullName = rel.User__r.FirstName != null ? (rel.User__r.FirstName + ' ') : '' + rel.User__r.LastName;
                accessedUsers.add(new UserWrapper(
                    u.id,
                    fullName,
                    u.Username,
                    u.Email,
                    rel.Organisation_Logo__c
                    ));
                }
            }
            
            return new ResponseWrapper(accessedUsers, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('FinancialsController.getAccessedUsers method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    
    @AuraEnabled
    public static ResponseWrapper searchEligibleUsers(String searchKey, List<Id> excludedUserIds) {
        try{

        if (String.isBlank(searchKey)) {
            return new ResponseWrapper(new List<UserWrapper>(), true, '');
        }
        
        String searchPattern = '%' + searchKey.trim() + '%';
        
        Set<Id> excludeIds = new Set<Id>();
        if (excludedUserIds != null) {
            excludeIds.addAll(excludedUserIds);
        }
        
        List<User> users = [
            SELECT Id, Name, Username, Email, SmallPhotoUrl, Profile.Name
            FROM User
            WHERE IsActive = true
            AND Profile.Name IN ('Customer user login plus', 'Mosambi user')
            AND Id IN (
                SELECT User__c FROM Role__c
                WHERE ((Community_Identity__c IN ('Corporate', 'Foundation', 'Government Agency', 'ESO') AND User__r.isOrganization__c = true)
                    OR (Community_Identity__c = 'Investor'))
                AND isPrimary__c = true
                AND User__c != null
            )
            AND (Name LIKE :searchPattern OR Username LIKE :searchPattern)
            AND Id NOT IN :excludeIds
            ORDER BY Name
            LIMIT 20
        ];
        
        List<UserWrapper> results = new List<UserWrapper>();
        for (User u : users) {
            results.add(new UserWrapper(u.Id, u.Name, u.Username, u.Email, u.SmallPhotoUrl));
        }
        return new ResponseWrapper(results, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('FinancialsController.seatchEligibleUser method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
    
    
    @AuraEnabled
    public static ResponseWrapper createManageAccess(List<Id> selectedUserIds, Id userId) {
        try {
            if (selectedUserIds == null || selectedUserIds.isEmpty() || userId == null) {
                return new ResponseWrapper(null, false, 'Invalid Data');
            }
            
            if (!MosambiUtility.isSelf(userId)) {
                return new ResponseWrapper(null, false, 'You are not authorized to perform this action');
            }
            
            List<Account> acc = [SELECT Id FROM Account WHERE User__c =: userId];
            if (acc.isEmpty()) {
                return new ResponseWrapper(null, false, 'Invalid Organization');
            }
            
            Set<Id> userSet = new Set<Id>(selectedUserIds);
            
            Set<Id> alreadyLinked = new Set<Id>();
            for (Manage_Financials_Access__c rel : [
                SELECT User__c FROM Manage_Financials_Access__c
                WHERE Account__c = :acc[0].Id AND User__c IN :userSet
            ]) {
                alreadyLinked.add(rel.User__c);
            }
            userSet.removeAll(alreadyLinked);
            
            if (userSet.isEmpty()) {
                return new ResponseWrapper(null, true, ''); 
            }
            
            SiteDetail siteDetail = getSiteDetail();
            if (siteDetail == null) {
                return new ResponseWrapper(null, false, 'Site not found');
            }
            
            List<User> users = [SELECT Id, Name, FullPhotoUrl FROM User WHERE Id IN :userSet];
            List<Manage_Financials_Access__c> toInsert = new List<Manage_Financials_Access__c>();
            
            for (User u : users) {
                toInsert.add(buildAccessRecord(u, acc[0].Id, siteDetail.SecureUrl));
            }
            
            if (!toInsert.isEmpty()) {
                insert toInsert;
            }
            
            return new ResponseWrapper(null, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('FinancialsController.createManageAccess method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper syncInvestorRelations(List<Id> selectedUserIds, Id userId) {
        try {
            if (selectedUserIds == null) {
                selectedUserIds = new List<Id>();
            }
            
            if (!MosambiUtility.isSelf(userId)) {
                return new ResponseWrapper(null, false, 'You are not authorized to perform this action');
            }
            
            List<Account> acc = [SELECT Id FROM Account WHERE User__c =: userId];
            if (acc.isEmpty()) {
                return new ResponseWrapper(null, false, 'Invalid Organization');
            }
            
            Set<Id> selectedSet = new Set<Id>(selectedUserIds);
            
            List<Manage_Financials_Access__c> existingRelations = [
                SELECT Id, User__c
                FROM Manage_Financials_Access__c
                WHERE Account__c = :acc[0].Id  
                ];
            
            Map<Id, Manage_Financials_Access__c> existingMap = new Map<Id, Manage_Financials_Access__c>();
            for (Manage_Financials_Access__c rel : existingRelations) {
                existingMap.put(rel.User__c, rel);
            }
            
            Set<Id> existingUserIds = existingMap.keySet();
            
            Set<Id> usersToInsert = new Set<Id>(selectedSet);
            usersToInsert.removeAll(existingUserIds);
            
            Set<Id> usersToDelete = new Set<Id>(existingUserIds);
            usersToDelete.removeAll(selectedSet);
            
            SiteDetail siteDetail = getSiteDetail();
            if (siteDetail == null) {
                return new ResponseWrapper(null, false, 'Site not found');
            }
            
            // Prepare inserts
            List<Manage_Financials_Access__c> toInsert = new List<Manage_Financials_Access__c>();
            if (!usersToInsert.isEmpty()) {
                List<User> users = [SELECT Id, Name, FullPhotoUrl FROM User WHERE Id IN :usersToInsert];
                for (User u : users) {
                    toInsert.add(buildAccessRecord(u, acc[0].Id, siteDetail.SecureUrl));
                }
            }
            
            // Prepare deletes
            List<Manage_Financials_Access__c> toDelete = new List<Manage_Financials_Access__c>();
            for (Id uid : usersToDelete) {
                toDelete.add(existingMap.get(uid));
            }
            
            if (!toInsert.isEmpty()) insert toInsert;
            if (!toDelete.isEmpty()) delete toDelete;
            
            return new ResponseWrapper(null, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('FinancialsController.syncInvestorRelations method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
    
    
    
    private static SiteDetail getSiteDetail() {
        List<Site> site = [SELECT Id FROM Site WHERE Name = 'Mosambi' LIMIT 1];
        if (site.isEmpty()) return null;
        List<SiteDetail> details = [SELECT SecureUrl FROM SiteDetail WHERE DurableId = :site[0].Id LIMIT 1];
        return details.isEmpty() ? null : details[0];
    }
    
    private static Manage_Financials_Access__c buildAccessRecord(User u, Id accountId, String siteBaseUrl) {
        Manage_Financials_Access__c rel = new Manage_Financials_Access__c();
        rel.User__c             = u.Id;
        rel.Account__c          = accountId;
        rel.Name                = u.Name;
        rel.Mosambi_Investor__c = siteBaseUrl + '/s/profile/' + u.Id;
        rel.Organisation_Logo__c = u.FullPhotoUrl;
        return rel;
    }
    
    
    
    public class FinancialsDisplayWrapper {
        @AuraEnabled public Id id;
        @AuraEnabled public Date dateAs;
        @AuraEnabled public String balanceSheetProjection;
        @AuraEnabled public String profitLossProjections;
        @AuraEnabled public String cashFlowProjections;
        @AuraEnabled public String balanceSheet;
        @AuraEnabled public String profitAndLoss;
        @AuraEnabled public String cashFlowStatement;
        @AuraEnabled public Decimal arr;
        @AuraEnabled public Decimal multipleOfRevenue;
        @AuraEnabled public Decimal burnRate;
        @AuraEnabled public Decimal cac;
        @AuraEnabled public Decimal cashInHand;
        @AuraEnabled public Decimal currentValuation;
        @AuraEnabled public Decimal dau;
        @AuraEnabled public Decimal ebitda;
        @AuraEnabled public Decimal grossProfitMargin;
        @AuraEnabled public Decimal interestCoverageRatio;
        @AuraEnabled public Decimal ltv;
        @AuraEnabled public Decimal marketingSpendPctRevenue;
        @AuraEnabled public Decimal mau;
        @AuraEnabled public Decimal mrr;
        @AuraEnabled public Decimal netProfitMargin;
        @AuraEnabled public Decimal numberOfPayingCustomers;
        @AuraEnabled public Decimal pat;
        @AuraEnabled public Decimal revenueGrowthRate;
        @AuraEnabled public Decimal revenueLastFY;
        @AuraEnabled public Decimal revenueYtd;
        @AuraEnabled public Decimal debtValue;
        @AuraEnabled public Decimal yearlyInterestPayments;
        @AuraEnabled public Id investorId;
        @AuraEnabled public Id startupId;
        @AuraEnabled public String balanceSheetProjectionName;
        @AuraEnabled public String cashFlowProjectionName;
        @AuraEnabled public String profitAndLossProjectionName;
        @AuraEnabled public String balanceSheetName;
        @AuraEnabled public String profitAndLossName;
        @AuraEnabled public String cashFlowStatementName;
        
        public FinancialsDisplayWrapper() {}
        
        public FinancialsDisplayWrapper(Financials__c f) {
            id = f.Id;
            dateAs = f.Date_As__c;
            arr = f.ARR__c;
            balanceSheetProjection = f.Balance_Sheet_Projections__c;
            multipleOfRevenue = f.Multiple_of_Revenue__c;
            burnRate = f.Burn_Rate__c;
            cac = f.CAC__c;
            cashFlowProjections = f.Cash_Flow_projections__c;
            cashInHand = f.Cash_in_hand__c;
            currentValuation = f.Current_Valuation__c;
            dau = f.DAU__c;
            ebitda = f.EBITDA_Margins__c;
            grossProfitMargin = f.Gross_Profit_Margin__c;
            interestCoverageRatio = f.Interest_Coverage_ratio__c;
            ltv = f.LTV__c;
            marketingSpendPctRevenue = f.spend_as_revenue__c;
            mau = f.MAU__c;
            mrr = f.MRR__c;
            netProfitMargin = f.Net_Profit_Margins__c;
            numberOfPayingCustomers = f.Number_of_paying_customers__c;
            pat = f.PAT__c;
            profitLossProjections = f.Profit_Loss_projections__c;
            revenueGrowthRate = f.Revenue_Growth_Rate__c;
            revenueLastFY = f.Revenue_Last_financial_year__c;
            revenueYtd = f.Revenue_YTD__c;
            yearlyInterestPayments = f.Yearly_Interest_Payments__c;
            investorId = f.Investor__c;
            startupId = f.Startup__c;
            balanceSheet = f.Balance_Sheet__c;
            debtValue = f.Debt_value__c;
            profitAndLoss = f.Profit_and_Loss__c;
            cashFlowStatement = f.Cash_Flow_Statement__c;
            balanceSheetProjectionName = f.Balance_Sheet_Projections_File_Name__c;
            cashFlowProjectionName = f.Cash_Flow_projections_File_Name__c;
            profitAndLossProjectionName = f.Profit_Loss_projections_File_Name__c;
            balanceSheetName = f.Statement_of_Balance_Sheet_File_Name__c;
            profitAndLossName = f.Profit_Loss_Statement_File_Name__c;
            cashFlowStatementName = f.Cash_Flow_statement_File_Name__c;
        }
    }
    
    public class FileWrapper {
        @AuraEnabled public String fileName { get; set; }
        @AuraEnabled public String base64Content { get; set; }
        @AuraEnabled public String contentVersionId { get; set; }
        
        public FileWrapper() {}
        
        public FileWrapper(String fileName, String base64Content, String contentVersionId) {
            this.fileName = fileName;
            this.base64Content = base64Content;
            this.contentVersionId = String.isNotBlank(contentVersionId) ? contentVersionId : null;
        }
    }
    
    public class FinancialsWrapper {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public Date dateAs { get; set; }
        @AuraEnabled public Decimal arr { get; set; }
        @AuraEnabled public Decimal balanceSheetProjections { get; set; }
        @AuraEnabled public Decimal multipleOfRevenue { get; set; }
        @AuraEnabled public Decimal burnRate { get; set; }
        @AuraEnabled public Decimal cac { get; set; }
        @AuraEnabled public Decimal cashFlowProjections { get; set; }
        @AuraEnabled public Decimal cashInHand { get; set; }
        @AuraEnabled public Decimal currentValuation { get; set; }
        @AuraEnabled public Decimal dau { get; set; }
        @AuraEnabled public Decimal ebitda { get; set; }
        @AuraEnabled public Decimal grossProfitMargin { get; set; }
        @AuraEnabled public Decimal interestCoverageRatio { get; set; }
        @AuraEnabled public Decimal ltv { get; set; }
        @AuraEnabled public Decimal marketingSpendPctRevenue { get; set; }
        @AuraEnabled public Decimal mau { get; set; }
        @AuraEnabled public Decimal mrr { get; set; }
        @AuraEnabled public Decimal netProfitMargin { get; set; }
        @AuraEnabled public Decimal numberOfPayingCustomers { get; set; }
        @AuraEnabled public Decimal pat { get; set; }
        @AuraEnabled public Decimal profitLossProjections { get; set; }
        @AuraEnabled public Decimal revenueGrowthRate { get; set; }
        @AuraEnabled public Decimal revenueLastFY { get; set; }
        @AuraEnabled public Decimal revenueYtd { get; set; }
        @AuraEnabled public Decimal yearlyInterestPayments { get; set; }
        @AuraEnabled public Decimal debtValue { get; set; }
        @AuraEnabled public FileWrapper cashFlowStatement { get; set; }
        @AuraEnabled public FileWrapper profitAndLoss { get; set; }
        @AuraEnabled public FileWrapper balanceSheet { get; set; }
        @AuraEnabled public FileWrapper cashFlowProjection { get; set; }
        @AuraEnabled public FileWrapper balanceSheetProjection { get; set; }
        @AuraEnabled public FileWrapper profitAndLossProjection { get; set; }
        @AuraEnabled public Id userId { get; set; }
    }
    
    public class UserWrapper {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String username;
        @AuraEnabled public String email;
        @AuraEnabled public String avatarUrl;
        
        public UserWrapper(Id id, String name, String username, String email, String avatarUrl) {
            this.id       = id;
            this.name     = name;
            this.username = username;
            this.email    = email;
            this.avatarUrl = avatarUrl;
        }
    }
    
    public class ResponseWrapper {
        @AuraEnabled public Object data    { get; set; }
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public String message  { get; set; }
        
        public ResponseWrapper(Object data, Boolean success, String message) {
            this.data    = data;
            this.success = success;
            this.message = message;
        }
    }
}