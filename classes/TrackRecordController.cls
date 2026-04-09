public without sharing class TrackRecordController {
    
    // ===========================
    // Get Track Record by Id
    // ===========================
    @AuraEnabled
    public static ResponseWrapper getTrackRecords(Id userId, Integer limitSize, Integer offsetSize) {
        try {
            if(userId == null) {
                return (new ResponseWrapper(null, false, 'Invalid Organization'));
            }
            
            List<Investor__c> investor =
                [SELECT Id FROM Investor__c WHERE Account__r.User__c =: userId];
            
            if(investor.isEmpty()) {
                return (new ResponseWrapper(null, false, 'Investor Account Relation not found'));
            }
            
            List<Track_Record__c> trList = [
                SELECT Id,
                Description_of_track_record__c,
                Startup_Name__c,
                Startup_Description__c,
                Domain_3__c,
                Other_Domain__c,
                Website_Link__c,
                Investment_Amount__c,
                Exit_Take__c,
                Exit_Valuation__c,
                Deal_Type__c,
                CAGR_return__c,
                Investment_Stage__c,
                Have_you_exited__c,
                Exit_Year__c,
                Year_of_investment__c,
                Did_you_lead_the_round__c,
                Invested_with_Others__c,
                Money_Valuation__c,
                Logo_Name__c,
                Logo__c
                FROM Track_Record__c
                WHERE Investor__c = :investor[0].Id
                ORDER BY CreatedDate DESC
                LIMIT :limitSize
                OFFSET :offsetSize
                ];
            
            List<TrackRecordWrapper> wrapperList = new List<TrackRecordWrapper>();
            
            for (Track_Record__c tr : trList) {
                wrapperList.add(mapToWrapper(tr));
            }
            
            return new ResponseWrapper(wrapperList, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('TrackRecordController.getTrackRecords method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getSingleTrackRecord(Id trackRecordId) {
        try {
            if(trackRecordId == null) {
                return (new ResponseWrapper(null, false, 'Invalid trackRecord Id'));
            }
            
            List<Track_Record__c> trList = [
                SELECT Id,
                Description_of_track_record__c,
                Startup_Name__c,
                Startup_Description__c,
                Domain_3__c,
                Other_Domain__c,
                Website_Link__c,
                Investment_Amount__c,
                Exit_Take__c,
                Exit_Valuation__c,
                Deal_Type__c,
                CAGR_return__c,
                Investment_Stage__c,
                Have_you_exited__c,
                Exit_Year__c,
                Year_of_investment__c,
                Did_you_lead_the_round__c,
                Invested_with_Others__c,
                Money_Valuation__c,
                Logo_Name__c,
                Logo__c
                FROM Track_Record__c
                WHERE Id = :trackRecordId
                ];
            
            if(trList.isEmpty()) {
                return (new ResponseWrapper(null, false, 'Track Record not found'));
            }
            
            return new ResponseWrapper(mapToWrapper(trList[0]), true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('TrackRecordController.getSingleTrackRecord method', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server error'));
        }
    }
    
    // ===========================
    // Create Track Record
    // ===========================
    @AuraEnabled
    public static ResponseWrapper saveTrackRecord(TrackRecordWrapper wrapper) {
        try {
            if(wrapper == null){
                return (new ResponseWrapper(null, false, 'Invalid data'));
            }
            
            if(wrapper.userId == null){
                return (new ResponseWrapper(null, false, 'Invalid Organizationr'));
            }
            
            Boolean isSelf = MosambiUtility.isSelf(wrapper.userId);
            
            List<Investor__c> investor =
                [SELECT Id, Teams__c FROM Investor__c
                 WHERE Account__r.User__c =: wrapper.userId];
            
            if(investor.size() == 0){
                return (new ResponseWrapper(null, false, 'Invalid Organization'));
            }
            
            Track_Record__c tr = wrapper.id != null
                ? [SELECT Id, Investor__c,
                   Description_of_track_record__c,
                   Startup_Name__c,
                   Startup_Description__c,
                   Domain_3__c,
                   Other_Domain__c,
                   Website_Link__c,
                   Investment_Amount__c,
                   Exit_Take__c,
                   Exit_Valuation__c,
                   Deal_Type__c,
                   CAGR_return__c,
                   Investment_Stage__c,
                   Exit_Year__c,
                   Have_you_exited__c,
                   Year_of_investment__c,
                   Did_you_lead_the_round__c,
                   Logo__c,
                   Logo_Name__c,
                   Money_Valuation__c,
                   Invested_with_Others__c
                   FROM Track_Record__c
                   WHERE Id = :wrapper.id
                   LIMIT 1]
                : new Track_Record__c();
            
            mapToTrackRecord(wrapper, tr, investor[0].Id);
            
            upsert tr;
            
            return new ResponseWrapper(mapToWrapper(tr), true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('TrackRecordController.saveTrackRecord method', e.getMessage());
            return (new ResponseWrapper(null, false, 'Internal Server error'));
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getPicklists() {
        try {
            Map<String, List<String>> result = new Map<String, List<String>>();
            
            Schema.DescribeSObjectResult objDescribe =
                Track_Record__c.SObjectType.getDescribe();
            
            Map<String, Schema.SObjectField> fields = objDescribe.fields.getMap();
            
            result.put('Domain_3__c', getPicklistValues(fields.get('Domain_3__c')));
            result.put('Deal_Type__c', getPicklistValues(fields.get('Deal_Type__c')));
            result.put('Investment_Stage__c', getPicklistValues(fields.get('Investment_Stage__c')));
            
            return new ResponseWrapper(result, true, '');
        } catch (Exception e) {
            return (new ResponseWrapper(null, false, 'Internal Server error'));
        }
    }
    
    private static List<String> getPicklistValues(Schema.SObjectField field) {
        List<String> values = new List<String>();
        for (Schema.PicklistEntry pe : field.getDescribe().getPicklistValues()) {
            if (pe.isActive()) {
                values.add(pe.getValue());
            }
        }
        return values;
    }
    
    // ===========================
    // Helper method: Map SObject -> Wrapper
    // ===========================
    private static TrackRecordWrapper mapToWrapper(Track_Record__c tr) {
        TrackRecordWrapper wrapper = new TrackRecordWrapper();
        wrapper.id = tr.Id;
        wrapper.trackRecordDescription = tr.Description_of_track_record__c;
        wrapper.startupName = tr.Startup_Name__c;
        wrapper.startupDescription = tr.Startup_Description__c;
        wrapper.domain = tr.Domain_3__c != null ? tr.Domain_3__c.split(';') : new List<String>();
        wrapper.otherDomain = tr.Other_Domain__c;
        wrapper.website = tr.Website_Link__c;
        wrapper.investmentAmount = tr.Investment_Amount__c;
        wrapper.exitTake = tr.Exit_Take__c;
        wrapper.exitValuation = tr.Exit_Valuation__c;
        wrapper.dealType = tr.Deal_Type__c;
        wrapper.cagr = tr.CAGR_return__c;
        wrapper.investmentYear = String.valueOf(tr.Year_of_investment__c);
        wrapper.investmentStage = tr.Investment_Stage__c;
        wrapper.exited = tr.Have_you_exited__c;
        wrapper.exitYear = tr.Exit_Year__c != null ? String.valueOf(tr.Exit_Year__c) : null;
        wrapper.ledRound = tr.Did_you_lead_the_round__c;
        wrapper.coInvested = tr.Invested_with_Others__c;
        wrapper.valuation = String.valueOf(tr.Money_Valuation__c);
        wrapper.logoName = tr.Logo_Name__c;
        wrapper.logoURL = tr.Logo__c;
        return wrapper;
    }
    
    // ===========================
    // Helper method: Map Wrapper -> SObject
    // ===========================
    private static void mapToTrackRecord(TrackRecordWrapper wrapper, Track_Record__c tr, Id investorId) {
        tr.Description_of_track_record__c = wrapper.trackRecordDescription;
        tr.Investor__c = investorId;
        tr.Name = wrapper.startupName;
        tr.Startup_Name__c = wrapper.startupName;
        tr.Startup_Description__c = wrapper.startupDescription;
        tr.Domain_3__c = wrapper.domain != null ? String.join(wrapper.domain, ';') : null;
        tr.Other_Domain__c = wrapper.otherDomain;
        tr.Website_Link__c = wrapper.website;
        tr.Investment_Amount__c = wrapper.investmentAmount;
        tr.Exit_Take__c = wrapper.exitTake;
        tr.Exit_Valuation__c = wrapper.exitValuation;
        tr.Deal_Type__c = wrapper.dealType;
        tr.CAGR_return__c = wrapper.cagr;
        if(wrapper.investmentYear != null){
            tr.Year_of_investment__c = wrapper.investmentYear;
        } else {
            tr.Year_of_investment__c = null;
        }
        tr.Investment_Stage__c = wrapper.investmentStage;
        tr.Have_you_exited__c = wrapper.exited;
        if(wrapper.exitYear != null){
            tr.Exit_Year__c = wrapper.exitYear;
        } else {
            tr.Exit_Year__c = null;
        }
        tr.Did_you_lead_the_round__c = wrapper.ledRound;
        tr.Invested_with_Others__c = wrapper.coInvested;
        tr.Money_Valuation__c = wrapper.valuation != null ? Decimal.valueOf(wrapper.valuation) : null;
        if(wrapper.logo != null && !String.isBlank(wrapper.logo.fileName) && !String.isBlank(wrapper.logo.contentVersionId)) {
            FileUploadController.UploadResult result = FileUploadController.generatePublicURL(wrapper.logo.contentVersionId);
            tr.Logo__c = result.distributionPublicUrl;
            tr.Logo_Name__c = wrapper.logo.fileName;
        }
    }
    
    public class ResponseWrapper {
        @AuraEnabled public Object data {get; set;}
        @AuraEnabled public Boolean success {get; set;}
        @AuraEnabled public String message {get; set;}
        
        ResponseWrapper(Object data, Boolean success, String message) {
            this.data = data;
            this.success = success;
            this.message = message;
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
    
    public class TrackRecordWrapper {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public Id userId { get; set; }
        @AuraEnabled public String trackRecordDescription { get; set; }
        @AuraEnabled public String startupName { get; set; }
        @AuraEnabled public String startupDescription { get; set; }
        @AuraEnabled public List<String> domain { get; set; }
        @AuraEnabled public String otherDomain { get; set; }
        @AuraEnabled public String website { get; set; }
        @AuraEnabled public Decimal investmentAmount { get; set; }
        @AuraEnabled public String valuation { get; set; }
        @AuraEnabled public String dealType { get; set; }
        @AuraEnabled public Decimal exitTake { get; set; }
        @AuraEnabled public String exitValuation { get; set; }
        @AuraEnabled public String cagr { get; set; }
        @AuraEnabled public String investmentYear { get; set; }
        @AuraEnabled public String investmentStage { get; set; }
        @AuraEnabled public Boolean exited { get; set; }
        @AuraEnabled public String exitYear { get; set; }
        @AuraEnabled public Boolean ledRound { get; set; }
        @AuraEnabled public Boolean coInvested { get; set; }
        @AuraEnabled public FileWrapper logo { get; set; }
        @AuraEnabled public String logoName { get; set; }
        @AuraEnabled public String logoURL { get; set; }
    }
}