public with sharing class CaseHistoryController {
    @AuraEnabled(cacheable=true)
    public static List<Case> getCases() {
        return [
            SELECT Id, CaseNumber, Subject, Status, Priority, Type, Reason,
                   CreatedDate, LastModifiedDate, Description,Comments
            FROM Case
            WHERE CreatedById = :UserInfo.getUserId() 
            ORDER BY LastModifiedDate DESC
        ];
    }
}