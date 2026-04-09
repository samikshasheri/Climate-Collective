public class UserPermissionService {

    @future
    public static void assignPermissionSetAsync(Id userId) {
        try {
            PermissionSet ps = [
                SELECT Id
                FROM PermissionSet
                WHERE Name = 'Mosambi_Permission_Access'
                LIMIT 1
            ];

            insert new PermissionSetAssignment(
                AssigneeId = userId,
                PermissionSetId = ps.Id
            );
        } catch (Exception e) {
            System.debug('Permission set assignment failed: ' + e.getMessage());
        }
    }
      @future
    public static void assignPermissionSetAsyncInvestor(Id userId) {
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
            System.debug('Permission set assignment failed: ' + e.getMessage());
        }
    }
}