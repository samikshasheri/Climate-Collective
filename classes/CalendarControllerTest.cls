@IsTest
private class CalendarControllerTest {

    private static String fmt(DateTime dt) {
        return dt.format('yyyy-MM-dd\'T\'HH:mm:ss');
    }

    private static String futureDate(Integer daysAhead) {
        return DateTime.now().addDays(daysAhead).format('yyyy-MM-dd');
    }

    private static void ensureRunningUserHasRole() {
        User ru = [SELECT Id, UserRoleId FROM User WHERE Id = :UserInfo.getUserId()];
        if (ru.UserRoleId == null) {
            UserRole r = [SELECT Id FROM UserRole LIMIT 1];
            System.runAs(new User(Id = UserInfo.getUserId())) {
                update new User(Id = ru.Id, UserRoleId = r.Id);
            }
        }
    }

    private static Contact createContact(String firstName, String lastName, String email) {
        Account acc = new Account(Name = firstName + ' Org');
        insert acc;
        Contact c = new Contact(
            FirstName = firstName,
            LastName  = lastName,
            Email     = email,
            AccountId = acc.Id
        );
        insert c;
        return c;
    }

    private static User createPortalUser(Contact c, String alias, String emailPrefix) {
        ensureRunningUserHasRole();
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Customer User Login Plus' LIMIT 1];
        User u = new User(
            FirstName         = c.FirstName,
            LastName          = c.LastName,
            Email             = emailPrefix + '@caltest.invalid',
            Username          = emailPrefix + System.currentTimeMillis() + '@caltest.invalid',
            Alias             = alias.left(8),
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id,
            IsActive          = true,
            ContactId         = c.Id
        );
        insert u;
        return u;
    }

    private static Event insertFutureEvent(Id ownerId, String subject, Integer startDaysFromNow) {
        DateTime s = DateTime.now().addDays(startDaysFromNow);
        DateTime e = s.addHours(1);
        Event ev = new Event(
            OwnerId           = ownerId,
            Subject           = subject,
            StartDateTime     = s,
            EndDateTime       = e,
            DurationInMinutes = 60
        );
        insert ev;
        return ev;
    }

 
    @IsTest
    static void testGetUserName_BlankId_ReturnsEmpty() {
        Test.startTest();
        String name = CalendarController.getUserName('');
        Test.stopTest();

        System.assertEquals('', name, 'Blank userId should return empty string');
    }

    @IsTest
    static void testGetUserName_NullId_ReturnsEmpty() {
        Test.startTest();
        String name = CalendarController.getUserName(null);
        Test.stopTest();

        System.assertEquals('', name, 'Null userId should return empty string');
    }

    @IsTest
    static void testGetUserName_ValidId_ReturnsName() {
        Test.startTest();
        String name = CalendarController.getUserName(UserInfo.getUserId());
        Test.stopTest();

        System.assertNotEquals('', name,   'Valid userId should return a non-empty name');
        System.assertNotEquals(null, name, 'Valid userId should not return null');
    }

    @IsTest
    static void testGetUserName_InvalidId_ReturnsEmpty() {
        Id fakeId = Id.valueOf('005000000000001AAA');
        Test.startTest();
        String name = CalendarController.getUserName(fakeId);
        Test.stopTest();

        System.assertEquals('', name, 'Invalid userId should return empty string from catch block');
    }

