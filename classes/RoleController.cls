public class RoleController {
    @TestVisible
    private static Boolean isSelf(String userId) {
        return userId.subString(0,15) == UserInfo.getUserId().subString(0,15);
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
    
    @AuraEnabled(cacheable = true)
    public static List<String> getCategory() {
        try {
            List<String> categories = MosambiUtility.getPicklistValues('Role__c', 'Community_Identity__c');
            return categories;
        } catch (Exception e) {
            throw new AuraHandledException('Internal Server Error');
        }
    }
    
    @AuraEnabled
    public static List<String> getRole(String category) {
        try {
            List<String> categories = DependentPicklistController.getDependentPicklistOptions('Role__c', 'Associated_Contact__c', category);
            return categories;
        } catch (Exception e) {
            IntegrationLogs.logIntegration('RoleController.getRole ', e.getMessage());
            throw new AuraHandledException('Internal Server Error');
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper addRole(String category, String role) {
        
        try {
            if(String.isEmpty(category) || String.isEmpty(role)) {
                return (new ResponseWrapper(null, false, 'Please Enter Required Fields'));
            }
            List<Role__c> roles = [
                SELECT Id,Investor_Verification_Status__c
                FROM Role__c
                WHERE User__c = :UserInfo.getUserId()
                AND Community_Identity__c = :category
                AND Associated_Contact__c = :role
            ];
            
            if (!roles.isEmpty()) {
                if (category == 'Investor' && roles[0].Investor_Verification_Status__c == 'Rejected') {
                    // Delete rejected record — falls through to insert below
                    new RoleDeleteElevated().unlockAndDelete(roles);
                } else if (category == 'Investor' && roles[0].Investor_Verification_Status__c == 'Requested') {
                    // Block if already under review
                    return (new ResponseWrapper(null, false, 'Your investor request is already under review. We will update you soon'));
                } else {
                    // Block all other duplicates
                    return (new ResponseWrapper(null, false, 'Community identity Already Exists'));
                }
        }
            String verificationStatus;
            
            if(category == 'Investor'){
                verificationStatus = 'Requested';
            }else{
                verificationStatus = 'Approved';
            }            
            
            
            Role__c newRole = new Role__c(Community_Identity__c = category, Associated_Contact__c = role, User__c = UserInfo.getUserId(),Investor_Verification_Status__c = verificationStatus);
            insert newRole;
            
            return (new ResponseWrapper(ProfileDetailsController.getUserRolesMethod(UserInfo.getUserId()), true, ''));
        }catch(Exception e){
            IntegrationLogs.logIntegration('RoleController.addRole', e.getMessage() + ' ' + e.getStackTraceString() + ' ' + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper deleteRole(String role, String userId){
        try {
            if(userId == null || role == null) {
                return (new ResponseWrapper(null, false, 'Invalid User'));
            }
            List<Role__c> roles = [SELECT Id FROM Role__c WHERE Community_Identity__c =: role AND User__c =: userId AND isPrimary__c = false];
            if(roles.isEmpty()) {
                return (new ResponseWrapper(null, false, 'Invalid Role'));
            }
           
            new RoleDeleteElevated().unlockAndDelete(roles);
            return (new ResponseWrapper (true, true, ''));
        } catch (Exception e) {
            IntegrationLogs.logIntegration('RoleController.deleteRole', e.getMessage() + ' ' + e.getStackTraceString() + ' ' + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    private without sharing class RoleDeleteElevated {
    public void unlockAndDelete(List<Role__c> roles) {
        Approval.unlock(roles);
        delete roles;
    }
}
    
    
    public class RolesWrapperClass {
        @AuraEnabled public String recordId {get; set;}
        @AuraEnabled public String type {get; set;}
        @AuraEnabled public Map<String, Object> compact { get; set; }
        @AuraEnabled public Map<String, Object> expanded { get; set; }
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
}