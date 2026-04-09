public class DeactivateUsersAsync {

    @future
    public static void deactivate(List<Id> userIds) {

        List<User> usersToUpdate = [
            SELECT Id, IsActive
            FROM User
            WHERE Id IN :userIds
            AND IsActive = true
        ];

        for (User u : usersToUpdate) {
            u.IsActive = false;
        }

        if (!usersToUpdate.isEmpty()) {
            update usersToUpdate;
        }
    }
}