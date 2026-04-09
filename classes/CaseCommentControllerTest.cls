@IsTest
public class CaseCommentControllerTest {

    @IsTest
    static void testCaseCommentController() {
        Case c = new Case(
            Subject = 'Test Case',
            Status  = 'New',
            Origin  = 'Phone'
        );
        insert c;
        CaseComment internalComment = new CaseComment(
            ParentId    = c.Id,
            CommentBody = 'Internal Comment',
            IsPublished = false
        );
        insert internalComment;
        CaseComment publishedComment = new CaseComment(
            ParentId    = c.Id,
            CommentBody = 'Published Comment',
            IsPublished = true
        );
        insert publishedComment;
        String newBody = 'New Comment From Controller ' + System.currentTimeMillis();

        Test.startTest();
        List<CaseComment> comments = CaseCommentController.getInternalComments(c.Id);
        CaseCommentController.createCaseComment(c.Id, newBody);

        Test.stopTest();
        System.assertEquals(1, comments.size(), 'Should return only internal/unpublished comments');
        System.assertEquals('Internal Comment', comments[0].CommentBody, 'Should return internal comment');
        CaseComment internalFromDb = [
            SELECT Id, IsPublished
            FROM CaseComment
            WHERE Id = :comments[0].Id
            LIMIT 1
        ];
        System.assertEquals(false, internalFromDb.IsPublished, 'Internal comment should be unpublished');
        CaseComment created = [
            SELECT Id, ParentId, CommentBody, IsPublished
            FROM CaseComment
            WHERE ParentId = :c.Id
            AND CommentBody = :newBody
            LIMIT 1
        ];

        System.assertEquals(newBody, created.CommentBody, 'Created comment body should match');
        System.assertEquals(true, created.IsPublished, 'Created comment should end as published');
        System.assertEquals(c.Id, created.ParentId, 'Should be linked to the same Case');
    }
}