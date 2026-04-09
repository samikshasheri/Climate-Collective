public with sharing class DiscoveryController {
    
    
    @AuraEnabled(cacheable=true)
    public static List<Discovery_Hub__c> getSchemes() {
        return [
            SELECT Id, Name, Description__c, Focus_Sector__c, Nodal_Agency__c, 
            Beneficiary_Type__c, Geography__c, Link_to_Scheme__c, File__c
            FROM Discovery_Hub__c
            
        ];
    }
    
    
    @AuraEnabled(cacheable=true)
    public static List<String> getUniqueStates() {
        
        List<String> states = new List<String>();
        
        
        Schema.DescribeFieldResult fieldResult =
            Discovery_Hub__c.Geography__c.getDescribe();
        
        
        for (Schema.PicklistEntry entry : fieldResult.getPicklistValues()) {
            if (entry.isActive()) {
                states.add(entry.getLabel()); 
            }
        }
        
        states.sort();
        return states;
    }
    
    
    
    @AuraEnabled(cacheable=true)
    public static List<String> getUniqueSectors() {
        List<String> sectorList = new List<String>();
        
        Schema.DescribeFieldResult fieldResult =
            Discovery_Hub__c.Focus_Sector__c.getDescribe();
        
        for (Schema.PicklistEntry entry : fieldResult.getPicklistValues()) {
            if (entry.isActive()) {
                sectorList.add(entry.getLabel());
            }
        }
        
        sectorList.sort();
        return sectorList;
    }
    
    
    @AuraEnabled(cacheable=true)
    public static List<Discovery_Hub__c> getFilteredSchemes(String state, String sector) {
        
        String query = 
            'SELECT Id, Name, Description__c, Focus_Sector__c, Nodal_Agency__c, ' +
            'Beneficiary_Type__c, Geography__c, Link_to_Scheme__c ' +
            'FROM Discovery_Hub__c WHERE Id != null';
        if (state != null && state != '') {
            query += ' AND Geography__c = :state';
        }
        if (sector != null && sector != '') {
            query += ' AND Focus_Sector__c = :sector';
        }
        
        return Database.query(query);
    }
}