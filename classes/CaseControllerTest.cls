@IsTest
public class CaseControllerTest {
    @TestSetup
    static void setup() {
        insert new Contact(
            LastName = 'Test Contact',
            Email = 'test@test.com'
        );
    }

    @IsTest
    static void testCreateCase_WithContact_Success() {
        Contact c = [SELECT Id FROM Contact LIMIT 1];

        Test.startTest();
        Id caseId = CaseController.createCase(
            'Test Subject',
            'Test Description',
            'High',
            'Problem',
            'John Doe',
            'john@test.com',
            '9999999999',
            c.Id
        );
        Test.stopTest();

        Case cs = [
            SELECT Subject, Description, Guest_User__c, ContactId, Status, Origin, Type,
                   SuppliedName, SuppliedEmail, SuppliedPhone
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];

        System.assertEquals('Test Subject',      cs.Subject);
        System.assertEquals('Test Description',  cs.Description);
        System.assertEquals(false,               cs.Guest_User__c, 'Guest_User__c should be false when contactId is provided');
        System.assertEquals(c.Id,                cs.ContactId);
        System.assertEquals('New',               cs.Status);
        System.assertEquals('Web',               cs.Origin);
        System.assertEquals('Problem',           cs.Type);
        System.assertEquals('John Doe',          cs.SuppliedName);
        System.assertEquals('john@test.com',     cs.SuppliedEmail);
        System.assertEquals('9999999999',        cs.SuppliedPhone);
    }

    @IsTest
    static void testCreateCase_GuestUser_Success() {
        Test.startTest();
        Id caseId = CaseController.createCase(
            'Guest User Case',
            'Guest Description',
            'Medium',
            'Question',
            'Guest User',
            'guest@test.com',
            '1234567890',
            null
        );
        Test.stopTest();

        Case cs = [
            SELECT Subject, Guest_User__c, ContactId, SuppliedName, SuppliedEmail, SuppliedPhone
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];

        System.assertEquals('Guest User Case', cs.Subject);
        System.assertEquals(true,              cs.Guest_User__c, 'Guest_User__c should be true when contactId is null');
        System.assertEquals(null,              cs.ContactId);
        System.assertEquals('Guest User',      cs.SuppliedName);
        System.assertEquals('guest@test.com',  cs.SuppliedEmail);
        System.assertEquals('1234567890',      cs.SuppliedPhone);
    }

