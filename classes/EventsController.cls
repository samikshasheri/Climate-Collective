public with sharing class EventsController {
    @AuraEnabled(cacheable=true)
    public static List<Site_Events__c> getMosambiEvents() {
        try {
            return [
                SELECT Id, Name, Event_Format__c, Community_Identity__c, Description__c,
                       Link_to_Registration_form__c, Start_Date_and_Time__c, End_Date_and_Time__c,
                       Event_Type__c, Participation_Type__c, Approval_Status__c,
                       Profile_Image_Download_Url__c, Time_Zone__c
                FROM Site_Events__c
                WHERE End_Date_and_Time__c > :Datetime.now()
                AND Approval_Status__c = 'Approved'
                ORDER BY End_Date_and_Time__c ASC
            ];
        } catch (Exception e) {
            return null;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Site_Events__c> getMosambiEventsforProfile(Id userId) {
        try {
            return [
                SELECT Id, Name, Event_Format__c, Community_Identity__c, Description__c,
                       Link_to_Registration_form__c, Start_Date_and_Time__c, End_Date_and_Time__c,
                       Event_Type__c, Participation_Type__c, Approval_Status__c,
                       Profile_Image_Download_Url__c, User__c, Time_Zone__c,
                       Mosambi_Events__r.Approval_Status__c, Mosambi_Events__r.Delete_Event__c
                FROM Site_Events__c
                WHERE End_Date_and_Time__c > :Datetime.now()
                AND User__c = :userId
                ORDER BY End_Date_and_Time__c ASC
            ];
        } catch (Exception e) {
            return null;
        }
    }

    @AuraEnabled(cacheable=false)
    public static Mosambi_Events__c getEventById(Id eventId) {
        try {
            Site_Events__c siteEvent = [
                SELECT Id, Mosambi_Events__c
                FROM Site_Events__c
                WHERE Id = :eventId
                LIMIT 1
            ];

            return [
                SELECT Id, Name, Event_Format__c, Description__c, Event_Website__c,
                       Link_to_Registration_form__c, Organiser_s_Name__c, Organiser_Type__c,
                       Event_Partners__c, Partner_Type__c, Start_Date_and_Time__c,
                       End_Date_and_Time__c, Time_Zone__c, Venue__Street__s, Venue__City__s,
                       Venue__StateCode__s, Venue__PostalCode__s, Venue__CountryCode__s,
                       Event_platform_if_virtual__c, Event_Link_if_virtual__c, Event_Type__c,
                       Event_Objectives__c, Target_Audience__c, Event_Theme__c, Event_Domains__c,
                       Event_Sessions__c, Participation_Type__c, Participation_fee__c,
                       Event_Profile_Image__c, Profile_Image_Download_Url__c,
                       Event_Banner_Image__c, Banner_Image_Download_Url__c,
                       Approval_Status__c, Delete_Event__c, User__c
                FROM Mosambi_Events__c
                WHERE Id = :siteEvent.Mosambi_Events__c
                LIMIT 1
            ];
        } catch (Exception e) {
            IntegrationLogs.logIntegration('EventsController.getEventById',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<EventWrapperforTopThreeEvents> getTopThreeEventsByUserRole() {
        try {
            Id currentUserId = UserInfo.getUserId();

            Role__c userRole = [
                SELECT Id, Community_Identity__c
                FROM Role__c
                WHERE User__c = :currentUserId
                LIMIT 1
            ];

            String identity = userRole.Community_Identity__c;
            DateTime now = DateTime.now();

            List<Site_Events__c> events;

            if (identity == 'Individuals' || identity == 'Startup') {
                events = [
                    SELECT Id, Name, Event_Format__c, Description__c, Link_to_Registration_form__c,
                           Start_Date_and_Time__c, End_Date_and_Time__c, Event_Type__c,
                           Participation_Type__c, Event_Banner_Image__c, Venue__City__s,
                           Venue__StateCode__s, Venue__CountryCode__s, Community_Identity__c
                    FROM Site_Events__c
                    WHERE Community_Identity__c IN ('Individuals', 'Startup')
                    AND End_Date_and_Time__c >= :now
                    AND Approval_Status__c = 'Approved'
                    ORDER BY End_Date_and_Time__c ASC
                    LIMIT 3
                ];
            } else {
                events = [
                    SELECT Id, Name, Event_Format__c, Description__c, Link_to_Registration_form__c,
                           Start_Date_and_Time__c, End_Date_and_Time__c, Event_Type__c,
                           Participation_Type__c, Event_Banner_Image__c, Venue__City__s,
                           Venue__StateCode__s, Venue__CountryCode__s, Community_Identity__c
                    FROM Site_Events__c
                    WHERE Community_Identity__c = :identity
                    AND End_Date_and_Time__c >= :now
                    AND Approval_Status__c = 'Approved'
                    ORDER BY End_Date_and_Time__c ASC
                    LIMIT 3
                ];
            }

            List<EventWrapperforTopThreeEvents> wrapped = new List<EventWrapperforTopThreeEvents>();
            for (Site_Events__c event : events) {
                wrapped.add(new EventWrapperforTopThreeEvents(event));
            }
            return wrapped;

        } catch (Exception e) {
                return null;
        }
    }


    @AuraEnabled
    public static Id createEvent(
        String eventName, String eventFormat, String description, String eventWebsite,
        String registrationLink, String organiserName, String organiserType,
        String eventPartners, String partnerType, DateTime startDateTime, DateTime endDateTime,
        String timezone, String venueStreet, String venueCity, String venueState,
        String venuePostalCode, String venueCountry, Boolean eventPlatform, String eventLink,
        String eventType, String eventObjectives, String targetAudience, String eventTheme,
        String eventDomains, String eventSessions, String participationType,
        Decimal participationFee, String profileImageContentVersionId, String profileImageFileName,
        String bannerImageContentVersionId, String bannerImageFileName
    ) {
        try {
            Id currentUserId = UserInfo.getUserId();

            Role__c userRole = [
                SELECT Id, Community_Identity__c
                FROM Role__c
                WHERE User__c = :currentUserId
                LIMIT 1
            ];

            Mosambi_Events__c newEvent = new Mosambi_Events__c();
            newEvent.Approval_Status__c = 'Requested';
            newEvent.Community_Identity__c = userRole.Community_Identity__c;
            newEvent.Delete_Event__c = false;
            newEvent.User__c = currentUserId;

            ApplyEventFields(newEvent, eventName, eventFormat, description, eventWebsite,
                registrationLink, organiserName, organiserType, eventPartners, partnerType,
                startDateTime, endDateTime, timezone, venueStreet, venueCity, venueState,
                venuePostalCode, venueCountry, eventPlatform, eventLink, eventType,
                eventObjectives, targetAudience, eventTheme, eventDomains, eventSessions,
                participationType, participationFee);

            ApplyImages(newEvent, profileImageContentVersionId, profileImageFileName,
                bannerImageContentVersionId, bannerImageFileName);

            insert newEvent;

            SubmitForApproval(newEvent.Id, 'Submitted automatically from Apex');

            return newEvent.Id;

        } catch (Exception e) {
            IntegrationLogs.logIntegration('EventsController.createEvent',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
    }


    @AuraEnabled
    public static Id updateEvent(
        Id eventId, String eventName, String eventFormat, String description, String eventWebsite,
        String registrationLink, String organiserName, String organiserType,
        String eventPartners, String partnerType, DateTime startDateTime, DateTime endDateTime,
        String timezone, String venueStreet, String venueCity, String venueState,
        String venuePostalCode, String venueCountry, Boolean eventPlatform, String eventLink,
        String eventType, String eventObjectives, String targetAudience, String eventTheme,
        String eventDomains, String eventSessions, String participationType,
        Decimal participationFee, String profileImageContentVersionId, String profileImageFileName,
        String bannerImageContentVersionId, String bannerImageFileName
    ) {
        try {
            Site_Events__c siteEvent = [
                SELECT Id, Mosambi_Events__c
                FROM Site_Events__c
                WHERE Id = :eventId
                LIMIT 1
            ];

            Mosambi_Events__c existingEvent = [
                SELECT Id, Approval_Status__c, Delete_Event__c
                FROM Mosambi_Events__c
                WHERE Id = :siteEvent.Mosambi_Events__c
                LIMIT 1
            ];

            RecallPendingApprovals(existingEvent.Id);

            existingEvent.Delete_Event__c = false;

            ApplyEventFields(existingEvent, eventName, eventFormat, description, eventWebsite,
                registrationLink, organiserName, organiserType, eventPartners, partnerType,
                startDateTime, endDateTime, timezone, venueStreet, venueCity, venueState,
                venuePostalCode, venueCountry, eventPlatform, eventLink, eventType,
                eventObjectives, targetAudience, eventTheme, eventDomains, eventSessions,
                participationType, participationFee);

            ApplyImages(existingEvent, profileImageContentVersionId, profileImageFileName,
                bannerImageContentVersionId, bannerImageFileName);

            update existingEvent;

            existingEvent.Approval_Status__c = 'Requested';
            update existingEvent;

            SubmitForApproval(existingEvent.Id, 'Submitted automatically from Apex after update');

            return existingEvent.Id;

        } catch (Exception e) {
            IntegrationLogs.logIntegration('EventsController.updateEvent',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
    }


    @AuraEnabled
    public static void requestEventDeletion(Id eventId) {
        try {
            Site_Events__c siteEvent = [
                SELECT Id, Mosambi_Events__c
                FROM Site_Events__c
                WHERE Id = :eventId
                LIMIT 1
            ];

            Mosambi_Events__c eventToDelete = [
                SELECT Id, Delete_Event__c, Approval_Status__c
                FROM Mosambi_Events__c
                WHERE Id = :siteEvent.Mosambi_Events__c
                LIMIT 1
            ];

            RecallPendingApprovals(eventToDelete.Id);

            eventToDelete.Delete_Event__c = true;
            eventToDelete.Approval_Status__c = 'Requested';
            update eventToDelete;

            SubmitForApproval(eventToDelete.Id, 'Deletion request submitted automatically from Apex');

        } catch (Exception e) {
            IntegrationLogs.logIntegration('EventsController.requestEventDeletion',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
        }
    }

  
    private static void ApplyEventFields(
        Mosambi_Events__c evt,
        String eventName, String eventFormat, String description, String eventWebsite,
        String registrationLink, String organiserName, String organiserType,
        String eventPartners, String partnerType, DateTime startDateTime, DateTime endDateTime,
        String timezone, String venueStreet, String venueCity, String venueState,
        String venuePostalCode, String venueCountry, Boolean eventPlatform, String eventLink,
        String eventType, String eventObjectives, String targetAudience, String eventTheme,
        String eventDomains, String eventSessions, String participationType, Decimal participationFee
    ) {
        evt.Name                          = eventName;
        evt.Event_Format__c               = eventFormat;
        evt.Description__c                = description;
        evt.Event_Website__c              = eventWebsite;
        evt.Link_to_Registration_form__c  = registrationLink;
        evt.Organiser_s_Name__c           = organiserName;
        evt.Organiser_Type__c             = organiserType;
        evt.Event_Partners__c             = eventPartners;
        evt.Partner_Type__c               = partnerType;
        evt.Start_Date_and_Time__c        = startDateTime;
        evt.End_Date_and_Time__c          = endDateTime;
        evt.Time_Zone__c                  = timezone;
        evt.Venue__Street__s              = venueStreet;
        evt.Venue__City__s                = venueCity;
        evt.Venue__StateCode__s           = venueState;
        evt.Venue__PostalCode__s          = venuePostalCode;
        evt.Venue__CountryCode__s         = venueCountry;
        evt.Event_platform_if_virtual__c  = eventPlatform;
        evt.Event_Link_if_virtual__c      = eventLink;
        evt.Event_Type__c                 = eventType;
        evt.Event_Objectives__c           = eventObjectives;
        evt.Target_Audience__c            = targetAudience;
        evt.Event_Theme__c                = eventTheme;
        evt.Event_Domains__c              = eventDomains;
        evt.Event_Sessions__c             = eventSessions;
        evt.Participation_Type__c         = participationType;
        evt.Participation_fee__c          = participationFee;
    }

    private static void ApplyImages(
        Mosambi_Events__c evt,
        String profileImageContentVersionId, String profileImageFileName,
        String bannerImageContentVersionId, String bannerImageFileName
    ) {
        if (String.isNotBlank(profileImageContentVersionId) && String.isNotBlank(profileImageFileName)) {
            FileUploadController.UploadResult result = FileUploadController.generatePublicURL(profileImageContentVersionId);
            if (result != null && result.success) {
                evt.Event_Profile_Image__c        = result.contentDownloadUrl;
                evt.Profile_Image_Download_Url__c = result.contentDownloadUrl;
            }
        }

        if (String.isNotBlank(bannerImageContentVersionId) && String.isNotBlank(bannerImageFileName)) {
            FileUploadController.UploadResult result = FileUploadController.generatePublicURL(bannerImageContentVersionId);
            if (result != null && result.success) {
                evt.Event_Banner_Image__c        = result.contentDownloadUrl;
                evt.Banner_Image_Download_Url__c = result.contentDownloadUrl;
            }
        }
    }

    
    private static void RecallPendingApprovals(Id recordId) {
        List<ProcessInstance> pendingApprovals = [
            SELECT Id
            FROM ProcessInstance
            WHERE TargetObjectId = :recordId
            AND Status = 'Pending'
        ];

        if (pendingApprovals.isEmpty()) return;

        Set<Id> piIds = new Set<Id>();
        for (ProcessInstance pi : pendingApprovals) {
            piIds.add(pi.Id);
        }

        List<ProcessInstanceWorkitem> workItems = [
            SELECT Id
            FROM ProcessInstanceWorkitem
            WHERE ProcessInstanceId IN :piIds
        ];

        for (ProcessInstanceWorkitem workItem : workItems) {
            Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
            req.setWorkitemId(workItem.Id);
            req.setAction('Removed');
            req.setComments('Recalled for update');
            Approval.process(req);
        }
    }

    
    private static void SubmitForApproval(Id recordId, String comments) {
        Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
        req.setObjectId(recordId);
        req.setComments(comments);
        req.setSubmitterId(UserInfo.getUserId());
        req.setProcessDefinitionNameOrId('Mosambi_Event_Approval');
        Approval.process(req);
    }


    public class EventWrapperforTopThreeEvents {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String description;
        @AuraEnabled public String eventFormat;
        @AuraEnabled public String eventType;
        @AuraEnabled public String participationType;
        @AuraEnabled public String registrationUrl;
        @AuraEnabled public String formattedDate;
        @AuraEnabled public String formattedTime;
        @AuraEnabled public String location;
        @AuraEnabled public String bannerImageUrl;
        @AuraEnabled public DateTime startDateTime;

        public EventWrapperforTopThreeEvents(Site_Events__c event) {
            this.id               = event.Id;
            this.name             = event.Name;
            this.description      = event.Description__c;
            this.eventFormat      = event.Event_Format__c;
            this.eventType        = event.Event_Type__c;
            this.participationType = event.Participation_Type__c;
            this.registrationUrl  = event.Link_to_Registration_form__c;
            this.startDateTime    = event.Start_Date_and_Time__c;
            this.bannerImageUrl   = event.Event_Banner_Image__c;

            if (event.Start_Date_and_Time__c != null) {
                this.formattedDate = event.Start_Date_and_Time__c.format('MMM dd, yyyy');
                this.formattedTime = event.Start_Date_and_Time__c.format('hh:mm a');
            }

            List<String> parts = new List<String>();
            if (String.isNotBlank(event.Venue__City__s))        parts.add(event.Venue__City__s);
            if (String.isNotBlank(event.Venue__StateCode__s))   parts.add(event.Venue__StateCode__s);
            if (String.isNotBlank(event.Venue__CountryCode__s)) parts.add(event.Venue__CountryCode__s);
            this.location = parts.isEmpty() ? 'Online Event' : String.join(parts, ', ');
        }
    }
}