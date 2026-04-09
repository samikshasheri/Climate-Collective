public with sharing class DependentPicklistController {
    
    private class PicklistInfo { public String validFor; }
    
    @AuraEnabled(cacheable=true)
    public static List<String> getDependentPicklistOptions(
        String objName,
        String dependentFieldApi,
        String selectedControlling   
    ) {
        List<String> out = new List<String>();
        
        if (String.isBlank(objName) || String.isBlank(dependentFieldApi)) return out;
        
        Schema.SObjectType sObj = Schema.getGlobalDescribe().get(objName);
        if (sObj == null) return out;
        
        Schema.DescribeSObjectResult dsr = sObj.getDescribe();
        Map<String, Schema.SObjectField> fields = dsr.fields.getMap();
        Schema.SObjectField depFieldToken = fields.get(dependentFieldApi);
        if (depFieldToken == null) return out;
        
        Schema.DescribeFieldResult depDfr = depFieldToken.getDescribe();
        List<Schema.PicklistEntry> depEntriesAll = depDfr.getPicklistValues();
        
        if (!depDfr.isDependentPicklist()) {
            for (Schema.PicklistEntry pe : depEntriesAll) {
                if (pe.isActive()) out.add(pe.getLabel());
            }
            return out;
        }
        
        Schema.SObjectField ctrlFieldToken = depDfr.getController();
        if (ctrlFieldToken == null) return out; // safety
        
        Schema.DescribeFieldResult ctrlDfr = ctrlFieldToken.getDescribe();
        
        List<Schema.PicklistEntry> ctrlEntries = new List<Schema.PicklistEntry>();
        for (Schema.PicklistEntry pe : ctrlDfr.getPicklistValues()) {
            if (pe.isActive()) ctrlEntries.add(pe);
        }
        if (ctrlEntries.isEmpty()) return out;
        
        Integer ctrlIndex = null;
        if (!String.isBlank(selectedControlling)) {
            String needle = selectedControlling.trim().toLowerCase();
            for (Integer i = 0; i < ctrlEntries.size(); i++) {
                String val = (ctrlEntries[i].getValue() == null) ? null : ctrlEntries[i].getValue().trim().toLowerCase();
                String lab = (ctrlEntries[i].getLabel() == null) ? null : ctrlEntries[i].getLabel().trim().toLowerCase();
                if (needle == val || needle == lab) {
                    ctrlIndex = i;
                    break;
                }
            }
        }
        if (ctrlIndex == null) return out; 
        
        for (Schema.PicklistEntry depPe : depEntriesAll) {
            if (!depPe.isActive()) continue;
            
            String jsonStr = JSON.serialize(depPe);
            PicklistInfo info = (PicklistInfo) JSON.deserialize(jsonStr, PicklistInfo.class);
            if (info == null || String.isBlank(info.validFor)) continue;
            
            String hex = EncodingUtil.convertToHex(EncodingUtil.base64Decode(info.validFor)).toUpperCase();
            
            Boolean isValid = false;
            Integer baseIdx = 0;
            for (Integer ch : hex.getChars()) {
                Integer nibble = (ch >= 65) ? (ch - 65 + 10) : (ch - 48); 
                    
                    if ((nibble & 8) == 8 && baseIdx + 0 == ctrlIndex) { isValid = true; break; }
                if ((nibble & 4) == 4 && baseIdx + 1 == ctrlIndex) { isValid = true; break; }
                if ((nibble & 2) == 2 && baseIdx + 2 == ctrlIndex) { isValid = true; break; }
                if ((nibble & 1) == 1 && baseIdx + 3 == ctrlIndex) { isValid = true; break; }
                
                baseIdx += 4;
                if (baseIdx > ctrlEntries.size()) break; 
            }
            
            if (isValid) {
                out.add(depPe.getLabel());
            }
        }
        
        return out;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<String> getPicklistValues(String objName, String fieldName) {
        List<String> picklistValues = new List<String>();
        Schema.SObjectType sobjectType = Schema.getGlobalDescribe().get(objName);
        
        if (sobjectType == null) {
            return picklistValues;
        }
        
        Schema.DescribeSObjectResult describe = sobjectType.getDescribe();
        Map<String, Schema.SObjectField> fieldMap = describe.fields.getMap();
        Schema.SObjectField field = fieldMap.get(fieldName);
        
        if (field == null) {
            return picklistValues;
        }
        
        Schema.DescribeFieldResult fieldResult = field.getDescribe();
        List<Schema.PicklistEntry> picklistEntryList = fieldResult.getPicklistValues();
        
        for (Schema.PicklistEntry picklistEntry : picklistEntryList) {
            picklistValues.add(picklistEntry.getLabel());
        }
        return picklistValues;
    } 
}