public without sharing class CaseController {
    
    @AuraEnabled(cacheable=false)
    public static Id createCase(
        String subject,
        String description,
        String priority,
        String typeValue,
        String suppliedName,
        String suppliedEmail,
        String suppliedPhone,
        Id contactId
    ) {
        try {
            Case newCase = new Case(
                Subject = subject,
                Description = description,
                Status = 'New',
                Origin = 'Web'
            );
            
            if (typeValue != null) newCase.Type = typeValue;
            if (suppliedName != null) newCase.SuppliedName = suppliedName;
            if (suppliedEmail != null) newCase.SuppliedEmail = suppliedEmail;
            if (suppliedPhone != null) newCase.SuppliedPhone = suppliedPhone;
            if (contactId != null) newCase.ContactId = contactId;
            newCase.Guest_User__c = (contactId == null);
            Database.DMLOptions dmlOpts = new Database.DMLOptions();
            dmlOpts.assignmentRuleHeader.useDefaultRule = true;
            dmlOpts.emailHeader.triggerUserEmail = true;
            dmlOpts.emailHeader.triggerAutoResponseEmail = true;
            
            Database.SaveResult sr = Database.insert(newCase, dmlOpts);
            
            if (!sr.isSuccess()) {
                String errs = '';
                for (Database.Error err : sr.getErrors()) errs += err.getMessage() + ' ';
            }
            
            return sr.getId();
            
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'CaseController.createCase',
                e.getMessage()
            );
            return null;
        }
    }
    @AuraEnabled(cacheable=false)
    public static List<CaseComment> getInternalComments(Id caseId) {
        try{
            if (caseId == null) return new List<CaseComment>();
            
            return [
                SELECT Id,
                CommentBody,
                CreatedDate,
                CreatedBy.Name
                FROM CaseComment
                WHERE ParentId = :caseId
                ORDER BY CreatedDate DESC
            ];
        }catch (Exception e) {
            IntegrationLogs.logIntegration(
                'CaseController.getInternalComments',
                e.getMessage()
            );
            return new List<CaseComment>();
        }
    }
    @AuraEnabled(cacheable=false)
    public static void createCaseComment(Id caseId, String commentBody) {
        try {
            if (caseId == null) {
                throw new AuraHandledException('Missing Case Id.');
            }
            if (String.isBlank(commentBody)) {
                throw new AuraHandledException('Comment cannot be empty.');
            }
            Case c = [SELECT Id FROM Case WHERE Id = :caseId LIMIT 1];
            
            CaseComment cc = new CaseComment();
            cc.ParentId = caseId;
            cc.CommentBody = commentBody;
            cc.IsPublished = true;
            insert cc;
            
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'CaseController.createCaseComment',
                e.getMessage()
            );
        }
    }
}