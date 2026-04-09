public with sharing class ActiveFundsController {


    public static ResponseWrapper getActiveFund(List<Id> thesisIds) {
        try {
            List<Active_Funds__c> fund = [
                SELECT Id, Fund_Description__c, Fund_Manager__c, Description_of_Fund_Manager__c,
                       Fund_size__c, Average_Cheque_size__c, Requirements_list__c, Startup_Lifecycle_Stage__c,Geography_Focus__c,
                       Focus_of_fund_Domain_3__c, Countries_of_Investment__c, Preferred_Deal_Size__c,
                       Inviting_other_investors__c, Deal_Type__c, Investment_Thesis__c, Startups_Apply_for_Fund_Link__c, About_Active_Funds__c
                FROM Active_Funds__c
                WHERE Investment_Thesis__c IN :thesisIds
            ];

            if(fund.size() == 0) {
               return new ResponseWrapper(null,true,'No funds found');
            }

            Set<Id> fundIds = new Set<Id>();
            for (Active_Funds__c f : fund) {
                fundIds.add(f.Id);
            }

            Map<Id, Set<String>> fundCountryMap = new Map<Id, Set<String>>();
            for (ContactPointAddress cpa : [SELECT Active_Funds__c, CountryCode FROM ContactPointAddress WHERE Active_Funds__c IN :fundIds]) {
                if (String.isNotBlank(cpa.CountryCode)) {

                    if (!fundCountryMap.containsKey(cpa.Active_Funds__c)) {
                        fundCountryMap.put(cpa.Active_Funds__c, new Set<String>());
                    }

                    fundCountryMap.get(cpa.Active_Funds__c).add(cpa.CountryCode.trim());
                }
            }


            List<ActiveFundsWrapper> funds = new List<ActiveFundsWrapper>();
            for(Active_Funds__c f: fund) {
                List<String> countries = new List<String>();

                if (fundCountryMap.containsKey(f.Id)) {
                    countries.addAll(fundCountryMap.get(f.Id));
                    countries.sort();
                }

                ActiveFundsWrapper fundWrapper = mapToWrapper(f);
                fundWrapper.investmentCountries = countries;
                funds.add(fundWrapper);
            }

            List<User> con= [SELECT Contact.Approval_Status__c FROM user Where id=:UserInfo.getUserId()];
            Boolean isApproved;
            if(!con.isEmpty()){
                if(con[0].Contact.Approval_Status__c=='Approved'){
                    isApproved = true;
                }
            }

            return new ResponseWrapper(funds,true,'');

        } catch (Exception e) {
            IntegrationLogs.logIntegration('ActiveFundsController.getActiveFund', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }



    @AuraEnabled
    public static ResponseWrapper saveActiveFund(ActiveFundsWrapper wrapper) {
        try{
            
            if (wrapper == null) {
                return new ResponseWrapper(null, false, 'Invalid input');
            }

            if (wrapper.parentId == null ||
                [SELECT Id FROM Investment_Thesis__c WHERE Id = :wrapper.parentId LIMIT 1].isEmpty()) {
                    return new ResponseWrapper(null, false, 'Invalid Investment Thesis parent Id.');
                }

            Active_Funds__c fund;

            if (wrapper.id != null) {
                fund = [
                    SELECT Id, Fund_Description__c, Fund_Manager__c,
                    Description_of_Fund_Manager__c,
                    Fund_size__c, Average_Cheque_size__c,
                    Requirements_list__c,
                    Startup_Lifecycle_Stage__c,
                    Focus_of_fund_Domain_3__c,
                    Countries_of_Investment__c,
                    Preferred_Deal_Size__c,
                    Geography_Focus__c,
                    Inviting_other_investors__c,
                    Deal_Type__c,
                    Investment_Thesis__c,
                    Startups_Apply_for_Fund_Link__c,
                    About_Active_Funds__c
                    FROM Active_Funds__c
                    WHERE Id = :wrapper.id
                    LIMIT 1
                ];
            } else {
                fund = new Active_Funds__c();
                fund.Investment_Thesis__c = wrapper.parentId;
            }

            fund.Fund_Description__c = wrapper.fundDescription;
            fund.Fund_Manager__c = wrapper.fundManagers;
            fund.Description_of_Fund_Manager__c = wrapper.fundManagerDescription;
            fund.Fund_size__c = wrapper.fundSize;
            fund.Average_Cheque_size__c = wrapper.averageChequeSize;
            fund.Requirements_list__c = wrapper.requirements;
            fund.Startup_Lifecycle_Stage__c = wrapper.startupLifecycle;
            fund.Focus_of_fund_Domain_3__c =
                (wrapper.fundFocus != null && wrapper.fundFocus.size() > 0)
                ? wrapper.fundFocus[0] : null;

            fund.Preferred_Deal_Size__c = wrapper.preferredDealSize;
            fund.Geography_Focus__c = wrapper.geographyFocus;
            fund.Inviting_other_investors__c = wrapper.invitingOtherInvestors;
            fund.Deal_Type__c = wrapper.dealType;
            fund.Startups_Apply_for_Fund_Link__c = wrapper.applyLink;
            fund.About_Active_Funds__c = wrapper.aboutActiveFunds;

            upsert fund;

            if (wrapper.investmentCountries != null) {

                List<ContactPointAddress> existingCPAs = [
                    SELECT Id, CountryCode
                    FROM ContactPointAddress
                    WHERE Active_Funds__c = :fund.Id
                ];

                Set<String> incomingCountries = new Set<String>();
                for (String c : wrapper.investmentCountries) {
                    if (String.isNotBlank(c)) {
                        incomingCountries.add(c.trim());
                    }
                }

                Set<String> existingCountries = new Set<String>();
                for (ContactPointAddress cpa : existingCPAs) {
                    if (String.isNotBlank(cpa.CountryCode)) {
                        existingCountries.add(cpa.CountryCode.trim());
                    }
                }

                List<ContactPointAddress> toInsert = new List<ContactPointAddress>();
                List<ContactPointAddress> toDelete = new List<ContactPointAddress>();

                for (String country : incomingCountries) {
                    if (!existingCountries.contains(country)) {
                        ContactPointAddress newCPA = new ContactPointAddress();
                        newCPA.Name = country;
                        newCPA.Active_Funds__c = fund.Id;
                        newCPA.CountryCode = country;
                        toInsert.add(newCPA);
                    }
                }

                for (ContactPointAddress cpa : existingCPAs) {
                    if (!incomingCountries.contains(cpa.CountryCode)) {
                        toDelete.add(cpa);
                    }
                }

                if (!toInsert.isEmpty()) insert toInsert;
                if (!toDelete.isEmpty()) delete toDelete;
            }
            fund = [
                SELECT Id,
                       Fund_Description__c,
                       Fund_Manager__c,
                       Description_of_Fund_Manager__c,
                       Fund_size__c,
                       Average_Cheque_size__c,
                       Requirements_list__c,
                       Startup_Lifecycle_Stage__c,
                       Focus_of_fund_Domain_3__c,
                       Countries_of_Investment__c,
                       Preferred_Deal_Size__c,
                       Geography_Focus__c,
                       Inviting_other_investors__c,
                       Deal_Type__c,
                       Investment_Thesis__c,
                       Startups_Apply_for_Fund_Link__c,
                       About_Active_Funds__c
                FROM Active_Funds__c
                WHERE Id = :fund.Id
                LIMIT 1
            ];

            ActiveFundsWrapper currentFund = mapToWrapper(fund);
            currentFund.investmentCountries = wrapper.investmentCountries;
            return new ResponseWrapper(currentFund, true, '');

        }
        catch(Exception e){
            IntegrationLogs.logIntegration('ActiveFundsController.saveActiveFund', e.getMessage());
            
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
        
    }
    @AuraEnabled
    public static ResponseWrapper getDealType(){
        try{
            List<String> dealType = MosambiUtility.getPicklistValues('Active_Funds__c', 'Deal_Type__c');
            return new ResponseWrapper(dealType,true,'');
        }
        catch(Exception e){
             IntegrationLogs.logIntegration('ActiveFundsController.getDealType', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
        
    }

    public class ActiveFundsWrapper {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String fundDescription { get; set; }
        @AuraEnabled public String fundManagers { get; set; }
        @AuraEnabled public String fundManagerDescription { get; set; }
        @AuraEnabled public Decimal fundSize { get; set; }
        @AuraEnabled public String averageChequeSize { get; set; }
        @AuraEnabled public String requirements { get; set; }
        @AuraEnabled public String startupLifecycle { get; set; }
        @AuraEnabled public List<String> fundFocus { get; set; }
        @AuraEnabled public List<String> investmentCountries { get; set; }
        @AuraEnabled public String preferredDealSize { get; set; }
        @AuraEnabled public String geographyFocus { get; set; }
        @AuraEnabled public Boolean invitingOtherInvestors { get; set; }
        @AuraEnabled public String dealType { get; set; }
        @AuraEnabled public String applyLink { get; set; }
        @AuraEnabled public Id parentId { get; set; }
        @AuraEnabled public String aboutActiveFunds { get; set; }
    }

    private static ActiveFundsWrapper mapToWrapper(Active_Funds__c fund) {
        ActiveFundsWrapper wrapper = new ActiveFundsWrapper();
        wrapper.id = fund.Id;
        wrapper.fundDescription = fund.Fund_Description__c;
        wrapper.fundManagers = fund.Fund_Manager__c;
        wrapper.fundManagerDescription = fund.Description_of_Fund_Manager__c;
        wrapper.fundSize = fund.Fund_size__c;
        wrapper.averageChequeSize = fund.Average_Cheque_size__c;
        wrapper.requirements = fund.Requirements_list__c;
        wrapper.startupLifecycle = fund.Startup_Lifecycle_Stage__c;
        wrapper.fundFocus = (fund.Focus_of_fund_Domain_3__c != null) ? new List<String>{fund.Focus_of_fund_Domain_3__c} : new List<String>();
        wrapper.preferredDealSize = fund.Preferred_Deal_Size__c;
        wrapper.geographyFocus = fund.Geography_Focus__c; 
        wrapper.invitingOtherInvestors = fund.Inviting_other_investors__c;
        wrapper.dealType = fund.Deal_Type__c;
        wrapper.applyLink = fund.Startups_Apply_for_Fund_Link__c;
        wrapper.parentId = fund.Investment_Thesis__c;
        wrapper.aboutActiveFunds = fund.About_Active_Funds__c;
        return wrapper;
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