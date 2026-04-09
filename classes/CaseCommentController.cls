public without sharing class CaseCommentController {

    @AuraEnabled(cacheable=true)
    public static List<CaseComment> getInternalComments(Id caseId) {
        return [
            SELECT Id,
                   CommentBody,
                   CreatedDate,
                   CreatedBy.Name
            FROM CaseComment
            WHERE ParentId = :caseId
            AND IsPublished = false
            ORDER BY CreatedDate DESC
        ];
    }
	
	@AuraEnabled
    public static void createCaseComment(Id caseId, String commentBody){
        CaseComment comment = new CaseComment(
            ParentId = caseId,
			CommentBody= commentBody,
			IsPublished = false
		);
        insert comment;
        comment.IsPublished= true;
		update comment;
        
    }

}