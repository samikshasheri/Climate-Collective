public without sharing class CalendarController {
    
    private static final Set<String> CUSTOMER_PROFILE_NAMES =
    new Set<String>{ 'Mosambi Admins', 'Customer User Login Plus' };
    
    public class EventDTO {
        @AuraEnabled public String id;
        @AuraEnabled public String title;
        @AuraEnabled public String startDateTime;
        @AuraEnabled public String endDateTime;
        @AuraEnabled public String description;
        @AuraEnabled public Boolean isAllDay;
        @AuraEnabled public String location;
        @AuraEnabled public String type;
        @AuraEnabled public List<AttendeeDTO> attendees;
        @AuraEnabled public Boolean isOwner;
        @AuraEnabled public Boolean isInvited;
    }
    
    public class AttendeeDTO {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public String email;
        @AuraEnabled public String photoUrl;
    }
    
    public class UserSearchDTO {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public String email;
        @AuraEnabled public String photoUrl;
    }
    
    
    private static Id getCurrentUserContactId() {
        User u = [SELECT ContactId FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        return u.ContactId;
    }
    
    private static Set<Id> userIdsToContactIds(List<String> attendeeUserIds) {
        Set<Id> contactIds = new Set<Id>();
        if (attendeeUserIds == null || attendeeUserIds.isEmpty()) return contactIds;
        for (User u : [SELECT Id, ContactId FROM User WHERE Id IN :attendeeUserIds]) {
            if (u.ContactId != null) contactIds.add(u.ContactId);
        }
        return contactIds;
    }
    

    @AuraEnabled(cacheable=true)
    public static String getUserName(String userId) {
        if (String.isBlank(userId)) return '';
        try {
            User u = [SELECT Name FROM User WHERE Id = :userId LIMIT 1];
            return u.Name;
        } catch (Exception e) {
            IntegrationLogs.logIntegration('CalendarController.getUserName',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return '';
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<EventDTO> getEvents(String startDate, String endDate, String targetUserId) {
        if (String.isBlank(startDate) || String.isBlank(endDate)) return new List<EventDTO>();
        
        Id viewUserId;
        Id viewContactId;
        
        if (String.isNotBlank(targetUserId)) {
            viewUserId = (Id) targetUserId;
            try {
                User u = [SELECT ContactId FROM User WHERE Id = :viewUserId LIMIT 1];
                viewContactId = u.ContactId;
            } catch (Exception e) {
                IntegrationLogs.logIntegration('CalendarController.getEvents',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
                viewContactId = null;
            }
        } else {
            viewUserId    = UserInfo.getUserId();
            viewContactId = getCurrentUserContactId();
        }
        
        Date startD = Date.valueOf(startDate).addDays(-1);
        Date endD   = Date.valueOf(endDate).addDays(1);
        DateTime rangeStart = DateTime.newInstanceGmt(startD, Time.newInstance(0,0,0,0));
        DateTime rangeEnd   = DateTime.newInstanceGmt(endD,   Time.newInstance(23,59,59,0));
        
        Set<Id> eventIds        = new Set<Id>();
        Set<Id> invitedEventIds = new Set<Id>();
        
        for (Event e : [
            SELECT Id FROM Event
            WHERE OwnerId = :viewUserId
            AND StartDateTime >= :rangeStart AND StartDateTime <= :rangeEnd
        ]) {
            eventIds.add(e.Id);
        }
        
        if (viewContactId != null) {
            for (EventRelation er : [
                SELECT EventId FROM EventRelation
                WHERE RelationId = :viewContactId AND IsInvitee = true
                AND Event.StartDateTime >= :rangeStart AND Event.StartDateTime <= :rangeEnd
            ]) {
                eventIds.add(er.EventId);
                invitedEventIds.add(er.EventId);
            }
        }
        
        if (eventIds.isEmpty()) return new List<EventDTO>();
        
        Id loggedInUserId = UserInfo.getUserId();
        
        Map<Id, EventDTO> dtoMap = new Map<Id, EventDTO>();
        for (Event e : [
            SELECT Id, Subject, StartDateTime, EndDateTime,
                   Description, IsAllDayEvent, Location, Type, OwnerId
            FROM Event
            WHERE Id IN :eventIds
            ORDER BY StartDateTime ASC
            LIMIT 500
        ]) {
            EventDTO dto      = new EventDTO();
            dto.id            = e.Id;
            dto.title         = String.isBlank(e.Subject) ? '(No Subject)' : e.Subject;
            dto.startDateTime = e.StartDateTime.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
            dto.endDateTime   = e.EndDateTime.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
            dto.description   = e.Description;
            dto.isAllDay      = e.IsAllDayEvent;
            dto.location      = e.Location;
            dto.type          = e.Type;
            dto.isOwner       = (e.OwnerId == loggedInUserId);
            dto.isInvited     = invitedEventIds.contains(e.Id) && (e.OwnerId != loggedInUserId);
            dto.attendees     = new List<AttendeeDTO>();
            dtoMap.put(e.Id, dto);
        }
        
        Map<Id, User> contactIdToUserIdMap = new Map<Id, User>();
        List<EventRelation> eRelation = [
            SELECT RelationId
            FROM EventRelation
            WHERE EventId IN :dtoMap.keySet() AND IsInvitee = true
            ORDER BY Relation.Name ASC
        ];
        Set<Id> relationIds = new Set<Id>();
        for(EventRelation er : eRelation){
            relationIds.add(er.RelationId);
        }
        List<User> attnedees = [SELECT FullPhotoUrl, ContactId FROM User WHERE ContactId IN:relationIds];
        for(User u : attnedees){
            contactIdToUserIdMap.put(u.ContactId, u);
        }
        
        for (EventRelation er : [
            SELECT EventId, RelationId, Relation.Name, Relation.Email
            FROM EventRelation
            WHERE EventId IN :dtoMap.keySet() AND IsInvitee = true
            ORDER BY Relation.Name ASC
        ]) {
            if (!dtoMap.containsKey(er.EventId)) continue;
            AttendeeDTO a = new AttendeeDTO();
            a.id       = (String) er.RelationId;
            a.name     = er.Relation.Name;
            a.email    = er.Relation.Email;
            a.photoUrl = contactIdToUserIdMap.get(er.RelationId).FullPhotoUrl != null ? contactIdToUserIdMap.get(er.RelationId).FullPhotoUrl : null;
            dtoMap.get(er.EventId).attendees.add(a);
        }
        
        
        return dtoMap.values();
    }
    
    @AuraEnabled(cacheable=true)
    public static List<UserSearchDTO> searchUsers(String searchTerm) {
        if (String.isBlank(searchTerm) || searchTerm.trim().length() < 2) {
            return new List<UserSearchDTO>();
        }
        
        String q = '%' + searchTerm.trim() + '%';
        List<Profile> profiles = [
            SELECT Id FROM Profile WHERE Name IN :CUSTOMER_PROFILE_NAMES
        ];
        Set<Id> profileIds = new Set<Id>();
        for (Profile p : profiles) profileIds.add(p.Id);
        if (profileIds.isEmpty()) return new List<UserSearchDTO>();
        
        Id currentUserId = UserInfo.getUserId();
        
        List<UserSearchDTO> results = new List<UserSearchDTO>();
        for (User u : [
            SELECT Id, Name, Email, FullPhotoUrl, ContactId
            FROM User
            WHERE IsActive = true
            AND ProfileId IN :profileIds
            AND ContactId != null
            AND Id != :currentUserId
            AND (Name LIKE :q OR Email LIKE :q)
            ORDER BY Name ASC
            LIMIT 10
        ]) {
            UserSearchDTO dto = new UserSearchDTO();
            dto.id       = u.Id;
            dto.name     = u.Name;
            dto.email    = u.Email;
            dto.photoUrl = u.FullPhotoUrl;
            results.add(dto);
        }
        return results;
    }
    
    @AuraEnabled
    public static List<String> checkConflicts(
        String localStartDateTime,
    String localEndDateTime,
    List<String> attendeeIds,
    String excludeEventId
    ) {
        DateTime startDT = parseLocalDT(localStartDateTime);
        DateTime endDT   = parseLocalDT(localEndDateTime);
        
        Id currentUserId    = UserInfo.getUserId();
        Id currentContactId = getCurrentUserContactId();
        
        Set<Id> contactIds = userIdsToContactIds(attendeeIds);
        if (currentContactId != null) contactIds.add(currentContactId);
        
        Set<Id> conflictEventIds = new Set<Id>();
        
        for (Event e : [
            SELECT Id FROM Event
            WHERE OwnerId = :currentUserId
            AND StartDateTime < :endDT AND EndDateTime > :startDT
        ]) {
            if (String.isBlank(excludeEventId) || e.Id != (Id) excludeEventId) {
                conflictEventIds.add(e.Id);
            }
        }
        
        if (!contactIds.isEmpty()) {
            for (EventRelation er : [
                SELECT EventId, RelationId FROM EventRelation
                WHERE RelationId IN :contactIds AND IsInvitee = true
                AND Event.StartDateTime < :endDT AND Event.EndDateTime > :startDT
            ]) {
                if (String.isBlank(excludeEventId) || er.EventId != (Id) excludeEventId) {
                    conflictEventIds.add(er.EventId);
                }
            }
        }
        
        if (conflictEventIds.isEmpty()) return new List<String>();
        
        Set<Id> conflictContactIds = new Set<Id>();
        if (!contactIds.isEmpty()) {
            for (EventRelation er : [
                SELECT RelationId FROM EventRelation
                WHERE EventId IN :conflictEventIds
                AND IsInvitee = true
                AND RelationId IN :contactIds
            ]) {
                conflictContactIds.add(er.RelationId);
            }
        }
        
        List<String> names = new List<String>();
        if (!conflictContactIds.isEmpty()) {
            for (Contact c : [
                SELECT Name FROM Contact
                WHERE Id IN :conflictContactIds
                ORDER BY Name
            ]) {
                names.add(c.Name);
            }
        }
        
        Integer ownedConflicts = [
            SELECT COUNT() FROM Event
            WHERE Id IN :conflictEventIds AND OwnerId = :currentUserId
        ];
        if (ownedConflicts > 0) names.add('You');
        
        return names;
    }
    
    @AuraEnabled
    public static String createEvent(
        String subject,
    String localStartDateTime,
    String localEndDateTime,
    String description,
    List<String> attendeeIds
    ) {
        try {
            DateTime startDT = parseLocalDT(localStartDateTime);
            DateTime endDT   = parseLocalDT(localEndDateTime);
            
            if (startDT <= DateTime.now()) {
                throw new AuraHandledException('Cannot create an event in the past. Please choose a future date and time.');
            }
            if (endDT <= startDT) {
                throw new AuraHandledException('End date/time must be after start date/time.');
            }
            
            Event ev             = new Event();
            ev.OwnerId           = UserInfo.getUserId();
            ev.Subject           = subject;
            ev.StartDateTime     = startDT;
            ev.EndDateTime       = endDT;
            ev.Description       = description;
            ev.DurationInMinutes = (Integer)((endDT.getTime() - startDT.getTime()) / 60000);
            insert ev;
            
            Set<Id> contactIds = userIdsToContactIds(attendeeIds);
            
            if (!contactIds.isEmpty()) {
                List<EventRelation> relations = new List<EventRelation>();
                for (Id cid : contactIds) {
                    relations.add(new EventRelation(
                        EventId    = ev.Id,
                    RelationId = cid,
                    IsInvitee  = true,
                    Status     = 'New'
                        ));
                }
                insert relations;
                
                String t = 'New Event: ' + (String.isBlank(ev.Subject) ? '(No Subject)' : ev.Subject);
                String b = 'You have been invited to "' + (String.isBlank(ev.Subject) ? '(No Subject)' : ev.Subject) + '"'
                    + (ev.StartDateTime != null ? ' on ' + ev.StartDateTime.format('MMM dd, yyyy hh:mm a') : '')
                    + '.';
                
                EventNotificationService.sendAttendeeOnlyNotification(ev.Id, contactIds, t, b);
            }
            
            return ev.Id;
            
        
        } catch (Exception ex) {
            IntegrationLogs.logIntegration('CalendarController.createEvent',
                ex.getTypeName() + ' | Line ' + ex.getLineNumber() + ' | ' + ex.getMessage());
            return '';
        }
    }
    
    @AuraEnabled
    public static String editEvent(
        String eventId,
    String subject,
    String localStartDateTime,
    String localEndDateTime,
    String description,
    List<String> existingContactIds,
    List<String> newAttendeeUserIds
    ) {
        try {
            Event oldEv = [
                SELECT Id, Subject, StartDateTime, EndDateTime, Location, Description, OwnerId
                FROM Event
                WHERE Id = :eventId
                LIMIT 1
            ];
            
            if (oldEv.OwnerId != UserInfo.getUserId()) {
                throw new AuraHandledException('You can only edit events you own.');
            }
            
            DateTime startDT = parseLocalDT(localStartDateTime);
            DateTime endDT   = parseLocalDT(localEndDateTime);
            
            if (startDT <= DateTime.now()) {
                throw new AuraHandledException('Cannot move an event to the past. Please choose a future date and time.');
            }
            if (endDT <= startDT) {
                throw new AuraHandledException('End date/time must be after start date/time.');
            }
            
            Event ev = new Event(
                Id = oldEv.Id,
            Subject = subject,
            StartDateTime = startDT,
            EndDateTime = endDT,
            Description = description,
            DurationInMinutes = (Integer)((endDT.getTime() - startDT.getTime()) / 60000)
                );
            update ev;
            
            Map<Id, SObject> oldMap = new Map<Id, SObject>{ oldEv.Id => oldEv };
            
            EventNotificationService.sendEventNotifications(new Set<Id>{ ev.Id }, false, oldMap);
            
            
            Set<Id> keepContactIds = new Set<Id>();
            if (existingContactIds != null) {
                for (String cid : existingContactIds) {
                    if (String.isNotBlank(cid)) keepContactIds.add((Id) cid);
                }
            }
            keepContactIds.addAll(userIdsToContactIds(newAttendeeUserIds));
            
            List<EventRelation> existingRels = [
                SELECT Id, RelationId
                FROM EventRelation
                WHERE EventId = :ev.Id AND IsInvitee = true
            ];
            Set<Id> currentContactIds  = new Set<Id>();
            Map<Id, Id> contactToRelId = new Map<Id, Id>();
            for (EventRelation er : existingRels) {
                currentContactIds.add(er.RelationId);
                contactToRelId.put(er.RelationId, er.Id);
            }
            
            Set<Id> removedContacts = new Set<Id>();
            List<EventRelation> toDelete = new List<EventRelation>();
            for (Id cid : currentContactIds) {
                if (!keepContactIds.contains(cid)) {
                    removedContacts.add(cid);
                    toDelete.add(new EventRelation(Id = contactToRelId.get(cid)));
                }
            }
            if (!toDelete.isEmpty()) delete toDelete;
            
            if (!removedContacts.isEmpty()) {
                String title = 'Event Invitation Updated';
                String body  = 'Plans have changed, and your invitation to this event has been removed.';
                
                EventNotificationService.sendAttendeeOnlyNotification(
                    ev.Id,
                removedContacts,
                title,
                body
                    );
            }
            
            
            
            Set<Id> addedContacts = new Set<Id>();
            List<EventRelation> toInsert = new List<EventRelation>();
            for (Id cid : keepContactIds) {
                if (!currentContactIds.contains(cid)) {
                    addedContacts.add(cid);
                    toInsert.add(new EventRelation(
                        EventId    = ev.Id,
                    RelationId = cid,
                    IsInvitee  = true,
                    Status     = 'New'
                        ));
                }
            }
            if (!toInsert.isEmpty()) insert toInsert;
            
            if (!addedContacts.isEmpty()) {
                String tAdd = 'Invited: ' + (String.isBlank(subject) ? '(No Subject)' : subject);
                String bAdd = 'You were added to "' + (String.isBlank(subject) ? '(No Subject)' : subject) + '"'
                    + (startDT != null ? ' on ' + startDT.format('MMM dd, yyyy hh:mm a') : '')
                    + '.';
                EventNotificationService.sendAttendeeOnlyNotification(ev.Id, addedContacts, tAdd, bAdd);
            }
            
            
            
            return ev.Id;
            
        }catch (Exception ex) {
              IntegrationLogs.logIntegration('CalendarController.editEvent',
                ex.getTypeName() + ' | Line ' + ex.getLineNumber() + ' | ' + ex.getMessage());
            return '';
        }
    }
    
    private static DateTime parseLocalDT(String raw) {
        if (String.isBlank(raw)) throw new IllegalArgumentException('Empty datetime string');
        String s = raw.endsWith('Z') ? raw.left(raw.length() - 1) : raw;
        s = s.replace('T', ' ');
        if (s.length() == 16) s += ':00';
        List<String> parts     = s.split(' ');
        List<String> dateParts = parts[0].split('-');
        List<String> timeParts = parts[1].split(':');
        return DateTime.newInstance(
            Integer.valueOf(dateParts[0]),
        Integer.valueOf(dateParts[1]),
        Integer.valueOf(dateParts[2]),
        Integer.valueOf(timeParts[0]),
        Integer.valueOf(timeParts[1]),
        timeParts.size() > 2 ? Integer.valueOf(timeParts[2]) : 0
            );
    }
}