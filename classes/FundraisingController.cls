public without sharing class FundraisingController {
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getFundTypes(){
        try{
            
            List<String> funds = MosambiUtility.getPicklistValues('Fundraising__c', 'Type_of_Fund__c');
            if(!funds.isEmpty()){
                return new ResponseWrapper(funds, true, '');
            }
            else{
                return new ResponseWrapper(null, false, 'No fund types found');
            }
        }
        catch(Exception e){
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }

    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getRounds(){
        try {
            List<String> funds = MosambiUtility.getPicklistValues('Fundraising__c', 'Round__c');
            if (!funds.isEmpty()) {
                return new ResponseWrapper(funds, true, '');
            }
            return new ResponseWrapper(null, false, 'No rounds found');
        }
        catch (Exception e) {
            return new ResponseWrapper(null, false,'Internal Server error');
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper createFundraising(FundraisingWrapper wrapper){
        try {
            if(wrapper.amountOfFunds == null) {
                return new ResponseWrapper(null, false, 'Missing Required Fields Amount Of Funds');
            }
            
            List<Startup__c> accountRelation = [SELECT Id, Account__r.Looking_for_investment__c FROM Startup__c WHERE Account__r.User__c =: wrapper.userId];
            if(accountRelation.isEmpty()) {
                return new ResponseWrapper(null, false, 'Invalid Oganization');
            }
            
              List<Fundraising__c> exisitingFundraising = [SELECT Id, Date_As_On__c FROM Fundraising__c WHERE Startup__c =: accountRelation[0].Id AND Date_As_On__c =: wrapper.dataAsOn];
            if(!exisitingFundraising.isEmpty()) {
                return new ResponseWrapper(null, false, 'Fundraising Detail with entered Data As On already exists');
            }
            
            Fundraising__c fund = new Fundraising__c();
            mapWrapperToFundraising(wrapper, fund, accountRelation[0].Account__r.Looking_for_investment__c);
            fund.Startup__c = accountRelation[0].Id;
            insert fund;
            return new ResponseWrapper(buildDataWrapper(fund.Id),true,'');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('FundraisingController.createFundraising method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper updateFundraising(Id fundraisingId, FundraisingWrapper wrapper) {
        try{
            if(wrapper == null || fundraisingId == null) {
                return new ResponseWrapper(null, false, 'Invalid Data');
            }
            
            if(wrapper.amountOfFunds == null) {
                return new ResponseWrapper(null, false, 'Required Missing Field Amount Of Funds');
            }
            
            List<Fundraising__c> funds = [
                SELECT Id, Startup__c,
                Amount_of_funds__c,
                Type_of_Fund__c,
                other_funds__c,
                Round__c,
                Name_of_Investor_Org__c, 
                Valuation__c,            
                Fundraising_deck__c,
                Fundraising_deck_Name__c,
                Cap_Table__c,
                Cap_Table_Name__c,
                Debt_Table__c,
                Debt_Table_Name__c,
                Financial_Projections__c,
                Financial_Projections_Name__c,
                Due_dilligence_docs__c,
                Due_dilligence_docs_Name__c,
                Founders__c,
                Founders_Name__c,
                Financials__c,
                Financials_Name__c,
                Company__c,
                Company_File_Name__c,
                Date_As_On__c,
                Is_Active_Fundraising__c
                FROM Fundraising__c WHERE Id = :fundraisingId LIMIT 1
            ];
            
            if (funds.isEmpty()) {
                return new ResponseWrapper(null, false, 'Fundraising doesn\'t exist');
            }
            
            if(funds[0].Startup__c == null) {
                return new ResponseWrapper(null, false, 'Invalid Oganization');
            }
            
            List<Startup__c> accountRelation = [SELECT Id, Account__r.Looking_for_investment__c FROM Startup__c WHERE Id =: funds[0].Startup__c];
            if(accountRelation.isEmpty()) {
                return new ResponseWrapper(null, false, 'Invalid Oganization');
            }
            
              List<Fundraising__c> exisitingFundraising = [SELECT Id, Date_As_On__c FROM Fundraising__c WHERE Startup__c =: accountRelation[0].Id AND Date_As_On__c =: wrapper.dataAsOn AND Id !=: fundraisingId];
            if(!exisitingFundraising.isEmpty()) {
                return new ResponseWrapper(null, false, 'Fundraising Detail with entered Data As On already exists');
            }
            
            mapWrapperToFundraising(wrapper, funds[0], accountRelation[0].Account__r.Looking_for_investment__c);
            update funds[0];
            
            return new ResponseWrapper(buildDataWrapper(fundraisingId),true,'');
        }
        catch(Exception e){
            IntegrationLogs.logIntegration('FundraisingController.updateFundraising method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false, 'Internal Server Error'); 
        }
    }
    
    
    @TestVisible
    private static void mapWrapperToFundraising(FundraisingWrapper wrapper, Fundraising__c fund, Boolean isActiveFundraising) {

        // ── SET RECORD TYPE ──────────────────────────────────────────
        if (String.isNotBlank(wrapper.recordTypeDeveloperName)) {
            List<RecordType> rtList = [
                SELECT Id FROM RecordType
                WHERE SObjectType = 'Fundraising__c'
                AND DeveloperName = :wrapper.recordTypeDeveloperName
                LIMIT 1
            ];
            if (!rtList.isEmpty()) {
                fund.RecordTypeId = rtList[0].Id;
            }
        }
        // ────────────────────────────────────────────────────────────────────

        fund.Amount_of_funds__c = wrapper.amountOfFunds;
        fund.Round__c = wrapper.round;
        fund.Type_of_Fund__c = (wrapper.typeOfFund != null && wrapper.typeOfFund.size() > 0)
            ? String.join(wrapper.typeOfFund, ';')
            : null;
        fund.Date_As_On__c  = wrapper.dataAsOn;
        fund.other_funds__c = wrapper.otherFunds;
        fund.Is_Active_Fundraising__c = isActiveFundraising;
        fund.Name_of_Investor_Org__c  = wrapper.nameOfInvestorOrg; 
        fund.Valuation__c             = wrapper.valuation;          
        fund.Fundraising_deck__c = wrapper.fundraisingDeck != null && wrapper.fundraisingDeck.contentVersionId != null && String.isNotBlank(wrapper.fundraisingDeck.contentVersionId) ?  uploadFundraisingFiles(wrapper.fundraisingDeck, fund.Fundraising_deck__c) : null;
        fund.Fundraising_deck_Name__c = wrapper.fundraisingDeck != null && wrapper.fundraisingDeck.fileName != null && String.isNotBlank(wrapper.fundraisingDeck.fileName) ? wrapper.fundraisingDeck.fileName : fund.Fundraising_deck_Name__c;
        fund.Cap_Table__c =  wrapper.capTable != null && wrapper.capTable.contentVersionId != null && String.isNotBlank(wrapper.capTable.contentVersionId) ?  uploadFundraisingFiles(wrapper.capTable, fund.Cap_Table__c) : null;
        fund.Cap_Table_Name__c = wrapper.capTable != null && wrapper.capTable.fileName != null && String.isNotBlank(wrapper.capTable.fileName) ? wrapper.capTable.fileName : fund.Cap_Table_Name__c;
        fund.Debt_Table__c = wrapper.debtTable != null && wrapper.debtTable.contentVersionId != null && String.isNotBlank(wrapper.debtTable.contentVersionId) ? uploadFundraisingFiles(wrapper.debtTable, fund.Debt_Table__c) : null;
        fund.Debt_Table_Name__c = wrapper.debtTable != null && wrapper.debtTable.fileName != null && String.isNotBlank(wrapper.debtTable.fileName) ? wrapper.debtTable.fileName : fund.Debt_Table_Name__c;
        fund.Financial_Projections__c = wrapper.financialProjections != null && wrapper.financialProjections.contentVersionId != null && String.isNotBlank(wrapper.financialProjections.contentVersionId) ? uploadFundraisingFiles(wrapper.financialProjections, fund.Financial_Projections__c) : null;
        fund.Financial_Projections_Name__c = wrapper.financialProjections != null && wrapper.financialProjections.fileName != null && String.isNotBlank(wrapper.financialProjections.fileName) ? wrapper.financialProjections.fileName : fund.Financial_Projections_Name__c;
        fund.Due_dilligence_docs__c = wrapper.dueDiligenceDocs != null && wrapper.dueDiligenceDocs.contentVersionId != null && String.isNotBlank(wrapper.dueDiligenceDocs.contentVersionId) ? uploadFundraisingFiles(wrapper.dueDiligenceDocs, fund.Due_dilligence_docs__c) : null;
        fund.Due_dilligence_docs_Name__c = wrapper.dueDiligenceDocs != null && wrapper.dueDiligenceDocs.fileName != null && String.isNotBlank(wrapper.dueDiligenceDocs.fileName) ? wrapper.dueDiligenceDocs.fileName : fund.Due_dilligence_docs_Name__c;
        fund.Founders__c = wrapper.founders != null && wrapper.founders.contentVersionId != null && String.isNotBlank(wrapper.founders.contentVersionId) ? uploadFundraisingFiles(wrapper.founders, fund.Founders__c) : null;
        fund.Founders_Name__c = wrapper.founders != null && wrapper.founders.fileName != null && String.isNotBlank(wrapper.founders.fileName) ? wrapper.founders.fileName : fund.Founders_Name__c;
        fund.Financials__c = wrapper.financials != null && wrapper.financials.contentVersionId != null && String.isNotBlank(wrapper.financials.contentVersionId) ? uploadFundraisingFiles(wrapper.financials, fund.Financials__c) : null;
        fund.Financials_Name__c = wrapper.financials != null && wrapper.financials.fileName != null && String.isNotBlank(wrapper.financials.fileName) ? wrapper.financials.fileName : fund.Financials_Name__c;
        fund.Company__c = wrapper.company != null && wrapper.company.contentVersionId != null && String.isNotBlank(wrapper.company.contentVersionId) ? uploadFundraisingFiles(wrapper.company, fund.Company__c) : null;
        fund.Company_File_Name__c = wrapper.company != null && wrapper.company.fileName != null && String.isNotBlank(wrapper.company.fileName) ? wrapper.company.fileName : fund.Company_File_Name__c;
    }

    @TestVisible
    private static String uploadFundraisingFiles(FileWrapper file, String existingURL) {
        
        String fileUrl = existingURL != null ? existingURL : null;
        if(file.contentVersionId == null && String.isBlank(file.contentVersionId) && String.isBlank(file.fileName)) {
            return null;
        }
        FileUploadController.UploadResult result = FileUploadController.generatePublicURL(file.contentVersionId);
        if(result.success) {
            fileUrl = result.distributionPublicUrl;
        }
        return fileUrl;
    }
    
    @AuraEnabled
    public static ResponseWrapper getFundraisingData(Id userId,  Integer limitSize,
    Integer offsetSize){
        try{
            if (userId == null) {
                return new ResponseWrapper(null, false, 'Account Id is required');
            }
            
            List<Startup__c> relation = [
                        SELECT Id, Teams__c, Account__r.Looking_for_investment__c
                        FROM Startup__c
                        WHERE Account__r.User__c = :userId
                        LIMIT 1
                    ];
            
            if (relation.size() == 0) {
                return new ResponseWrapper(null, false, 'Invalid Organization');
            }
            
            List<Fundraising__c> records = [
                SELECT
                Id,
                RecordType.Name,            
                RecordType.DeveloperName,   
                Amount_of_funds__c,
                Type_of_Fund__c,
                other_funds__c,
                Round__c,
                Name_of_Investor_Org__c,    
                Valuation__c,               
                Fundraising_deck__c,
                Fundraising_deck_Name__c,
                Cap_Table__c,
                Cap_Table_Name__c,
                Debt_Table__c,
                Debt_Table_Name__c,
                Financial_Projections__c,
                Financial_Projections_Name__c,
                Due_dilligence_docs__c,
                Due_dilligence_docs_Name__c,
                Founders__c,
                Founders_Name__c,
                Financials__c,
                Financials_Name__c,
                Company__c,
                Company_File_Name__c,
                Date_As_On__c,
                Is_Active_Fundraising__c
                 FROM Fundraising__c
                WHERE Startup__c = :relation[0].Id
                ORDER BY CreatedDate DESC
                LIMIT :limitSize
                OFFSET :offsetSize
                ];
            if(records.size() == 0) {
                return new ResponseWrapper(null, true, '');
            }
            
            List<FundraisingDataWrapper> response = new List<FundraisingDataWrapper>();
            Boolean isSelf = MosambiUtility.isSelf(userId);
            
            for (Fundraising__c fr : records) {
                FundraisingDataWrapper wrap = new FundraisingDataWrapper();
                wrap.id = fr.Id;
                wrap.recordTypeName         = fr.RecordType.Name;           
                wrap.recordTypeDeveloperName = fr.RecordType.DeveloperName; 
                wrap.amountOfFunds = fr.Amount_of_funds__c;
                wrap.dataAsOn = fr.Date_As_On__c;
                wrap.nameOfInvestorOrg      = fr.Name_of_Investor_Org__c;  
                wrap.valuation              = fr.Valuation__c;              
                wrap.typeOfFund = String.isNotBlank(fr.Type_of_Fund__c) ? fr.Type_of_Fund__c.split(';') : new List<String>();
                wrap.otherFunds = fr.other_funds__c;
                wrap.round = fr.Round__c;
                wrap.fundraisingDeck = fr.Fundraising_deck__c;
                wrap.capTable = fr.Cap_Table__c;
                wrap.debtTable = fr.Debt_Table__c;
                wrap.financialProjections = fr.Financial_Projections__c;
                wrap.dueDiligenceDocs = fr.Due_dilligence_docs__c;
                wrap.founders = fr.Founders__c;
                wrap.financials = fr.Financials__c;
                wrap.company = fr.Company__c;
                
                wrap.fundraisingDeckName = fr.Fundraising_deck_Name__c;
                wrap.capTableName = fr.Cap_Table_Name__c;
                wrap.debtTableName = fr.Debt_Table_Name__c;
                wrap.financialProjectionsName = fr.Financial_Projections_Name__c;
                wrap.dueDiligenceDocsName = fr.Due_dilligence_docs_Name__c;
                wrap.foundersName = fr.Founders_Name__c;
                wrap.financialsName = fr.Financials_Name__c;
                wrap.companyName = fr.Company_File_Name__c;
                
                wrap.isSelf = isSelf;
                wrap.isActiveFundraising = fr.Is_Active_Fundraising__c;
                response.add(wrap);
            }
            ResponseWrapper responseWrapper = new ResponseWrapper(response, true, '');
            responseWrapper.lookingForInvestment = relation[0].Account__r.Looking_for_investment__c;
            return responseWrapper;
        } catch(Exception e){
            return new ResponseWrapper(null, false, 'Internal Server Error'); 
        }
    }
    
     @AuraEnabled
    public static ResponseWrapper getSingleFundraising(Id fundraisingId){
        try{
            if (fundraisingId == null) {
                return new ResponseWrapper(null, false, 'fundraising Id is required');
            }
            
            // Get the latest fundraising record (optional: order by created date)
            List<Fundraising__c> records = [
                SELECT
                Id,
                RecordType.Name,            
                RecordType.DeveloperName,
                Amount_of_funds__c,
                Type_of_Fund__c,
                other_funds__c,
                Round__c,
                Fundraising_deck__c,
                Fundraising_deck_Name__c,
                Cap_Table__c,
                Cap_Table_Name__c,
                Name_of_Investor_Org__c,    
                Valuation__c,
                Debt_Table__c,
                Debt_Table_Name__c,
                Financial_Projections__c,
                Financial_Projections_Name__c,
                Due_dilligence_docs__c,
                Due_dilligence_docs_Name__c,
                Founders__c,
                Founders_Name__c,
                Financials__c,
                Financials_Name__c,
                Company__c,
                Company_File_Name__c,
                Date_As_On__c,
                Is_Active_Fundraising__c,
                Startup__c
                 FROM Fundraising__c
                WHERE Id = :fundraisingId
                ];
            if(records.size() == 0) {
                return new ResponseWrapper(null, true, 'Invalid Fundraising Id');
            }
            
            List<Startup__c> relation = [
                        SELECT Id, Teams__c, Account__r.Looking_for_investment__c
                        FROM Startup__c
                        WHERE Id = :records[0].Startup__c
                LIMIT 1
                ];
            
            if (relation.size() == 0) {
                return new ResponseWrapper(null, false, 'Invalid Organization');
            }
            
            Fundraising__c fr = records[0];
            
            FundraisingDataWrapper wrap = new FundraisingDataWrapper();
            wrap.id = fr.Id;
            wrap.amountOfFunds = fr.Amount_of_funds__c;
            wrap.valuation = fr.Valuation__c;
            wrap.nameOfInvestorOrg = fr.Name_of_Investor_Org__c;
            wrap.recordTypeDeveloperName = fr.RecordType.DeveloperName;
            wrap.recordTypeName = fr.RecordType.Name;
            wrap.dataAsOn = fr.Date_As_On__c;
            wrap.typeOfFund = String.isNotBlank(fr.Type_of_Fund__c) ? fr.Type_of_Fund__c.split(';') : new List<String>();
            wrap.otherFunds = fr.other_funds__c;
            wrap.round = fr.Round__c;
            wrap.fundraisingDeck = fr.Fundraising_deck__c;
            wrap.capTable = fr.Cap_Table__c;
            wrap.debtTable = fr.Debt_Table__c;
            wrap.financialProjections = fr.Financial_Projections__c;
            wrap.dueDiligenceDocs = fr.Due_dilligence_docs__c;
            wrap.founders = fr.Founders__c;
            wrap.financials = fr.Financials__c;
            wrap.company = fr.Company__c;
            
            wrap.fundraisingDeckName = fr.Fundraising_deck_Name__c;
            wrap.capTableName = fr.Cap_Table_Name__c;
            wrap.debtTableName = fr.Debt_Table_Name__c;
            wrap.financialProjectionsName = fr.Financial_Projections_Name__c;
            wrap.dueDiligenceDocsName = fr.Due_dilligence_docs_Name__c;
            wrap.foundersName = fr.Founders_Name__c;
            wrap.financialsName = fr.Financials_Name__c;
            wrap.companyName = fr.Company_File_Name__c;
            wrap.isActiveFundraising = fr.Is_Active_Fundraising__c;
            
            ResponseWrapper responseWrapper = new ResponseWrapper(wrap, true, '');
            responseWrapper.lookingForInvestment = relation[0].Account__r.Looking_for_investment__c;
            return responseWrapper;
        } catch(Exception e){
            IntegrationLogs.logIntegration('FundraisingController.getSingleFundraising method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false,'Internal Server error');
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper syncFundraisingStatus(String userId, Boolean lookingForInvestment){
        try {
            if(userId == null) {
                return new ResponseWrapper(null, false, 'Invalid Data');
            }
            List<Account> acc= [SELECT Id, Looking_for_investment__c FROM Account WHERE User__c =: userId];
            if(acc.size() == 0) {
                return new ResponseWrapper(null, false, 'Invalid Organization');
            }
            
            acc[0].Looking_for_investment__c = lookingForInvestment;
            update acc;
            
            if(!lookingForInvestment) {
                List<Startup__c> startup = [SELECT Id FROM Startup__c WHERE Account__c =: acc[0].Id];
                if(startup.size() > 0) {

                    // fetch Previous_Funding_RT Id to re-tag Current Funding records ──
                    List<RecordType> prevRTList = [
                        SELECT Id FROM RecordType
                        WHERE SObjectType = 'Fundraising__c'
                        AND DeveloperName = 'Previous_Funding_RT'
                        LIMIT 1
                    ];
                    Id previousRTId = prevRTList.isEmpty() ? null : prevRTList[0].Id;
                    // ─────────────────────────────────────────────────────────────────────────────

                    List<Fundraising__c> fundraising = [
                        SELECT Id, Is_Active_Fundraising__c, RecordTypeId, RecordType.DeveloperName
                        FROM Fundraising__c
                        WHERE Startup__c =: startup[0].Id
                    ];
                    for (Fundraising__c fr : fundraising) {
                        fr.Is_Active_Fundraising__c = false;
                        //  re-tag only Current Funding records to Previous Funding RT ──
                        if (previousRTId != null && fr.RecordType.DeveloperName == 'Current_Funding_RT') {
                            fr.RecordTypeId = previousRTId;
                        }
                        // ─────────────────────────────────────────────────────────────────────────
                    }
                    update fundraising;
                }
            }
            return new ResponseWrapper(acc[0].Looking_for_investment__c, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('FundraisingController.updateAccountStatusForFundraising method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return new ResponseWrapper(null, false,'Internal Server error');
        }
    }
    
    private static FundraisingDataWrapper buildDataWrapper(Id fundraisingId) {
        Fundraising__c f = [
            SELECT
                Id,
                RecordType.Name,            
                RecordType.DeveloperName,   
                Amount_of_funds__c, Type_of_Fund__c,other_funds__c, Round__c,
                Name_of_Investor_Org__c,    
                Valuation__c,               
                Fundraising_deck__c, Fundraising_deck_Name__c,
                Cap_Table__c, Cap_Table_Name__c,
                Debt_Table__c, Debt_Table_Name__c,
                Financial_Projections__c, Financial_Projections_Name__c,
                Due_dilligence_docs__c, Due_dilligence_docs_Name__c,
                Founders__c, Founders_Name__c,
                Financials__c, Financials_Name__c,
                Company__c, Company_File_Name__c, Date_As_On__c, Is_Active_Fundraising__c
            FROM Fundraising__c
            WHERE Id = :fundraisingId
            LIMIT 1
        ];
        
        FundraisingDataWrapper wrap = new FundraisingDataWrapper();
        wrap.id = f.Id;
        wrap.recordTypeName          = f.RecordType.Name;           
        wrap.recordTypeDeveloperName = f.RecordType.DeveloperName;  
        wrap.amountOfFunds = f.Amount_of_funds__c;
        wrap.dataAsOn = f.Date_As_On__c;
        wrap.nameOfInvestorOrg       = f.Name_of_Investor_Org__c;  
        wrap.valuation               = f.Valuation__c;              
        wrap.typeOfFund = String.isNotBlank(f.Type_of_Fund__c) ? f.Type_of_Fund__c.split(';') : new List<String>();
        wrap.otherFunds = f.other_funds__c;
        wrap.round = f.Round__c;
        wrap.fundraisingDeck = f.Fundraising_deck__c;
        wrap.fundraisingDeckName = f.Fundraising_deck_Name__c;
        wrap.capTable = f.Cap_Table__c;
        wrap.capTableName = f.Cap_Table_Name__c;
        wrap.debtTable = f.Debt_Table__c;
        wrap.debtTableName = f.Debt_Table_Name__c;
        wrap.financialProjections = f.Financial_Projections__c;
        wrap.financialProjectionsName = f.Financial_Projections_Name__c;
        wrap.dueDiligenceDocs = f.Due_dilligence_docs__c;
        wrap.dueDiligenceDocsName = f.Due_dilligence_docs_Name__c;
        wrap.founders = f.Founders__c;
        wrap.foundersName = f.Founders_Name__c;
        wrap.financials = f.Financials__c;
        wrap.financialsName = f.Financials_Name__c;
        wrap.company = f.Company__c;
        wrap.companyName = f.Company_File_Name__c;
        wrap.isActiveFundraising = f.Is_Active_Fundraising__c;
        return wrap;
        
    }
    
    
    public class FundraisingWrapper {
        
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public Decimal amountOfFunds { get; set; }
        @AuraEnabled public Date dataAsOn { get; set; }
        @AuraEnabled public List<String> typeOfFund { get; set; }
        @AuraEnabled public String otherFunds{get;set;}
        @AuraEnabled public String round { get; set; }
        @AuraEnabled public String userId { get; set; }
        @AuraEnabled public String recordTypeDeveloperName { get; set; } 
        @AuraEnabled public String nameOfInvestorOrg { get; set; }       
        @AuraEnabled public String valuation { get; set; }               
        
        @AuraEnabled public FileWrapper fundraisingDeck { get; set; }
        @AuraEnabled public FileWrapper capTable { get; set; }
        @AuraEnabled public FileWrapper debtTable { get; set; }
        @AuraEnabled public FileWrapper financialProjections { get; set; }
        @AuraEnabled public FileWrapper dueDiligenceDocs { get; set; }
        @AuraEnabled public FileWrapper founders { get; set; }
        @AuraEnabled public FileWrapper financials { get; set; }
        @AuraEnabled public FileWrapper company { get; set; }
    }
    
    
    public class ValidationWrapper {
        @AuraEnabled public Boolean isSuccess;
        @AuraEnabled public String message;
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
    
    public class FundraisingDataWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public Boolean isActiveFundraising;
        @AuraEnabled public String recordTypeName;            
        @AuraEnabled public String recordTypeDeveloperName;   
        @AuraEnabled public Decimal amountOfFunds;
        @AuraEnabled public Date dataAsOn;
        @AuraEnabled public String nameOfInvestorOrg;         
        @AuraEnabled public String valuation;                 
        @AuraEnabled public List<String> typeOfFund;
        @AuraEnabled public String otherFunds;
        @AuraEnabled public String round;
        
        @AuraEnabled public String fundraisingDeck;
        @AuraEnabled public String fundraisingDeckName;
        
        @AuraEnabled public String capTable;
        @AuraEnabled public String capTableName;
        
        @AuraEnabled public String debtTable;
        @AuraEnabled public String debtTableName;
        
        @AuraEnabled public String financialProjections;
        @AuraEnabled public String financialProjectionsName;
        
        @AuraEnabled public String dueDiligenceDocs;
        @AuraEnabled public String dueDiligenceDocsName;
        
        @AuraEnabled public String founders;
        @AuraEnabled public String foundersName;
        
        @AuraEnabled public String financials;
        @AuraEnabled public String financialsName;
        
        @AuraEnabled public String company;
        @AuraEnabled public String companyName;
        
        @AuraEnabled public Boolean isSelf;
        
        @AuraEnabled public ValidationWrapper validation;
    }
    
    
    public class ResponseWrapper {
        @AuraEnabled public Object data {get; set;}
        @AuraEnabled public Boolean success {get; set;}
        @AuraEnabled public String message {get; set;}
        @AuraEnabled public Boolean lookingForInvestment {get; set;}
        
        ResponseWrapper( Object data, Boolean success, String message) {
            this.data = data;
            this.success = success;
            this.message = message;
        }
    }
    
}