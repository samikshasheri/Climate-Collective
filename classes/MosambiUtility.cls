public with sharing class MosambiUtility {
    
    public static Boolean isSelf(String userId) {
        return userId.subString(0,15) == UserInfo.getUserId().subString(0,15);
    }
    
    public static Id getNetworkId() {
        Network net = [SELECT Id FROM Network WHERE Name = 'Mosambi' LIMIT 1];
        return net.Id;
    }
    
    public static Map<String, Boolean> userDataVisiblity(String targetId) {
        
        Map<String, Boolean> result = new Map<String, Boolean>{
            'isFollowing' => false,
            'isFollower'  => false
        };
        
        try {
            Id currentUser = UserInfo.getUserId();
            Id netId = getNetworkId();
            
            List<EntitySubscription> subs = [
            SELECT ParentId, SubscriberId
            FROM EntitySubscription
            WHERE NetworkId = :netId
            AND (
                (SubscriberId = :currentUser AND ParentId = :targetId) OR
                (SubscriberId = :targetId AND ParentId = :currentUser)
            )
            LIMIT 1000
        ];
            
            for (EntitySubscription s : subs) {
                if (s.SubscriberId == currentUser && s.ParentId == targetId)
                    result.put('isFollowing', true);
                if (s.SubscriberId == targetId && s.ParentId == currentUser)
                    result.put('isFollower', true);
            }
            
            return result;
            
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'FundraisingController.updateFundraising method',
                e.getMessage()
                );
                throw new AuraHandledException(e.getMessage());
        }
    }
    
    
    public static ValidationResult validatePicklistValue (
        String objectName,
    String fieldName,
    String userFieldValue
    ) {
        ValidationResult result = new ValidationResult();
        result.isValid = false;
        
        if(String.isBlank(objectName) || String.isBlank(fieldName) || String.isBlank(userFieldValue)) {
            result.message = 'Invalid Values';
        }
        
        List<String> values = getPicklistValues(objectName, fieldName);
        if (values.isEmpty()) {
            result.message = 'Invalid Value';
            return result;
        }
        
        if (!values.contains(userFieldValue)) {
            result.message = 'Value does not exist';
            return result;
        }
        result.isValid = true;
        return result;
    }
    
    public static ValidationResult validateRoleField(
        String objectName,
    String fieldName,
    String userFieldValue,
    Id userId
    ) {
        ValidationResult result = new ValidationResult();
        result.isValid = false;
        
        List<String> values = getPicklistValues(objectName, fieldName);
        if (values.isEmpty()) {
            result.message = 'No values present';
            return result;
        }
        
        if (!values.contains(userFieldValue)) {
            result.message = 'Value does not exist';
            return result;
        }
        
        String soql = 'SELECT ' + fieldName + ' FROM ' + objectName + ' WHERE User__c = \'' + userId + '\'';
        if(objectName =='Role__c') {
            soql += ' AND Approval_Status__c = \'Approved\'';
        }
        List<SObject> userRoles = Database.query(soql);
        
        if(fieldName == 'Associated_Contact__c') {
            for (SObject r : userRoles) {
                if ((String) r.get(fieldName) == userFieldValue) {
                    result.message = 'Value already exists';
                    return result;
                }
            }
        }
        
        result.isValid = true;
        return result;
    }
    
    
    //@AuraEnabled(cacheable=true)
    public static List<String> getPicklistValues(String objName, String fieldName) {
        List<String> picklistValues = new List<String>();
        Schema.SObjectType sobjectType = Schema.getGlobalDescribe().get(objName);
        
        if (sobjectType == null) {
            System.debug('Object not found: ' + objName);
            return picklistValues;
        }
        
        Schema.DescribeSObjectResult describe = sobjectType.getDescribe();
        Map<String, Schema.SObjectField> fieldMap = describe.fields.getMap();
        Schema.SObjectField field = fieldMap.get(fieldName);
        
        if (field == null) {
            System.debug('Field not found: ' + fieldName);
            return picklistValues;
        }
        
        Schema.DescribeFieldResult fieldResult = field.getDescribe();
        List<Schema.PicklistEntry> picklistEntryList = fieldResult.getPicklistValues();
        
        for (Schema.PicklistEntry picklistEntry : picklistEntryList) {
            picklistValues.add(picklistEntry.getLabel());
        }
        return picklistValues;
    }
    
    public static List<String> getCountryPick() {
        try {
            List<String> countries = getPicklistValues('User_Basic__c', 'Workplace_Location__CountryCode__s');
            System.debug('countries utility' + countries);
            return countries;
        } catch (Exception e) {
            IntegrationLogs.logIntegration('MosambiUtility.getCountryPick',
            e.getMessage());
            throw new AuraHandledException('Internal Server Error');
        }
    }
    
    public static List<String> getStatePick(String country) {
        try {
            List<String> states = DependentPicklistController.getDependentPicklistOptions('User_Basic__c', 'Workplace_Location__StateCode__c', country);
            return states;
        } catch (Exception e) {
            IntegrationLogs.logIntegration('MosambiUtility.getStatePick',
            e.getMessage());
            throw new AuraHandledException('Internal Server Error');
        }
    }
    
    public static List<String> getCityPick(String state) {
        try {
            List<String> cities = DependentPicklistController.getDependentPicklistOptions('User_Basic__c', 'Workplace_Location__City__s', state);
            return cities;
        } catch (Exception e) {
            IntegrationLogs.logIntegration('MosambiUtility.getCityPick',
            e.getMessage());
            throw new AuraHandledException('Internal Server Error');
        }
    }

    public static List<Member__c> getTeamId(Id teamId) {
        List<Member__c> member = [SELECT Id FROM Member__c WHERE Teams__c =: teamId AND User__c =: UserInfo.getUserId()];
        if(member.size() > 0) {
            return member;
        }
        return null;
    }
    
    public class ValidationResult {
        public Boolean isValid { get; set; }
        public String message { get; set; }
    }
}