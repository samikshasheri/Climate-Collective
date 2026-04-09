public without sharing class TeamsController {
    
    /* -------------------------
    READ
        --------------------------*/
        @AuraEnabled(cacheable=true)
    public static ResponseWrapper getTeam(String userId) {
        try{
            if(userId == null) {
                return new ResponseWrapper(null, false, 'Invalid Data');
            }
            List<Account> acc = [SELECT Id, RecordType.Name FROM Account WHERE User__c =: userId];
            if(acc.size() == 0) {
                return new ResponseWrapper(null, false, 'Invalide Organization');
            }
            Map<String, Id> record = LinkOrganizationController.getOrganizationRecordId(acc[0].Id, acc[0].RecordType.Name);
            List<Teams__c> team = [
            SELECT
                Id,
                Intro_to_the_team__c,
                Number_of_Employees__c
            FROM Teams__c
            WHERE Id = :record.get('Teams__c')
            LIMIT 1
        ];
            
            if(team.size() == 0) {
                return new ResponseWrapper(null, false, 'Team not available');
            }
            
            return new ResponseWrapper(new TeamsWrapper(team[0]), true, '');
        }catch(Exception e) {
            IntegrationLogs.logIntegration('TeamsController.getTeam', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    /* -------------------------
    UPDATE
        --------------------------*/
        @AuraEnabled
    public static ResponseWrapper updateTeam(Id teamId, TeamsWrapper wrapper) {
        try {
            
            if(teamId == null || wrapper == null) {
                return new ResponseWrapper(null, false, 'Invalid Data');
            }
            
            List<Teams__c> team = [
                SELECT
                Id,
                Intro_to_the_team__c,
                Number_of_Employees__c
                FROM Teams__c
                WHERE Id = :teamId
                LIMIT 1
                ];
            
            if(team.size() == 0) {
                return new ResponseWrapper(null, false, 'Team not available');
            }
            
            team[0].Intro_to_the_team__c = wrapper.introToTeam;
            team[0].Number_of_Employees__c = wrapper.employeesOnTeam;
            
            update team;
            
            return new ResponseWrapper(new TeamsWrapper(team[0]), true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration('TeamsController.updateTeam', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getEmployeeNumber() {
        try{
            List<String> employees = MosambiUtility.getPicklistValues('Teams__c', 'Number_of_Employees__c');
            return new ResponseWrapper(employees, true, '');
        } catch(Exception e){
            IntegrationLogs.logIntegration('TeamsController.getEmployeeNumber', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    public class TeamsWrapper {
        
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String introToTeam { get; set; }
        @AuraEnabled public String employeesOnTeam { get; set; }
        
        public TeamsWrapper() {}
        
        public TeamsWrapper(Teams__c team) {
            this.id = team.Id;
            this.introToTeam = team.Intro_to_the_team__c;
            this.employeesOnTeam = team.Number_of_Employees__c;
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
    
}