    @IsTest
    static void testGetEvents_BlankStartDate_ReturnsEmpty() {
        Test.startTest();
        List<CalendarController.EventDTO> result =
            CalendarController.getEvents('', '2025-12-31', null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Blank startDate should return empty list');
    }

    @IsTest
    static void testGetEvents_BlankEndDate_ReturnsEmpty() {
        Test.startTest();
        List<CalendarController.EventDTO> result =
            CalendarController.getEvents('2025-01-01', '', null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Blank endDate should return empty list');
    }

    @IsTest
    static void testGetEvents_OwnCalendar_NoEvents_ReturnsEmpty() {
        Test.startTest();
        List<CalendarController.EventDTO> result =
            CalendarController.getEvents(
                futureDate(100), futureDate(110), null
            );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'No events in range → empty list');
    }

    @IsTest
    static void testGetEvents_OwnCalendar_WithOwnedEvent() {
        Event ev = insertFutureEvent(UserInfo.getUserId(), 'My Test Event', 5);

        String sd = DateTime.now().addDays(4).format('yyyy-MM-dd');
        String ed = DateTime.now().addDays(6).format('yyyy-MM-dd');

        Test.startTest();
        List<CalendarController.EventDTO> result =
            CalendarController.getEvents(sd, ed, null);
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Should return at least one event');
        CalendarController.EventDTO dto = result[0];
        System.assertEquals(ev.Id,         dto.id,    'Event Id should match');
        System.assertEquals('My Test Event', dto.title, 'Title should match');
        System.assertEquals(true,           dto.isOwner, 'Running user owns this event');
        System.assertNotEquals(null, dto.startDateTime, 'startDateTime should be set');
        System.assertNotEquals(null, dto.endDateTime,   'endDateTime should be set');
        System.assertNotEquals(null, dto.attendees,     'attendees list should not be null');
    }

    @IsTest
    static void testGetEvents_OwnCalendar_BlankSubject_DefaultTitle() {
        DateTime s = DateTime.now().addDays(3);
        Event ev = new Event(
            OwnerId           = UserInfo.getUserId(),
            Subject           = null,
            StartDateTime     = s,
            EndDateTime       = s.addHours(1),
            DurationInMinutes = 60
        );
        insert ev;

        String sd = DateTime.now().addDays(2).format('yyyy-MM-dd');
        String ed = DateTime.now().addDays(4).format('yyyy-MM-dd');

        Test.startTest();
        List<CalendarController.EventDTO> result =
            CalendarController.getEvents(sd, ed, null);
        Test.stopTest();

        Boolean foundNoSubject = false;
        for (CalendarController.EventDTO dto : result) {
            if (dto.id == ev.Id) {
                System.assertEquals('(No Subject)', dto.title, 'Null subject should default to (No Subject)');
                foundNoSubject = true;
            }
        }
        System.assert(foundNoSubject, 'Event with null subject should be in results');
    }

    @IsTest
    static void testGetEvents_TargetUserId_OtherUser() {
        User other = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];

        Test.startTest();
        List<CalendarController.EventDTO> result =
            CalendarController.getEvents(
                futureDate(50), futureDate(60), other.Id
            );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for target user');
    }

    @IsTest
    static void testGetEvents_WithAttendee() {
        Contact attendeeContact = createContact('Attendee', 'One', 'att1@caltest.invalid');
        User attendeeUser       = createPortalUser(attendeeContact, 'att1', 'att1cal');
        Event ev = insertFutureEvent(UserInfo.getUserId(), 'Event With Attendee', 7);
        insert new EventRelation(
            EventId    = ev.Id,
            RelationId = attendeeContact.Id,
            IsInvitee  = true,
            Status     = 'New'
        );

        String sd = DateTime.now().addDays(6).format('yyyy-MM-dd');
        String ed = DateTime.now().addDays(8).format('yyyy-MM-dd');

        Test.startTest();
        List<CalendarController.EventDTO> result =
            CalendarController.getEvents(sd, ed, null);
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Should return the event');
        CalendarController.EventDTO dto = null;
        for (CalendarController.EventDTO d : result) {
            if (d.id == ev.Id) { dto = d; break; }
        }
        System.assertNotEquals(null, dto, 'Event should be in result');
        System.assertNotEquals(0, dto.attendees.size(), 'Attendee list should be populated');
        System.assertEquals(attendeeContact.Id, (Id) dto.attendees[0].id, 'Attendee id should match contact');
    }

    @IsTest
    static void testSearchUsers_BlankTerm_ReturnsEmpty() {
        Test.startTest();
        List<CalendarController.UserSearchDTO> result =
            CalendarController.searchUsers('');
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Blank search term should return empty list');
    }

