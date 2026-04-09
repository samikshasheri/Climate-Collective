public class InvestorApprovalFinalRejection {

    @InvocableMethod(label='Rejected Investor')
    public static void handleApproval(List<Id> contactIds) {

        if (contactIds == null || contactIds.isEmpty()) return;

        List<User> users = [
            SELECT Id
            FROM User
            WHERE ContactId IN :contactIds
            AND IsActive = true
        ];

        if (users.isEmpty()) return;


        List<Id> userIdsToDeactivate = new List<Id>();


        DeactivateUsersAsync.deactivate(userIdsToDeactivate);
    }
}