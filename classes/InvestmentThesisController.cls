public without sharing class InvestmentThesisController {
   
    @AuraEnabled
    public static ResponseWrapper saveInvestmentThesis(InvestmentThesisWrapper req) {
        try {
            if (req == null) {
                return new ResponseWrapper(null, false, 'Request cannot be null');
            }
           
            if(req.userId == null) {
                return new ResponseWrapper(null, false, 'Invalid Organization');
            }
           
            Boolean isSelf = MosambiUtility.isSelf(req.userId);
            if(!isSelf) {
                return new ResponseWrapper(null, false, 'You are not authorized to perform this action');
            }
           
            Investment_Thesis__c thesis;
           
            if (req.id != null) {
                thesis = [
                    SELECT Id,
                    Name,
                    Description_of_Investment_Thesis__c,
                    Startup_Lifecycle_Stage__c,
                    Climate_Tech_Domain_3__c,
                    Investment_Countries__c,
                    Preferred_deal_size__c,
                    Interested_in_Syndicates__c,
                    Prefer_to_Lead_Rounds__c,
                    Open_to_Follow_On_Funding__c,
                    Founder_Type__c,
                    Other_Type_of_Founders__c,
                    Beyond_Capital_Support_For_Startup__c,
                    Other_Support_Offered_to_Startup__c
                    FROM Investment_Thesis__c
                    WHERE Id = :req.id
                    LIMIT 1
                ];
            } else {
                thesis = new Investment_Thesis__c();
            }
           
            thesis.Description_of_Investment_Thesis__c = req.description;
            thesis.Startup_Lifecycle_Stage__c = req.startupLifecycle;
            thesis.Founder_Type__c = req.founderType;
            thesis.Other_Type_of_Founders__c = req.founderType == 'Other' ? req.otherFounderType : null;
           
            thesis.Climate_Tech_Domain_3__c =
                req.climateTechSectors == null ? null : String.join(req.climateTechSectors, ';');
           
            thesis.Investment_Countries__c =
                req.investmentCountries == null ? null : String.join(req.investmentCountries, ';');
           
            thesis.Beyond_Capital_Support_For_Startup__c =
                req.supportBeyondCapital == null ? null : String.join(req.supportBeyondCapital, ';');

            thesis.Other_Support_Offered_to_Startup__c =
                (req.supportBeyondCapital != null && req.supportBeyondCapital.contains('Other'))
                ? req.otherSupportBeyondCapital : null;
           
            thesis.Interested_in_Syndicates__c = req.interestedInSyndicates;
            thesis.Prefer_to_Lead_Rounds__c = req.preferLeadRounds;
            thesis.Open_to_Follow_On_Funding__c = req.openToFollowOnFunding;
           
            thesis.Preferred_deal_size__c = req.preferredDealSize;
           
            if (req.userId != null) {
                List<Investor__c> investors = [
                    SELECT Id
                    FROM Investor__c
                    WHERE Account__r.User__c = :req.userId
                    LIMIT 1
                ];
                if (!investors.isEmpty()) {
                    thesis.Investor__c = investors[0].Id;
                }
            }
           
            InvestmentThesisWrapper response;
            if (req.id == null){
                insert thesis;
                thesis = [
                    SELECT Id, Name,
                    Description_of_Investment_Thesis__c,
                    Startup_Lifecycle_Stage__c,
                    Climate_Tech_Domain_3__c,
                    Investment_Countries__c,
                    Preferred_deal_size__c,           
                    Interested_in_Syndicates__c,
                    Prefer_to_Lead_Rounds__c,
                    Open_to_Follow_On_Funding__c,
                    Founder_Type__c,
                    Other_Type_of_Founders__c,
                    Beyond_Capital_Support_For_Startup__c,
                    Other_Support_Offered_to_Startup__c
                    FROM Investment_Thesis__c
                    WHERE Id = :thesis.Id
                    LIMIT 1
                ];
                response = new InvestmentThesisWrapper(thesis);
                response.funds = new List<ActiveFundsController.ActiveFundsWrapper>();
            } else {
                update thesis;
                thesis = [
                    SELECT Id, Name,
                    Description_of_Investment_Thesis__c,
                    Startup_Lifecycle_Stage__c,
                    Climate_Tech_Domain_3__c,
                    Investment_Countries__c,
                    Preferred_deal_size__c,           
                    Interested_in_Syndicates__c,
                    Prefer_to_Lead_Rounds__c,
                    Open_to_Follow_On_Funding__c,
                    Founder_Type__c,
                    Other_Type_of_Founders__c,
                    Beyond_Capital_Support_For_Startup__c,
                    Other_Support_Offered_to_Startup__c
                    FROM Investment_Thesis__c
                    WHERE Id = :thesis.Id
                    LIMIT 1
                ];
                response = new InvestmentThesisWrapper(thesis);
               
                List<Id> thesisIds = new List<Id>();
                thesisIds.add(thesis.id);
               
                ActiveFundsController.ResponseWrapper res = ActiveFundsController.getActiveFund(thesisIds);
                List<ActiveFundsController.ActiveFundsWrapper> funds = (res != null && res.success == true && res.data != null)
                    ? (List<ActiveFundsController.ActiveFundsWrapper>) res.data
                    : new List<ActiveFundsController.ActiveFundsWrapper>();
                Map<Id, List<ActiveFundsController.ActiveFundsWrapper>> mapThesisToFunds = new Map<Id, List<ActiveFundsController.ActiveFundsWrapper>>();
               
                for(ActiveFundsController.ActiveFundsWrapper fund: funds) {
                    if(!mapThesisToFunds.containsKey(fund.parentId)) {
                        mapThesisToFunds.put(fund.parentId, new List<ActiveFundsController.ActiveFundsWrapper>());
                    }
                    mapThesisToFunds.get(fund.parentId).add(fund);
                }
               
                response.funds = mapThesisToFunds.containsKey(response.id)
                    ? mapThesisToFunds.get(response.id)
                    : new List<ActiveFundsController.ActiveFundsWrapper>();
            }
           
            return new ResponseWrapper(response, true, '');
           
        } catch (Exception e) {
            IntegrationLogs.logIntegration('InvestmentThesisController.saveInvestmentThesis method', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
   
   
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getStartupLifecycleOptions() {
        try {
            return new ResponseWrapper(getPicklistOptions(Investment_Thesis__c.Startup_Lifecycle_Stage__c), true, '');
        } catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
   
   
   
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getFounderTypeOptions() {
        try {
            return new ResponseWrapper(getPicklistOptions(Investment_Thesis__c.Founder_Type__c), true, '');
        } catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
   
   
   
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getClimateTechOptions() {
        try {
            return new ResponseWrapper(getPicklistOptions(Investment_Thesis__c.Climate_Tech_Domain_3__c), true, '');
        } catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
   
   
   
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getCountryOptions() {
        try {
            return new ResponseWrapper(getPicklistOptions(Investment_Thesis__c.Investment_Countries__c), true, '');
        } catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
   
   
   
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getSupportOptions() {
        try {
            return new ResponseWrapper(getPicklistOptions(Investment_Thesis__c.Beyond_Capital_Support_For_Startup__c), true, '');
        } catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
   
   
   
    private static List<Map<String, String>> getPicklistOptions(
        Schema.SObjectField fieldRef
    ) {
        List<Map<String, String>> options = new List<Map<String, String>>();
       
        for (Schema.PicklistEntry ple :
        fieldRef.getDescribe().getPicklistValues()) {
           
            if (ple.isActive()) {
                options.add(new Map<String, String>{
                    'label' => ple.getLabel(),
                    'value' => ple.getValue()
                });
            }
        }
        return options;
    }
   
    @AuraEnabled
    public static ResponseWrapper getInvestmentThesis(
        String userId
    ) {
        try {
            if (String.isBlank(userId)) {
                return new ResponseWrapper(null,false,'');
            }
           
            List<Investor__c> investors = [
                SELECT Id, Teams__c
                FROM Investor__c
                WHERE Account__r.User__c = :userId
                LIMIT 1
            ];
           
            if (investors.isEmpty()) {
                return new ResponseWrapper(null,false,'Invalid Organization');
               
            }
           
            List<Investment_Thesis__c> theses = [
                SELECT
                    Id,
                    Name,
                    Description_of_Investment_Thesis__c,
                    Startup_Lifecycle_Stage__c,
                    Climate_Tech_Domain_3__c,
                    Investment_Countries__c,
                    Preferred_deal_size__c,
                    Interested_in_Syndicates__c,
                    Prefer_to_Lead_Rounds__c,
                    Open_to_Follow_On_Funding__c,
                    Founder_Type__c,
                    Other_Type_of_Founders__c,
                    Beyond_Capital_Support_For_Startup__c,
                    Other_Support_Offered_to_Startup__c
                FROM Investment_Thesis__c
                WHERE Investor__c = :investors[0].Id
                ORDER BY CreatedDate DESC
                LIMIT 1
                ];
 
            if(theses.size() == 0) {
                return new ResponseWrapper(null,true,'');
            }
           
            List<Id> thesisIds = new List<Id>();
            for(Investment_Thesis__c thesis: theses) {
                thesisIds.add(thesis.Id);
            }
           
            ActiveFundsController.ResponseWrapper res = ActiveFundsController.getActiveFund(thesisIds);
            List<ActiveFundsController.ActiveFundsWrapper> funds = res.success == true && res.data != null? (List<ActiveFundsController.ActiveFundsWrapper>) res.data : new List<ActiveFundsController.ActiveFundsWrapper>();
            Map<Id, List<ActiveFundsController.ActiveFundsWrapper>> mapThesisToFunds = new Map<Id, List<ActiveFundsController.ActiveFundsWrapper>>();
           
            for(ActiveFundsController.ActiveFundsWrapper fund: funds) {
                if(!mapThesisToFunds.containsKey(fund.parentId)) {
                    mapThesisToFunds.put(fund.parentId, new List<ActiveFundsController.ActiveFundsWrapper>());
                }
                mapThesisToFunds.get(fund.parentId).add(fund);
            }
           
            List<InvestmentThesisWrapper> response = new List<InvestmentThesisWrapper>();
            for (Investment_Thesis__c it : theses) {
                response.add(new InvestmentThesisWrapper(it));
            }
           
            for (InvestmentThesisWrapper it : response) {
                it.funds = mapThesisToFunds.get(it.id);
            }
            return new ResponseWrapper(response,true,'');
        } catch (Exception e) {
            return new ResponseWrapper(null, false,'Internal Server error');
        }
    }
   
   
    public class InvestmentThesisWrapper {
        @AuraEnabled public String description{get;set;}
        @AuraEnabled public String startupLifecycle{get;set;}
        @AuraEnabled public List<String> climateTechSectors{get;set;}
        @AuraEnabled public List<String> investmentCountries{get;set;}
        @AuraEnabled public String  preferredDealSize{get;set;}
        @AuraEnabled public Boolean interestedInSyndicates{get;set;}
        @AuraEnabled public Boolean preferLeadRounds{get;set;}
        @AuraEnabled public String founderPreference{get;set;}
        @AuraEnabled public Boolean openToFollowOnFunding{get;set;}
        @AuraEnabled public List<String> supportBeyondCapital{get;set;}
        @AuraEnabled public Id id{get;set;}
        @AuraEnabled public String name{get;set;}
        @AuraEnabled public String userId{get;set;}
        @AuraEnabled public String founderType{get;set;}
        @AuraEnabled public String otherFounderType{get;set;}
        @AuraEnabled public String otherSupportBeyondCapital{get;set;}
        @AuraEnabled public List<ActiveFundsController.ActiveFundsWrapper> funds {get;set;}
       
       
        public InvestmentThesisWrapper(){}
       
       
        public InvestmentThesisWrapper(Investment_Thesis__c it) {
            this.description = it.Description_of_Investment_Thesis__c;
            this.startupLifecycle = it.Startup_Lifecycle_Stage__c;
           
            this.climateTechSectors = splitMultiSelect(it.Climate_Tech_Domain_3__c);
            this.supportBeyondCapital = splitMultiSelect(it.Beyond_Capital_Support_For_Startup__c);
            this.investmentCountries = splitMultiSelect(it.Investment_Countries__c);
           
            this.preferredDealSize = it.Preferred_deal_size__c;
           
            this.interestedInSyndicates = it.Interested_in_Syndicates__c;
            this.preferLeadRounds = it.Prefer_to_Lead_Rounds__c;
            this.openToFollowOnFunding = it.Open_to_Follow_On_Funding__c;
           
            this.founderType = it.Founder_Type__c;
            this.otherFounderType = it.Other_Type_of_Founders__c;
            this.otherSupportBeyondCapital = it.Other_Support_Offered_to_Startup__c;
            this.id = it.Id;
            this.name = it.Name;
        }
       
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
   
    private static List<String> splitMultiSelect(String value) {
        return String.isBlank(value) ? new List<String>() : value.split(';');
    }
   
    private static List<String> splitText(String value) {
        return String.isBlank(value) ? new List<String>() : value.split(',');
    }
}