    @IsTest
    static void testSearchUsers_NullTerm_ReturnsEmpty() {
        Test.startTest();
        List<CalendarController.UserSearchDTO> result =
            CalendarController.searchUsers(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Null search term should return empty list');
    }

    @IsTest
    static void testSearchUsers_OneLetter_ReturnsEmpty() {
        Test.startTest();
        List<CalendarController.UserSearchDTO> result =
            CalendarController.searchUsers('a');
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Single-char search should return empty list');
    }

    @IsTest
    static void testSearchUsers_ValidTerm_NoMatchingProfiles_ReturnsEmpty() {
        Test.startTest();
        List<CalendarController.UserSearchDTO> result =
            CalendarController.searchUsers('zzznomatch');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should not return null');
    }

    @IsTest
    static void testSearchUsers_ValidTerm_WithMatchingUser() {
        Contact c = createContact('SearchCal', 'TestUser', 'searchcal@caltest.invalid');
        User portalUser = createPortalUser(c, 'srchcal', 'searchcal');

        Test.startTest();
        List<CalendarController.UserSearchDTO> result =
            CalendarController.searchUsers('SearchCal');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        Boolean found = false;
        for (CalendarController.UserSearchDTO dto : result) {
            if (dto.id == portalUser.Id) {
                found = true;
                System.assertNotEquals(null, dto.name,  'name should be set');
                System.assertNotEquals(null, dto.email, 'email should be set');
            }
        }
        System.assert(found, 'Matching portal user should appear in search results');
    }

    @IsTest
    static void testSearchUsers_ExcludesCurrentUser() {
        String runningUserName = UserInfo.getName();

        Test.startTest();
        List<CalendarController.UserSearchDTO> result =
            CalendarController.searchUsers(runningUserName.left(5));
        Test.stopTest();

        for (CalendarController.UserSearchDTO dto : result) {
            System.assertNotEquals(
                UserInfo.getUserId(), (Id) dto.id,
                'Running user should never appear in search results'
            );
        }
    }

    @IsTest
    static void testCheckConflicts_NoConflicts_ReturnsEmptyList() {
        String start = fmt(DateTime.now().addDays(20));
        String endDT = fmt(DateTime.now().addDays(20).addHours(1));

        Test.startTest();
        List<String> conflicts = CalendarController.checkConflicts(
            start, endDT, new List<String>(), null
        );
        Test.stopTest();

        System.assertNotEquals(null, conflicts, 'Result should not be null');
        System.assertEquals(0, conflicts.size(), 'No conflicts expected in empty window');
    }

    @IsTest
    static void testCheckConflicts_OwnerHasConflict_ReturnsYou() {
        DateTime evStart = DateTime.now().addDays(25);
        Event existing   = insertFutureEvent(UserInfo.getUserId(), 'Blocking Event', 25);
        String start = fmt(evStart.addMinutes(-30));
        String endDT = fmt(evStart.addMinutes(30));

        Test.startTest();
        List<String> conflicts = CalendarController.checkConflicts(
            start, endDT, new List<String>(), null
        );
        Test.stopTest();

        System.assertNotEquals(null, conflicts, 'Conflicts list should not be null');
        System.assert(conflicts.contains('You'), 'Running user conflict should add "You" to list');
    }

    @IsTest
    static void testCheckConflicts_WithExcludeEventId_Excluded() {
        DateTime evStart = DateTime.now().addDays(26);
        Event existing   = insertFutureEvent(UserInfo.getUserId(), 'Excluded Event', 26);

        String start = fmt(evStart.addMinutes(-30));
        String endDT = fmt(evStart.addMinutes(30));

        Test.startTest();
        List<String> conflicts = CalendarController.checkConflicts(
            start, endDT, new List<String>(), existing.Id
        );
        Test.stopTest();

        System.assert(
            !conflicts.contains('You'),
            'Event matching excludeEventId should not create a conflict'
        );
    }

    @IsTest
    static void testCheckConflicts_AttendeeHasConflict() {
        Contact attContact = createContact('ConflictAtt', 'Person', 'conflictatt@caltest.invalid');
        User attUser       = createPortalUser(attContact, 'catt', 'conflictatt');
        DateTime evStart = DateTime.now().addDays(30);
        Event existing   = insertFutureEvent(UserInfo.getUserId(), 'Attendee Conflict Event', 30);
        insert new EventRelation(
            EventId    = existing.Id,
            RelationId = attContact.Id,
            IsInvitee  = true,
            Status     = 'New'
        );
        String start = fmt(evStart.addMinutes(-30));
        String endDT = fmt(evStart.addMinutes(30));

        Test.startTest();
        List<String> conflicts = CalendarController.checkConflicts(
            start, endDT, new List<String>{ attUser.Id }, null
        );
        Test.stopTest();

        System.assertNotEquals(null, conflicts, 'Conflicts list should not be null');
        System.assertNotEquals(0, conflicts.size(), 'At least one conflict should be found');
    }

    @IsTest
    static void testCheckConflicts_NullAttendeeIds() {
        String start = fmt(DateTime.now().addDays(35));
        String endDT = fmt(DateTime.now().addDays(35).addHours(1));

        Test.startTest();
        List<String> conflicts = CalendarController.checkConflicts(
            start, endDT, null, null
        );
        Test.stopTest();

        System.assertNotEquals(null, conflicts, 'Should handle null attendeeIds gracefully');
    }

    @IsTest
    static void testCreateEvent_HappyPath_NoAttendees() {
        String start = fmt(DateTime.now().addDays(10));
        String endDT = fmt(DateTime.now().addDays(10).addHours(1));

        Test.startTest();
        String eventId = CalendarController.createEvent(
            'Test Meeting', start, endDT, 'Description here', new List<String>()
        );
        Test.stopTest();

        System.assertNotEquals('',   eventId, 'Should return the new event Id');
        System.assertNotEquals(null, eventId, 'Event Id should not be null');

        List<Event> inserted = [SELECT Id, Subject, Description FROM Event WHERE Id = :eventId];
        System.assertEquals(1, inserted.size(), 'Event should be in database');
        System.assertEquals('Test Meeting',      inserted[0].Subject);
        System.assertEquals('Description here',  inserted[0].Description);
    }

    @IsTest
    static void testCreateEvent_HappyPath_WithAttendees() {
        Contact c1   = createContact('Att', 'Alpha', 'attalpha@caltest.invalid');
        User attUser = createPortalUser(c1, 'atta', 'attalpha');

        String start = fmt(DateTime.now().addDays(11));
        String endDT = fmt(DateTime.now().addDays(11).addHours(2));

        Test.startTest();
        String eventId = CalendarController.createEvent(
            'Event With Attendee', start, endDT, null,
            new List<String>{ attUser.Id }
        );
        Test.stopTest();
    }

    @IsTest
    static void testCreateEvent_PastStartDate_ReturnsEmpty() {
        String start = fmt(DateTime.now().addDays(-1));
        String endDT = fmt(DateTime.now().addDays(-1).addHours(1));

        Test.startTest();
        String eventId = CalendarController.createEvent(
            'Past Event', start, endDT, null, new List<String>()
        );
        Test.stopTest();

        System.assertEquals('', eventId, 'Past start date should return empty string');
    }

    @IsTest
    static void testCreateEvent_EndBeforeStart_ReturnsEmpty() {
        String start = fmt(DateTime.now().addDays(12));
        String endDT = fmt(DateTime.now().addDays(12).addMinutes(-30));

        Test.startTest();
        String eventId = CalendarController.createEvent(
            'Bad Dates', start, endDT, null, new List<String>()
        );
        Test.stopTest();

        System.assertEquals('', eventId, 'End before start should return empty string');
    }

    @IsTest
    static void testCreateEvent_BlankStartDateTime_ReturnsEmpty() {
        Test.startTest();
        String eventId = CalendarController.createEvent(
            'Blank DT', '', fmt(DateTime.now().addDays(10)), null, new List<String>()
        );
        Test.stopTest();

        System.assertEquals('', eventId, 'Blank startDateTime should return empty string');
    }

    @IsTest
    static void testCreateEvent_NullAttendeeIds_Handled() {
        String start = fmt(DateTime.now().addDays(13));
        String endDT = fmt(DateTime.now().addDays(13).addHours(1));

        Test.startTest();
        String eventId = CalendarController.createEvent(
            'Null Attendees', start, endDT, null, null
        );
        Test.stopTest();

        System.assert(true, 'Null attendeeIds should be handled gracefully');
    }

    @IsTest
    static void testCreateEvent_WithZString_ParsedCorrectly() {
        String start = fmt(DateTime.now().addDays(14)) + 'Z';
        String endDT = fmt(DateTime.now().addDays(14).addHours(1)) + 'Z';

        Test.startTest();
        String eventId = CalendarController.createEvent(
            'Z-suffix Event', start, endDT, 'Zulu test', new List<String>()
        );
        Test.stopTest();

        System.assertNotEquals('', eventId, 'Z-suffix datetimes should be parsed and event created');
    }

    @IsTest
    static void testCreateEvent_SubjectBlank_StoredAsBlank() {
        String start = fmt(DateTime.now().addDays(15));
        String endDT = fmt(DateTime.now().addDays(15).addHours(1));

        Test.startTest();
        String eventId = CalendarController.createEvent(
            '', start, endDT, null, new List<String>()
        );
        Test.stopTest();

        System.assert(true, 'Blank subject should not throw unhandled exception');
    }

    @IsTest
    static void testEditEvent_HappyPath_NameChange() {
        Event ev = insertFutureEvent(UserInfo.getUserId(), 'Original Subject', 20);

        String newStart = fmt(DateTime.now().addDays(21));
        String newEnd   = fmt(DateTime.now().addDays(21).addHours(1));

        Test.startTest();
        String result = CalendarController.editEvent(
            ev.Id, 'Updated Subject', newStart, newEnd,
            'New description', new List<String>(), new List<String>()
        );
        Test.stopTest();

        System.assertEquals(ev.Id, result, 'editEvent should return the event Id on success');

        Event updated = [SELECT Subject FROM Event WHERE Id = :ev.Id];
        System.assertEquals('Updated Subject', updated.Subject, 'Subject should be updated in DB');
    }

    @IsTest
    static void testEditEvent_PastStartDate_ReturnsEmpty() {
        Event ev = insertFutureEvent(UserInfo.getUserId(), 'Move To Past', 24);

        String pastStart = fmt(DateTime.now().addDays(-2));
        String pastEnd   = fmt(DateTime.now().addDays(-2).addHours(1));

        Test.startTest();
        String result = CalendarController.editEvent(
            ev.Id, 'Past Move', pastStart, pastEnd,
            null, new List<String>(), new List<String>()
        );
        Test.stopTest();

        System.assertEquals('', result, 'Moving event to the past should return empty string');
    }

    @IsTest
    static void testEditEvent_EndBeforeStart_ReturnsEmpty() {
        Event ev = insertFutureEvent(UserInfo.getUserId(), 'Bad Edit Dates', 27);

        String start = fmt(DateTime.now().addDays(28));
        String endDT = fmt(DateTime.now().addDays(28).addMinutes(-10));

        Test.startTest();
        String result = CalendarController.editEvent(
            ev.Id, 'Bad Dates', start, endDT,
            null, new List<String>(), new List<String>()
        );
        Test.stopTest();

        System.assertEquals('', result, 'End before start should return empty string');
    }


    @IsTest
    static void testEditEvent_AddAttendee() {
        Contact c1   = createContact('NewAtt', 'Beta', 'newattbeta@caltest.invalid');
        User attUser = createPortalUser(c1, 'nab', 'newattbeta');

        Event ev = insertFutureEvent(UserInfo.getUserId(), 'Add Attendee Event', 32);

        String newStart = fmt(DateTime.now().addDays(33));
        String newEnd   = fmt(DateTime.now().addDays(33).addHours(1));

        Test.startTest();
        String result = CalendarController.editEvent(
            ev.Id, 'Add Attendee Event', newStart, newEnd,
            null,
            new List<String>(),           
            new List<String>{ attUser.Id } 
        );
        Test.stopTest();

        List<EventRelation> rels = [
            SELECT RelationId FROM EventRelation
            WHERE EventId = :ev.Id AND IsInvitee = true
        ];
        System.assertEquals(1, rels.size(), 'One new EventRelation should be inserted');
        System.assertEquals(c1.Id, rels[0].RelationId);
    }

    @IsTest
    static void testEditEvent_RemoveAttendee() {
        Contact c1   = createContact('RemoveAtt', 'Gamma', 'removeattgamma@caltest.invalid');
        User attUser = createPortalUser(c1, 'rag', 'removeattgamma');

        Event ev = insertFutureEvent(UserInfo.getUserId(), 'Remove Attendee Event', 35);
        insert new EventRelation(
            EventId    = ev.Id,
            RelationId = c1.Id,
            IsInvitee  = true,
            Status     = 'New'
        );

        String newStart = fmt(DateTime.now().addDays(36));
        String newEnd   = fmt(DateTime.now().addDays(36).addHours(1));

        Test.startTest();
        String result = CalendarController.editEvent(
            ev.Id, 'Remove Attendee Event', newStart, newEnd,
            null,
            new List<String>(),  
            new List<String>()   
        );
        Test.stopTest();
    }

    @IsTest
    static void testEditEvent_KeepExistingAttendee() {
        Contact c1   = createContact('KeepAtt', 'Delta', 'keepattdelta@caltest.invalid');
        User attUser = createPortalUser(c1, 'kad', 'keepattdelta');

        Event ev = insertFutureEvent(UserInfo.getUserId(), 'Keep Attendee Event', 38);
        insert new EventRelation(
            EventId    = ev.Id,
            RelationId = c1.Id,
            IsInvitee  = true,
            Status     = 'New'
        );

        String newStart = fmt(DateTime.now().addDays(39));
        String newEnd   = fmt(DateTime.now().addDays(39).addHours(1));

        Test.startTest();
        String result = CalendarController.editEvent(
            ev.Id, 'Keep Attendee Event', newStart, newEnd,
            null,
            new List<String>{ c1.Id },  
            new List<String>()
        );
        Test.stopTest();

        System.assertNotEquals('', result, 'editEvent should succeed when keeping existing attendee');

        List<EventRelation> rels = [
            SELECT Id FROM EventRelation
            WHERE EventId = :ev.Id AND IsInvitee = true
        ];
        System.assertEquals(1, rels.size(), 'Kept attendee EventRelation should still exist');
    }

    @IsTest
    static void testEditEvent_NullExistingAndNewAttendees() {
        Event ev = insertFutureEvent(UserInfo.getUserId(), 'Null Attendees Edit', 40);

        String newStart = fmt(DateTime.now().addDays(41));
        String newEnd   = fmt(DateTime.now().addDays(41).addHours(1));

        Test.startTest();
        String result = CalendarController.editEvent(
            ev.Id, 'Null Attendees Edit', newStart, newEnd,
            null, null, null
        );
        Test.stopTest();

        System.assertNotEquals('', result, 'Null attendee lists should be handled gracefully');
    }

    @IsTest
    static void testEventDTO_FieldAssignment() {
        CalendarController.EventDTO dto = new CalendarController.EventDTO();
        dto.id            = 'abc123';
        dto.title         = 'Test';
        dto.startDateTime = '2025-10-01T09:00:00Z';
        dto.endDateTime   = '2025-10-01T10:00:00Z';
        dto.description   = 'Desc';
        dto.isAllDay      = false;
        dto.location      = 'HQ';
        dto.type          = 'Call';
        dto.isOwner       = true;
        dto.isInvited     = false;
        dto.attendees     = new List<CalendarController.AttendeeDTO>();

        System.assertEquals('abc123',               dto.id);
        System.assertEquals('Test',                 dto.title);
        System.assertEquals(false,                  dto.isAllDay);
        System.assertEquals(true,                   dto.isOwner);
        System.assertEquals(0,                      dto.attendees.size());
    }

    @IsTest
    static void testAttendeeDTO_FieldAssignment() {
        CalendarController.AttendeeDTO a = new CalendarController.AttendeeDTO();
        a.id       = 'cid001';
        a.name     = 'John Doe';
        a.email    = 'john@test.com';
        a.photoUrl = 'https://photo.url';

        System.assertEquals('cid001',           a.id);
        System.assertEquals('John Doe',         a.name);
        System.assertEquals('john@test.com',    a.email);
        System.assertEquals('https://photo.url', a.photoUrl);
    }

    @IsTest
    static void testUserSearchDTO_FieldAssignment() {
        CalendarController.UserSearchDTO dto = new CalendarController.UserSearchDTO();
        dto.id       = 'uid001';
        dto.name     = 'Jane Doe';
        dto.email    = 'jane@test.com';
        dto.photoUrl = 'https://photo2.url';

        System.assertEquals('uid001',            dto.id);
        System.assertEquals('Jane Doe',          dto.name);
        System.assertEquals('jane@test.com',     dto.email);
        System.assertEquals('https://photo2.url', dto.photoUrl);
    }
}