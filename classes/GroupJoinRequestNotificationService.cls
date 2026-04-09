public with sharing class GroupJoinRequestNotificationService {

    private static Id notifTypeId;

    private static Id getNotifTypeId() {
        if (notifTypeId == null) {
            notifTypeId = [
                SELECT Id
                FROM CustomNotificationType
                WHERE DeveloperName = 'New_Follower'   // use your existing type
                LIMIT 1
            ].Id;
        }
        return notifTypeId;
    }

    public static void sendNotification(Id requestId) {

        if (requestId == null) return;

        // Get join request
        CollaborationGroupMemberRequest req = [
            SELECT Id, Status, RequesterId, CollaborationGroupId
            FROM CollaborationGroupMemberRequest
            WHERE Id = :requestId
            LIMIT 1
        ];

        // Only Pending
        if (req.Status != 'Pending') return;

        // Get Group
        CollaborationGroup grp = [
            SELECT Id, Name, OwnerId
            FROM CollaborationGroup
            WHERE Id = :req.CollaborationGroupId
            LIMIT 1
        ];

        if (grp.OwnerId == null) return;

        // Get Requester Name
        User requester = [
            SELECT Id, Name
            FROM User
            WHERE Id = :req.RequesterId
            LIMIT 1
        ];

        String requesterName = requester != null ? requester.Name : 'Someone';

        // Create Bell Notification
        Messaging.CustomNotification n = new Messaging.CustomNotification();
        n.setNotificationTypeId(getNotifTypeId());

        // When clicked → open the Group
        n.setTargetId(grp.Id);

        n.setTitle('New join request 👥');
        n.setBody(requesterName + ' requested to join "' + grp.Name + '".');

        // ✅ Send ONLY to Group Owner
        n.send(new Set<String>{ String.valueOf(grp.OwnerId) });
    }
}