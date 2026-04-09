public with sharing class InvestorApprovalFinalAction {

    @InvocableMethod(label='Assign Investor Permission Set')
    public static void handleApproval(List<Id> contactIds) {

        List<User> users = [
            SELECT Id, ContactId
            FROM User
            WHERE ContactId IN :contactIds
            AND IsActive = true
        ];

        if (users.isEmpty()) return;

        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (User u : users) {
            UserPermissionService.assignPermissionSetAsync(u.Id);
        }

    }
}