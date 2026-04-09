public with sharing class EventNotificationService {

    private static Id notifTypeId;
    
    private static String buildCalendarTargetPageRef(Id ownerUserId) {
    
    List<Site> site = [SELECT Id FROM Site WHERE Name = 'mosambi'];
        if(site.isEmpty()) {
            throw new AuraHandledException('Site not found');
        }
        List<SiteDetail> siteDetail = [SELECT SecureUrl FROM SiteDetail  WHERE DurableId =: site[0].Id];

    
    String url = siteDetail[0].SecureUrl + '/s/calendar?c__userId='
        + EncodingUtil.urlEncode(String.valueOf(ownerUserId), 'UTF-8');

    Map<String, Object> pageRef = new Map<String, Object>{
        'type' => 'standard__webPage',
        'attributes' => new Map<String, Object>{
            'url' => url
        }
    };

    return JSON.serialize(pageRef);
}

    private static Id getNotifTypeId() {
        if (notifTypeId == null) {
            notifTypeId = [
                SELECT Id
                FROM CustomNotificationType
                WHERE DeveloperName = 'New_Follower'
                LIMIT 1
            ].Id;
        }
        return notifTypeId;
    }
    
     public static void sendAttendeeOnlyNotification(
        Id eventId,
        Set<Id> relationContactIds,
        String title,
        String body
    ) {
        if (eventId == null || relationContactIds == null || relationContactIds.isEmpty()) return;

        
        Set<String> recipients = new Set<String>();
        for (User u : [
            SELECT Id, ContactId
            FROM User
            WHERE IsActive = true
            AND ContactId IN :relationContactIds
        ]) {
            if (u.ContactId != null) recipients.add(String.valueOf(u.Id));
        }
        if (recipients.isEmpty()) return;

        Id typeId = getNotifTypeId();
       
        Id ownerId = [SELECT OwnerId FROM Event WHERE Id = :eventId LIMIT 1].OwnerId;

        Messaging.CustomNotification notif = new Messaging.CustomNotification();
        notif.setNotificationTypeId(typeId);
        notif.setTargetPageRef(buildCalendarTargetPageRef(ownerId)); 
        notif.setTitle(title);
        notif.setBody(body.abbreviate(255));
        notif.send(recipients);
    }

    public static void sendEventNotifications(
        Set<Id> eventIds,
        Boolean isInsert,
        Map<Id, SObject> oldMap
    ) {
        if (eventIds == null || eventIds.isEmpty()) return;

        
        Map<Id, Event> eventsMap = new Map<Id, Event>([
            SELECT Id, Subject, StartDateTime, EndDateTime,
                   Location, Description, OwnerId
            FROM Event
            WHERE Id IN :eventIds
        ]);

        List<EventRelation> relations = [
            SELECT Id, EventId, RelationId
            FROM EventRelation
            WHERE EventId IN :eventIds
            AND   IsInvitee = true          
        ];

        if (relations.isEmpty()) return;

        Set<Id> contactIds = new Set<Id>();
        for (EventRelation er : relations) {
            if (er.RelationId != null) {
                contactIds.add(er.RelationId);
            }
        }

        
        Map<Id, Id> contactToUserMap = new Map<Id, Id>();
        for (User u : [
            SELECT Id, ContactId
            FROM User
            WHERE ContactId IN :contactIds
            AND   IsActive = true
        ]) {
            contactToUserMap.put(u.ContactId, u.Id);
        }

        Map<Id, Set<String>> eventToRecipients = new Map<Id, Set<String>>();

        for (EventRelation er : relations) {
            Id userId = contactToUserMap.get(er.RelationId);
            if (userId == null) continue;  

            if (!eventToRecipients.containsKey(er.EventId)) {
                eventToRecipients.put(er.EventId, new Set<String>());
            }
            eventToRecipients.get(er.EventId).add(String.valueOf(userId));
        }

        Id typeId = getNotifTypeId();

        for (Id eventId : eventToRecipients.keySet()) {
            Event ev         = eventsMap.get(eventId);
            Set<String> recipients = eventToRecipients.get(eventId);
            if (recipients.isEmpty()) continue;

            String title;
            String body;

            if (isInsert) {
                title = 'New Event: ' + ev.Subject;
                body  = 'You have been invited to "' + ev.Subject + '"'
                      + (ev.StartDateTime != null
                            ? ' on ' + ev.StartDateTime.format('MMM dd, yyyy hh:mm a')
                            : '')
                      + '.';
            } else {
                Event oldEv = (Event) oldMap?.get(eventId);
                String changes = buildChangeSummary(ev, oldEv);

                title = 'Event Updated: ' + ev.Subject;
                body  = '"' + ev.Subject + '" has been updated. '
                      + (String.isNotBlank(changes) ? 'Changes: ' + changes : '');
            }

            try {
                
                Messaging.CustomNotification notif = new Messaging.CustomNotification();
                notif.setNotificationTypeId(typeId);
                notif.setTargetPageRef(buildCalendarTargetPageRef(ev.OwnerId)); // ✅ redirect here
                notif.setTitle(title);
                notif.setBody(body.abbreviate(255));
                notif.send(recipients);
            } catch (Exception ex) {
                
            }
        }
    }

    private static String buildChangeSummary(Event newEv, Event oldEv) {
        if (oldEv == null) return '';

        List<String> diffs = new List<String>();

        if (newEv.Subject != oldEv.Subject)
            diffs.add('Title changed to "' + newEv.Subject + '"');

        if (newEv.StartDateTime != oldEv.StartDateTime)
            diffs.add('Start changed to '
                + (newEv.StartDateTime != null
                    ? newEv.StartDateTime.format('MMM dd, yyyy hh:mm a') : 'N/A'));

        if (newEv.EndDateTime != oldEv.EndDateTime)
            diffs.add('End changed to '
                + (newEv.EndDateTime != null
                    ? newEv.EndDateTime.format('MMM dd, yyyy hh:mm a') : 'N/A'));

        if (newEv.Location != oldEv.Location)
            diffs.add('Location changed to "'
                + (String.isNotBlank(newEv.Location) ? newEv.Location : 'N/A') + '"');

        if (newEv.Description != oldEv.Description)
            diffs.add('Description updated');

        return String.join(diffs, ' | ');
    }
}