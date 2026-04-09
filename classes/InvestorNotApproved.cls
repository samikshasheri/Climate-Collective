public class InvestorNotApproved {

    @future
    public static void assignPermissionSetAsync(Id userId) {
        try {
            PermissionSet ps = [
                SELECT Id
                FROM PermissionSet
                WHERE Name = 'Mosambi_site_not_approved_investor'
                LIMIT 1
            ];

            insert new PermissionSetAssignment(
                AssigneeId = userId,
                PermissionSetId = ps.Id
            );
        } catch (Exception e) {
        }
    }
}