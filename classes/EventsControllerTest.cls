@isTest
public class EventsControllerTest {

    private static final String VALID_COUNTRY_CODE = 'US';

    @TestSetup
    static void setupData() {

        Id userId = UserInfo.getUserId();

        insert new Role__c(
            User__c = userId,
            Community_Identity__c = 'Foundation'
        );

        List<Mosambi_Events__c> mosambiList = new List<Mosambi_Events__c>();

        for(Integer i=1; i<=5; i++){
            mosambiList.add(new Mosambi_Events__c(
                Name = 'Event ' + i,
                Event_Format__c = 'Festival',
                Description__c = 'Desc ' + i,
                Start_Date_and_Time__c = System.now().addDays(i),
                End_Date_and_Time__c = System.now().addDays(i+1),
                Approval_Status__c = 'Approved',
                Community_Identity__c = 'Foundation',
                Event_Type__c = 'Hybrid',
                Participation_Type__c = 'Application based',
                Delete_Event__c = false,
                User__c = userId,
                Venue__City__s = 'Test City',
                Venue__CountryCode__s = VALID_COUNTRY_CODE
            ));
        }

        insert mosambiList;

        List<Site_Events__c> siteList = new List<Site_Events__c>();

        for(Mosambi_Events__c m : mosambiList){
            siteList.add(new Site_Events__c(
                Name = m.Name,
                Event_Format__c = m.Event_Format__c,
                Community_Identity__c = m.Community_Identity__c,
                Description__c = m.Description__c,
                Start_Date_and_Time__c = m.Start_Date_and_Time__c,
                End_Date_and_Time__c = m.End_Date_and_Time__c,
                Event_Type__c = m.Event_Type__c,
                Participation_Type__c = m.Participation_Type__c,
                Approval_Status__c = 'Approved',
                User__c = m.User__c,
                Mosambi_Events__c = m.Id,
                Venue__City__s = m.Venue__City__s,
                Venue__CountryCode__s = VALID_COUNTRY_CODE
            ));
        }

        insert siteList;
    }

    
    @isTest
    static void testGetMosambiEvents(){
        Test.startTest();
        List<Site_Events__c> result = EventsController.getMosambiEvents();
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assert(result.size() > 0);
    }

   
    @isTest
    static void testGetMosambiEventsForProfile(){
        Test.startTest();
        List<Site_Events__c> result =
            EventsController.getMosambiEventsforProfile(UserInfo.getUserId());
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assert(result.size() > 0);

        for(Site_Events__c e : result){
            System.assertEquals(UserInfo.getUserId(), e.User__c);
        }
    }

   
    @isTest
    static void testGetEventById(){
        Site_Events__c se = [SELECT Id, Mosambi_Events__c FROM Site_Events__c LIMIT 1];

        Test.startTest();
        Mosambi_Events__c event = EventsController.getEventById(se.Id);
        Test.stopTest();

        System.assertNotEquals(null, event);
        System.assertEquals(se.Mosambi_Events__c, event.Id);
    }

    
    @isTest
    static void testGetTopThreeEventsByUserRole(){
        Test.startTest();
        List<EventsController.EventWrapperforTopThreeEvents> listWrap =
            EventsController.getTopThreeEventsByUserRole();
        Test.stopTest();

        System.assertNotEquals(null, listWrap);
        System.assert(listWrap.size() <= 3);
        System.assert(listWrap.size() > 0);

        for(EventsController.EventWrapperforTopThreeEvents w : listWrap){
            System.assertNotEquals(null, w.formattedDate);
            System.assertNotEquals(null, w.formattedTime);
            System.assertNotEquals(null, w.location);
        }
    }

   
    @isTest
    static void testCreateEvent(){

        Test.startTest();
        Id newId = EventsController.createEvent(
            'New Event',
            'Festival',
            'Description',
            null,
            null,
            'Org Name',
            'Media & Publication',
            null,
            null,
            System.now().addDays(10),
            System.now().addDays(11),
            null,
            'Street',
            'City',
            null,
            '12345',
            VALID_COUNTRY_CODE,
            false,
            null,
            'Hybrid',
            null,
            null,
            null,
            null,
            null,
            'Application based',
            0,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, newId);
        
        Mosambi_Events__c created = [SELECT Id, Approval_Status__c FROM Mosambi_Events__c WHERE Id = :newId];
        
        approvePendingRecord(newId);
        
        // Verify final status
        Mosambi_Events__c evt = [
            SELECT Approval_Status__c
            FROM Mosambi_Events__c
            WHERE Id = :newId
        ];
        
        System.assertEquals('Approved', evt.Approval_Status__c);
        System.assertEquals('Requested', created.Approval_Status__c);
    }

    
    @isTest
    static void testUpdateEvent(){

        Site_Events__c se = [SELECT Id FROM Site_Events__c LIMIT 1];

        Test.startTest();
        Id updatedId = EventsController.updateEvent(
            se.Id,
            'Updated Name',
            'Festival',
            'Updated Desc',
            null,
            null,
            'Org',
            'Media & Publication',
            null,
            null,
            System.now().addDays(20),
            System.now().addDays(21),
            null,
            'Street',
            'City',
            null,
            '12345',
            VALID_COUNTRY_CODE,
            false,
            null,
            'Hybrid',
            null,
            null,
            null,
            null,
            null,
            'Application based',
            0,
            null,
            null,
            null,
            null
        );
        Test.stopTest();
		approvePendingRecord(updatedId);
        System.assertNotEquals(null, updatedId);
    }

    
    @isTest
    static void testRequestEventDeletion(){

        Site_Events__c se = [SELECT Id FROM Site_Events__c LIMIT 1];

        Test.startTest();
        EventsController.requestEventDeletion(se.Id);
        Test.stopTest();

        Mosambi_Events__c updated =
            [SELECT Delete_Event__c FROM Mosambi_Events__c
             WHERE Id IN (SELECT Mosambi_Events__c FROM Site_Events__c WHERE Id = :se.Id)
             LIMIT 1];
        Id mosambiId = [
            SELECT Mosambi_Events__c
            FROM Site_Events__c
            WHERE Id = :se.Id
        ].Mosambi_Events__c;
        
        approvePendingRecord(mosambiId);
        
        System.assertEquals(true, updated.Delete_Event__c);
    }
    
    private static void approvePendingRecord(Id recordId) {

    ProcessInstance pi = [
        SELECT Id
        FROM ProcessInstance
        WHERE TargetObjectId = :recordId
        LIMIT 1
    ];

    ProcessInstanceWorkitem workItem = [
        SELECT Id
        FROM ProcessInstanceWorkitem
        WHERE ProcessInstanceId = :pi.Id
        LIMIT 1
    ];

    Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
    req.setWorkitemId(workItem.Id);
    req.setAction('Approve');
    req.setComments('Approved in test');

    Approval.ProcessResult result = Approval.process(req);

    System.assert(result.isSuccess(), 'Approval should succeed');
}
}