    @IsTest
    static void testCreateCase_MinimalFields() {
        Test.startTest();
        Id caseId = CaseController.createCase(
            'Minimal Case',
            'Minimal Description',
            null,
            null,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        Case cs = [
            SELECT Subject, Description, Guest_User__c, Type, SuppliedName
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];

        System.assertEquals('Minimal Case',        cs.Subject);
        System.assertEquals('Minimal Description', cs.Description);
        System.assertEquals(true,                  cs.Guest_User__c);
        System.assertEquals(null,                  cs.Type);
        System.assertEquals(null,                  cs.SuppliedName);
    }

    @IsTest
    static void testCreateCase_AllOptionalFields_Populated() {
        Contact c = [SELECT Id FROM Contact LIMIT 1];

        Test.startTest();
        Id caseId = CaseController.createCase(
            'Full Fields Case',
            'Full Description',
            'Low',
            'Feature Request',
            'Jane Smith',
            'jane@example.com',
            '5550001234',
            c.Id
        );
        Test.stopTest();

        Case cs = [
            SELECT Subject, Type, SuppliedName, SuppliedEmail, SuppliedPhone, ContactId
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];

        System.assertEquals('Full Fields Case',   cs.Subject);
        System.assertEquals('Feature Request',    cs.Type);
        System.assertEquals('Jane Smith',         cs.SuppliedName);
        System.assertEquals('jane@example.com',   cs.SuppliedEmail);
        System.assertEquals('5550001234',         cs.SuppliedPhone);
        System.assertEquals(c.Id,                 cs.ContactId);
    }

    @IsTest
    static void testCreateCase_ReturnsNonNullId() {
        Test.startTest();
        Id caseId = CaseController.createCase(
            'ID Check Case',
            'Checking returned ID',
            null, null, null, null, null, null
        );
        Test.stopTest();

        System.assertNotEquals(null, caseId, 'createCase should return a non-null Case Id');
    }

    @IsTest
    static void testGetInternalComments_WithComments() {
        Case testCase = new Case(Subject = 'Test Case', Description = 'Test', Status = 'New', Origin = 'Web');
        insert testCase;

        List<CaseComment> comments = new List<CaseComment>{
            new CaseComment(ParentId = testCase.Id, CommentBody = 'First comment'),
            new CaseComment(ParentId = testCase.Id, CommentBody = 'Second comment')
        };
        insert comments;

        Test.startTest();
        List<CaseComment> result = CaseController.getInternalComments(testCase.Id);
        Test.stopTest();

        System.assertEquals(2, result.size(), 'Should return 2 comments');
        System.assertNotEquals(null, result[0].CommentBody,   'Comment body should be populated');
        System.assertNotEquals(null, result[0].CreatedDate,   'CreatedDate should be populated');
        System.assertNotEquals(null, result[0].Id,            'Comment Id should be populated');
        System.assert(
            result[0].CreatedDate >= result[1].CreatedDate,
            'Comments should be ordered by CreatedDate descending'
        );
    }

    @IsTest
    static void testGetInternalComments_NoComments() {
        Case testCase = new Case(Subject = 'Test Case', Description = 'Test', Status = 'New', Origin = 'Web');
        insert testCase;

        Test.startTest();
        List<CaseComment> result = CaseController.getInternalComments(testCase.Id);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty list when no comments exist');
    }

    @IsTest
    static void testGetInternalComments_NullCaseId() {
        Test.startTest();
        List<CaseComment> result = CaseController.getInternalComments(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty list when caseId is null');
    }

    @IsTest
    static void testCreateCaseComment_Success() {
        Case testCase = new Case(Subject = 'Comment Test Case', Status = 'New', Origin = 'Web');
        insert testCase;

        Test.startTest();
        CaseController.createCaseComment(testCase.Id, 'This is a valid comment.');
        Test.stopTest();

        List<CaseComment> comments = [
            SELECT Id, CommentBody, IsPublished
            FROM CaseComment
            WHERE ParentId = :testCase.Id
        ];

        System.assertEquals(1,                          comments.size(),             'One comment should have been inserted');
        System.assertEquals('This is a valid comment.', comments[0].CommentBody,     'Comment body should match');
        System.assertEquals(true,                       comments[0].IsPublished,     'Comment should be published');
    }

    @IsTest
    static void testCreateCaseComment_MultipleComments() {
        Case testCase = new Case(Subject = 'Multi Comment Case', Status = 'New', Origin = 'Web');
        insert testCase;

        Test.startTest();
        CaseController.createCaseComment(testCase.Id, 'First comment');
        CaseController.createCaseComment(testCase.Id, 'Second comment');
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM CaseComment WHERE ParentId = :testCase.Id];
        System.assertEquals(2, count, 'Two comments should have been inserted');
    }


    @IsTest
    static void testCreateCaseComment_LongBody_Success() {
        Case testCase = new Case(Subject = 'Long Comment Case', Status = 'New', Origin = 'Web');
        insert testCase;

        String longBody = 'A'.repeat(3000);

        Test.startTest();
        CaseController.createCaseComment(testCase.Id, longBody);
        Test.stopTest();

        List<CaseComment> comments = [SELECT CommentBody FROM CaseComment WHERE ParentId = :testCase.Id];
        System.assertEquals(1, comments.size(), 'Long comment should be saved successfully');
        System.assertEquals(longBody, comments[0].CommentBody, 'Full comment body should be persisted');
    }
    
    
    @IsTest
	static void testCreateCase_CatchBlock_SubjectTooLong() {
    String longSubject = 'A'.repeat(300);

    Test.startTest();
    Id caseId = CaseController.createCase(
        longSubject,
        'desc',
        null, null, null, null, null, null
    );
    Test.stopTest();

    System.assertEquals(null, caseId, 'Should return null when insert fails and catch executes');
}
    
    @IsTest
	static void testCreateCaseComment_Catch_MissingCaseId() {
    Test.startTest();
    CaseController.createCaseComment(null, 'Hello');
    Test.stopTest();

    System.assertEquals(0, [SELECT COUNT() FROM CaseComment]);
}
    @IsTest
	static void testCreateCaseComment_Catch_BlankComment() {
    Case c = new Case(Subject='x', Status='New', Origin='Web');
    insert c;

    Test.startTest();
    CaseController.createCaseComment(c.Id, '');
    Test.stopTest();

    System.assertEquals(0, [SELECT COUNT() FROM CaseComment WHERE ParentId = :c.Id]);
}

}