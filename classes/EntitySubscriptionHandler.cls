public with sharing class EntitySubscriptionHandler {

    private static Id NOTIF_TYPE_ID;
    private static final String NOTIF_DEV_NAME = 'New_Follow'; 

    private static Id getNotifTypeId() {
        if (NOTIF_TYPE_ID == null) {
            NOTIF_TYPE_ID = [
                SELECT Id
                FROM CustomNotificationType
                WHERE DeveloperName = 'New_Follower'
                LIMIT 1
            ].Id;
        }
        return NOTIF_TYPE_ID;
    }

    
    public static void sendBellForFollowChange(Id subscriberId, Id parentId, Boolean isFollow) {
        if (subscriberId == null || parentId == null) return;
        if (subscriberId == parentId) return;

        String followerName = 'Someone';
        List<User> followerQ = [SELECT Id, Name FROM User WHERE Id = :subscriberId LIMIT 1];
        if (!followerQ.isEmpty()) followerName = followerQ[0].Name;

        Id recipientUserId;
        String title;
        String body;

        String prefix = String.valueOf(parentId).left(3);

        if (prefix == '005') {
            recipientUserId = parentId;

            title = isFollow ? 'New follower 👋' : 'Follower update';
            body  = isFollow
                ? (followerName + ' started following you.')
                : (followerName + ' stopped following you.');
        }
        else if (prefix == '001') {
            Account acc = [SELECT Id, Name, OwnerId FROM Account WHERE Id = :parentId LIMIT 1];
            if (acc.OwnerId == null) return;
            if (acc.OwnerId == subscriberId) return; 

            recipientUserId = acc.OwnerId;

            title = isFollow ? 'Account followed ⭐' : 'Account follow update';
            body  = isFollow
                ? (followerName + ' started following account: ' + acc.Name)
                : (followerName + ' stopped following account: ' + acc.Name);
        }
        else {
            return;
        }

        if (recipientUserId == null) return;

        Messaging.CustomNotification n = new Messaging.CustomNotification();
        n.setNotificationTypeId(getNotifTypeId());
        n.setTargetId(subscriberId);
        n.setTitle(title);
        n.setBody(body);

        n.send(new Set<String>{ String.valueOf(recipientUserId) });
    }
}