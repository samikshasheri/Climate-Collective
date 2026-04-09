public class KnowledgeArticleWrapper {
    @AuraEnabled public String Id;
    @AuraEnabled public String Title;
    @AuraEnabled public String Summary;
    @AuraEnabled public String UrlName;
    @AuraEnabled public String Category;
    @AuraEnabled public String LastPublishedDate;
    
    public KnowledgeArticleWrapper(Knowledge__kav kav, String category) {
        this.Id = kav.Id;
        this.Title = kav.Title;
        this.Summary = kav.Summary;
        this.UrlName = kav.UrlName;
        this.Category = category;
        this.LastPublishedDate = 
            (kav.LastPublishedDate != null)
                ? kav.LastPublishedDate.format('MMM dd, yyyy')
                : '';
    }
}