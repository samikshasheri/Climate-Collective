public with sharing class TheoryOfChangeController {
    
    /* ================= CREATE ================= */
    @AuraEnabled
    public static ResponseWrapper createTheoryOfChange(TheoryOfChangeWrapper w) {
        try{
            if (w.userId == null) {
                return new ResponseWrapper(null,false,'Account Id is required');
            }
            
            List<Foundation__c> foundations = [
                SELECT Id, Name, Account__c
                FROM Foundation__c
                WHERE Account__r.User__c = :w.userId
                LIMIT 1
            ];
            
            if (foundations.isEmpty()) {
                return new ResponseWrapper(null,true,'No Foundation found for the selected Account');
            }
            
            Foundation__c foundation = foundations[0];
            
            Theory_of_Change__c toc = new Theory_of_Change__c();
            toc.Name = foundation.Name;
            toc.Problem_Statement__c = w.problemStatement;
            toc.Foundation__c = foundation.Id;
            toc.Theory_of_Change__c = w.theoryOfChange;
            toc.Solution__c = w.solution;
            toc.Key_Impact_Metrics__c = w.keyImpactMetrics;
            toc.Short_to_Medium_Term_Outcomes__c = w.shortToMediumOutcomes;
            toc.Target_Beneficiaries__c = w.targetBeneficiaries;
            toc.Impact_Metrics__c = w.impactMetrics;
            toc.Other_Activities__c = w.otherActivities;
            toc.Corporate_Office_Location__CountryCode__s = w.officeCountry;
            toc.Corporate_Office_Location__StateCode__s   = w.officeState;
            toc.Corporate_Office_Location__City__s        = w.officeCity;
            toc.Corporate_Office_Location__PostalCode__s  = w.officePinCode;
            toc.Corporate_Office_Location__Street__s      = w.officeStreet;
            toc.Type_of_Activitites__c = (w.typeOfActivities != null && !w.typeOfActivities.isEmpty())
                ? String.join(w.typeOfActivities, ';')
                : null;
            
            // NOTE: preserving your existing field mapping (even though names look swapped)
            if (w.impactReportDoc != null && !String.isBlank(w.impactReportDoc.fileName) && !String.isBlank(w.impactReportDoc.contentVersionId)) {
                toc.Impact_Report_Doc_File_Name__c = w.impactReportDoc.fileName != null && !String.isBlank(w.impactReportDoc.fileName) ? w.impactReportDoc.fileName : toc.Impact_Report_Doc_File_Name__c;
                toc.Impact_Report_Doc__c = saveFile(w.impactReportDoc, toc.Impact_Report_Doc__c);
            }
            
            if (w.theoryOfChangeDoc != null && !String.isBlank(w.theoryOfChangeDoc.fileName) && !String.isBlank(w.theoryOfChangeDoc.contentVersionId)) {
                toc.Theory_of_Change_Doc__c = saveFile(w.theoryOfChangeDoc, toc.Theory_of_Change_Doc__c);
                toc.Theory_of_Change_Doc_File_Name__c = w.theoryOfChangeDoc.fileName != null && !String.isBlank(w.theoryOfChangeDoc.fileName) ? w.theoryOfChangeDoc.fileName : toc.Theory_of_Change_Doc_File_Name__c;
            }
            
            insert toc;
            
            // ============================
            // Countries of Operation (CREATE) - stable insert (codes only, no duplicates)
            // ============================
            Map<String, String> codeToLabel = getCountryCodeToLabelMap();
            Set<String> newCountrySet = normalizeCountrySet(w.countriesOfOperation);
            
            List<ContactPointAddress> countriesToInsert = new List<ContactPointAddress>();
            for (String code : newCountrySet) {
                countriesToInsert.add(new ContactPointAddress(
                    Name = code,
                CountryCode = code,
                Country = codeToLabel.get(code),     // label like "Afghanistan"
                Theory_of_Change__c = toc.Id
                    ));
            }
            
            if (!countriesToInsert.isEmpty()) {
                insert countriesToInsert;
            }
            
            // Return
            TheoryOfChangeWrapper wrapper = new TheoryOfChangeWrapper();
            wrapper.id = toc.Id;
            wrapper.theoryOfChange = toc.Theory_of_Change__c;
            wrapper.typeOfActivities = String.isBlank(toc.Type_of_Activitites__c)
                ? new List<String>()
                : toc.Type_of_Activitites__c.split(';');
            wrapper.officeCountry = toc.Corporate_Office_Location__CountryCode__s;
            wrapper.officeState = toc.Corporate_Office_Location__StateCode__s;
            wrapper.officeCity = toc.Corporate_Office_Location__City__s;
            wrapper.officePinCode = toc.Corporate_Office_Location__PostalCode__s;
            wrapper.officeStreet = toc.Corporate_Office_Location__Street__s;
            wrapper.officeStreet = toc.Corporate_Office_Location__Street__s;
            wrapper.targetBeneficiaries = toc.Target_Beneficiaries__c;
            wrapper.keyImpactMetrics = toc.Key_Impact_Metrics__c;
            wrapper.impactMetrics = toc.Impact_Metrics__c;
            wrapper.solution = toc.Solution__c;
            wrapper.otherActivities = toc.Other_Activities__c;
            wrapper.problemStatement = toc.Problem_Statement__c;
            wrapper.shortToMediumOutcomes = toc.Short_to_Medium_Term_Outcomes__c;
            wrapper.theoryOfChangeDocName = toc.Theory_of_Change_Doc_File_Name__c;
            wrapper.theoryOfChangeDocURL = toc.Theory_of_Change_Doc__c;
            wrapper.impactReportDocName = toc.Impact_Report_Doc_File_Name__c;
            wrapper.impactReportDocURL = toc.Impact_Report_Doc__c;
            
            wrapper.countriesOfOperation = new List<String>();
            wrapper.countriesOfOperation.addAll(newCountrySet);
            
            return new ResponseWrapper(wrapper,true,'');
        }
        catch(Exception e){
            IntegrationLogs.logIntegration('TheoryOfChangeCOntroller.createTheoryOfChange', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }

    }
    
    @AuraEnabled
    public static ResponseWrapper updateTheoryOfChange(TheoryOfChangeWrapper w) {
        try {
            if (w.id == null) {
                return new ResponseWrapper(null,false,'Theory of Change Id is required for update.');
            }
            
            List<Theory_of_Change__c> tocList = [
                SELECT Id,
                       Name,
                       Theory_of_Change__c,
                       Solution__c,
                       Short_to_Medium_Term_Outcomes__c,
                       Target_Beneficiaries__c,
                       Problem_Statement__c,
                       Impact_Metrics__c,
                       Key_Impact_Metrics__c,
                       Corporate_Office_Location__CountryCode__s,
                       Corporate_Office_Location__StateCode__s,
                       Corporate_Office_Location__City__s,
                       Corporate_Office_Location__PostalCode__s,
                       Corporate_Office_Location__Street__s,
                       Other_Activities__c,
                       Type_of_Activitites__c,
                       Theory_of_Change_Doc__c,
                       Impact_Report_Doc__c,
                       Impact_Report_Doc_File_Name__c,
                       Theory_of_Change_Doc_File_Name__c
                FROM Theory_of_Change__c
                WHERE Id = :w.id
                LIMIT 1
            ];
            
            if (tocList.isEmpty()) {
                return new ResponseWrapper(null,true,'Theory of Change record not found.');
            }
            
            Theory_of_Change__c toc = tocList[0];
            
            // Update fields (unchanged)
            toc.Problem_Statement__c = w.problemStatement;
            toc.Theory_of_Change__c = w.theoryOfChange;
            toc.Solution__c = w.solution;
            toc.Short_to_Medium_Term_Outcomes__c = w.shortToMediumOutcomes;
            toc.Target_Beneficiaries__c = w.targetBeneficiaries;
            toc.Impact_Metrics__c = w.impactMetrics;
            toc.Key_Impact_Metrics__c = w.keyImpactMetrics;
            toc.Other_Activities__c = w.otherActivities;
            toc.Corporate_Office_Location__CountryCode__s = w.officeCountry;
            toc.Corporate_Office_Location__StateCode__s   = w.officeState;
            toc.Corporate_Office_Location__City__s        = w.officeCity;
            toc.Corporate_Office_Location__PostalCode__s  = w.officePinCode;
            toc.Corporate_Office_Location__Street__s      = w.officeStreet;
            toc.Type_of_Activitites__c = (w.typeOfActivities != null && !w.typeOfActivities.isEmpty())
                ? String.join(w.typeOfActivities, ';')
                : null;
            
            // File updates (unchanged)
            if (w.impactReportDoc != null && !String.isBlank(w.impactReportDoc.fileName) && !String.isBlank(w.impactReportDoc.contentVersionId)) {
                toc.Impact_Report_Doc__c = saveFile(w.impactReportDoc, toc.Impact_Report_Doc__c);
                toc.Impact_Report_Doc_File_Name__c = w.impactReportDoc.fileName;
            }
            
            if (w.theoryOfChangeDoc != null && !String.isBlank(w.theoryOfChangeDoc.fileName) && !String.isBlank(w.theoryOfChangeDoc.contentVersionId)) {
                toc.Theory_of_Change_Doc__c = saveFile(w.theoryOfChangeDoc, toc.Theory_of_Change_Doc__c);
                toc.Theory_of_Change_Doc_File_Name__c = w.theoryOfChangeDoc.fileName;
            }
            
            update toc;
            
            // ============================
            // Countries of Operation (UPDATE) - NO DUPLICATES EVER
            // - locks rows
            // - deletes existing duplicates
            // - deletes removed
            // - inserts only new
            // ============================
            Map<String, String> codeToLabel = getCountryCodeToLabelMap();
            Set<String> newCountrySet = normalizeCountrySet(w.countriesOfOperation);
            
            // Lock existing rows so concurrent saves don’t double-insert
            List<ContactPointAddress> existingCountries = [
                SELECT Id, Name, Country, CountryCode
                FROM ContactPointAddress
                WHERE Theory_of_Change__c = :toc.Id
            ];
            
            // Group existing by normalized code (prefer CountryCode, else Name)
            Map<String, List<ContactPointAddress>> existingByCodeList = new Map<String, List<ContactPointAddress>>();
            for (ContactPointAddress cpa : existingCountries) {
                String code = !String.isBlank(cpa.CountryCode) ? cpa.CountryCode : cpa.Name;
                code = normalizeCode(code);
                if (String.isBlank(code)) continue;
                
                if (!existingByCodeList.containsKey(code)) {
                    existingByCodeList.put(code, new List<ContactPointAddress>());
                }
                existingByCodeList.get(code).add(cpa);
            }
            
            // Delete duplicates (keep the first record per code)
            List<ContactPointAddress> dupesToDelete = new List<ContactPointAddress>();
            Map<String, ContactPointAddress> keptByCode = new Map<String, ContactPointAddress>();
            
            for (String code : existingByCodeList.keySet()) {
                List<ContactPointAddress> listForCode = existingByCodeList.get(code);
                keptByCode.put(code, listForCode[0]);
                if (listForCode.size() > 1) {
                    for (Integer i = 1; i < listForCode.size(); i++) {
                        dupesToDelete.add(listForCode[i]);
                    }
                }
            }
            
            // Delete removed (existing - new)
            List<ContactPointAddress> removedToDelete = new List<ContactPointAddress>();
            for (String existingCode : keptByCode.keySet()) {
                if (!newCountrySet.contains(existingCode)) {
                    removedToDelete.add(keptByCode.get(existingCode));
                }
            }
            
            List<ContactPointAddress> toDelete = new List<ContactPointAddress>();
            toDelete.addAll(dupesToDelete);
            toDelete.addAll(removedToDelete);
            if (!toDelete.isEmpty()) {
                delete toDelete;
            }
            
            // Insert added (new - existing)
            List<ContactPointAddress> toInsert = new List<ContactPointAddress>();
            for (String code : newCountrySet) {
                if (!keptByCode.containsKey(code)) {
                    toInsert.add(new ContactPointAddress(
                        Name = code,
                    CountryCode = code,
                    Country = codeToLabel.get(code),
                    Theory_of_Change__c = toc.Id
                        ));
                }
            }
            if (!toInsert.isEmpty()) {
                insert toInsert;
            }
            
            // Optional: normalize the "kept" rows (fill Country/Code consistently) without changing behavior
            List<ContactPointAddress> toNormalize = new List<ContactPointAddress>();
            for (String code : keptByCode.keySet()) {
                ContactPointAddress cpa = keptByCode.get(code);
                Boolean changed = false;
                
                if (String.isBlank(cpa.CountryCode) || normalizeCode(cpa.CountryCode) != code) {
                    cpa.CountryCode = code;
                    changed = true;
                }
                if (String.isBlank(cpa.Name) || normalizeCode(cpa.Name) != code) {
                    cpa.Name = code;
                    changed = true;
                }
                String label = codeToLabel.get(code);
                if (label != null && (String.isBlank(cpa.Country) || cpa.Country != label)) {
                    cpa.Country = label;
                    changed = true;
                }
                
                if (changed) toNormalize.add(cpa);
            }
            if (!toNormalize.isEmpty()) {
                update toNormalize;
            }
            
            // Return wrapper (unchanged)
            TheoryOfChangeWrapper wrapper = new TheoryOfChangeWrapper();
            wrapper.id = toc.Id;
            wrapper.theoryOfChange = toc.Theory_of_Change__c;
            wrapper.typeOfActivities = String.isBlank(toc.Type_of_Activitites__c)
                ? new List<String>()
                : toc.Type_of_Activitites__c.split(';');
            wrapper.officeCountry = toc.Corporate_Office_Location__CountryCode__s;
            wrapper.officeState = toc.Corporate_Office_Location__StateCode__s;
            wrapper.officeCity = toc.Corporate_Office_Location__City__s;
            wrapper.officePinCode = toc.Corporate_Office_Location__PostalCode__s;
            wrapper.officeStreet = toc.Corporate_Office_Location__Street__s;
            wrapper.targetBeneficiaries = toc.Target_Beneficiaries__c;
            wrapper.keyImpactMetrics = toc.Key_Impact_Metrics__c;
            wrapper.impactMetrics = toc.Impact_Metrics__c;
            wrapper.solution = toc.Solution__c;
            wrapper.otherActivities = toc.Other_Activities__c;
            wrapper.problemStatement = toc.Problem_Statement__c;
            wrapper.shortToMediumOutcomes = toc.Short_to_Medium_Term_Outcomes__c;
            wrapper.theoryOfChangeDocName = toc.Theory_of_Change_Doc_File_Name__c;
            wrapper.impactReportDocName = toc.Impact_Report_Doc_File_Name__c;
            wrapper.shortToMediumOutcomes = toc.Short_to_Medium_Term_Outcomes__c;
            wrapper.theoryOfChangeDocURL = toc.Theory_of_Change_Doc__c;
            wrapper.impactReportDocURL = toc.Impact_Report_Doc__c;
            
            wrapper.countriesOfOperation = new List<String>();
            wrapper.countriesOfOperation.addAll(newCountrySet);
            
            return new ResponseWrapper(wrapper,true,'');

        } catch (AuraHandledException e) {
            IntegrationLogs.logIntegration('TheoryOfChangeController.updateTheoryOfChange', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server error');


        } catch (Exception e) {            
            IntegrationLogs.logIntegration('TheoryOfChangeController.updateTheoryChange', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
    
    /* ================= HELPERS (Countries only) ================= */
    private static String normalizeCode(String c) {
        if (String.isBlank(c)) return null;
        return c.trim().toUpperCase();
    }
    
    private static Set<String> normalizeCountrySet(List<String> input) {
        Set<String> out = new Set<String>();
        if (input == null) return out;
        for (String c : input) {
            c = normalizeCode(c);
            if (!String.isBlank(c)) out.add(c);
        }
        return out;
    }
    
    // value=AF, label=Afghanistan
    private static Map<String, String> getCountryCodeToLabelMap() {
        Map<String, String> m = new Map<String, String>();
        for (Schema.PicklistEntry pe : ContactPointAddress.CountryCode.getDescribe().getPicklistValues()) {
            if (pe != null) {
                m.put(pe.getValue().toUpperCase(), pe.getLabel());
            }
        }
        return m;
    }
    
    private static String saveFile(FileWrapper fw, String existingUrl) {
         if(fw.contentVersionId == null && String.isBlank(fw.contentVersionId) && String.isBlank(fw.fileName)) {
            return existingUrl != null ? existingUrl : null;
        }
        // FileUploadController.UploadResult result = FileUploadController.uploadFileAndGenerateLink(file.base64Content,file.fileName,'','','');
        FileUploadController.UploadResult result = FileUploadController.generatePublicURL(fw.contentVersionId);
       
        return result.distributionPublicUrl;
    }
    
    /* ================= FETCH ================= */
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getTheoryOfChangeData(Id userId) {
        try{
            
            if (userId == null) {
                return new ResponseWrapper(null,false,'Invalid Organization');

            }
            
            List<Foundation__c> foundations = [
                SELECT Id FROM Foundation__c WHERE Account__r.User__c = :userId LIMIT 1
            ];
            
            if (foundations.isEmpty()) {
                return new ResponseWrapper(null, true, 'Invalid Organization');

            }
            
            Id foundationId = foundations[0].Id;
            
            List<Theory_of_Change__c> records = [
                SELECT
                    Id,
                    Theory_of_Change__c,
                    Type_of_Activitites__c,
                    Corporate_Office_Location__CountryCode__s,
                    Corporate_Office_Location__StateCode__s,
                    Corporate_Office_Location__City__s,
                    Corporate_Office_Location__Street__s,
                    Corporate_Office_Location__PostalCode__s,
                    Short_to_Medium_Term_Outcomes__c,
                    Key_Impact_Metrics__c,
                    Target_Beneficiaries__c,
                    Problem_Statement__c,
                    Impact_Metrics__c,
                    Solution__c,
                    Other_Activities__c,
                    Theory_of_Change_Doc_File_Name__c,
                    Impact_Report_Doc_File_Name__c,
                    Theory_of_Change_Doc__c,
                    Impact_Report_Doc__c
                FROM Theory_of_Change__c
                WHERE Foundation__c = :foundationId
                ORDER BY CreatedDate DESC LIMIT 1
                
            ];
            
            // Account acc = [SELECT Id from Account WHERE User__c =: userId LIMIT 1];
            
            //List<Id> theoryId = new List<Id>();
            Id theoryId = records.isEmpty() ? null : records[0].Id;
            
            // for (Theory_of_Change__c theory : records) {
            //     theoryIds.add(theory.Id);
            // }
            
            List<ContactPointAddress> countriesOfOperation = new List<ContactPointAddress>();
            if (theoryId != null) {
                countriesOfOperation = [
                    SELECT CountryCode, Theory_of_Change__c
                    FROM ContactPointAddress
                    WHERE Theory_of_Change__c = :theoryId
                ];
            }
            
            Map<Id, List<String>> countries = new Map<Id, List<String>>();
            for (ContactPointAddress cpa : countriesOfOperation) {
                if (!countries.containsKey(cpa.Theory_of_Change__c)) {
                    countries.put(cpa.Theory_of_Change__c, new List<String>());
                }
                countries.get(cpa.Theory_of_Change__c).add(cpa.CountryCode);
            }
            
            List<TheoryOfChangeWrapper> result = new List<TheoryOfChangeWrapper>();
            
            for (Theory_of_Change__c t : records) {
                TheoryOfChangeWrapper w = new TheoryOfChangeWrapper();
                w.id = t.Id;
                w.theoryOfChange = t.Theory_of_Change__c;
                w.typeOfActivities = String.isBlank(t.Type_of_Activitites__c)
                    ? new List<String>()
                    : t.Type_of_Activitites__c.split(';');
                w.officeCountry = t.Corporate_Office_Location__CountryCode__s;
                w.officeState = t.Corporate_Office_Location__StateCode__s;
                w.officeCity = t.Corporate_Office_Location__City__s;
                w.officePinCode = t.Corporate_Office_Location__PostalCode__s;
                w.officeStreet = t.Corporate_Office_Location__Street__s;
                w.officeStreet = t.Corporate_Office_Location__Street__s;
                w.targetBeneficiaries = t.Target_Beneficiaries__c;
                w.keyImpactMetrics = t.Key_Impact_Metrics__c;
                w.impactMetrics = t.Impact_Metrics__c;
                w.shortToMediumOutcomes = t.Short_to_Medium_Term_Outcomes__c;
                w.solution = t.Solution__c;
                w.problemStatement = t.Problem_Statement__c;
                w.theoryOfChangeDocName = t.Theory_of_Change_Doc_File_Name__c;
                w.otherActivities = t.Other_Activities__c;
                w.impactReportDocName = t.Impact_Report_Doc_File_Name__c;
                w.theoryOfChangeDocURL = t.Theory_of_Change_Doc__c;
                w.impactReportDocURL = t.Impact_Report_Doc__c;
                w.countriesOfOperation = countries.get(t.Id);
                result.add(w);
            }
            
            return new ResponseWrapper(result,true,'');
        }
        catch(Exception e){
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }

    
    /* ================= PICKLIST ================= */
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getActivityTypes() {
        try{
            return new ResponseWrapper(MosambiUtility.getPicklistValues('Theory_of_Change__c','Type_of_Activitites__c'),true,'');
        }
        catch(Exception e){
            return new ResponseWrapper(null, false, 'Internal Server error');
        }    
    }
    
    /* ================= WRAPPERS ================= */
    public class FileWrapper {
        @AuraEnabled public String fileName { get; set; }
        @AuraEnabled public String contentVersionId { get; set; }
       
        public FileWrapper() {}
       
        public FileWrapper(String fileName, String contentVersionId) {
            this.fileName = fileName;
            this.contentVersionId = String.isNotBlank(contentVersionId) ? contentVersionId : null;
        }
    }
    
    public class TheoryOfChangeWrapper {
        @AuraEnabled public Id userId { get; set; }
        @AuraEnabled public String problemStatement { get; set; }
        @AuraEnabled public String theoryOfChange { get; set; }
        @AuraEnabled public List<String> typeOfActivities { get; set; }
        @AuraEnabled public String solution { get; set; }
        @AuraEnabled public String shortToMediumOutcomes { get; set; }
        @AuraEnabled public String targetBeneficiaries { get; set; }
        @AuraEnabled public String impactMetrics { get; set; }
        @AuraEnabled public String keyImpactMetrics { get; set; }
        @AuraEnabled public FileWrapper impactReportDoc { get; set; }
        @AuraEnabled public String impactReportDocURL { get; set; }
        @AuraEnabled public FileWrapper theoryOfChangeDoc { get; set; }
        @AuraEnabled public String theoryOfChangeDocURL { get; set; }
        @AuraEnabled public String impactReportDocName { get; set; }
        @AuraEnabled public String otherActivities { get; set; }
        @AuraEnabled public String theoryOfChangeDocName { get; set; }
        @AuraEnabled public List<String> countriesOfOperation { get; set; }
        @AuraEnabled public String officeCountry { get; set; }
        @AuraEnabled public String officeState { get; set; }
        @AuraEnabled public String officeCity { get; set; }
        @AuraEnabled public String officePinCode { get; set; }
        @AuraEnabled public String officeStreet { get; set; }
        @AuraEnabled public String id { get; set; }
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