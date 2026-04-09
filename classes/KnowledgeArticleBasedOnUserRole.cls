public with sharing class KnowledgeArticleBasedOnUserRole {
    
    private static final String SITE_NAME = 'mosambi';
    
    private static String getKnowledgeArticleBaseUrl() {
        try {
            Site s = [
                SELECT Id
                FROM Site
                WHERE Name = :SITE_NAME
                LIMIT 1
            ];
            
            SiteDetail sd = [
                SELECT SecureUrl
                FROM SiteDetail
                WHERE DurableId = :s.Id
                LIMIT 1
            ];
            
            return sd.SecureUrl;
            
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'KnowledgeArticleBasedOnUserRole.getKnowledgeArticleBaseUrl',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage()
            );
            return null;
        }
    }

    private without sharing class ArticleQueryExecutor {
        
        public List<Knowledge__kav> fetchArticles(String includesClause) {
            String query =
                'SELECT Id, Title, Summary, UrlName, FAQ_Answer__c ' +
                'FROM Knowledge__kav ' +
                'WHERE PublishStatus = \'Online\' ' +
                'AND Language = \'en_US\' ' +
                'AND IsLatestVersion = TRUE ' +
                'AND IsVisibleInPkb IN (true, false) ' +
                'AND Roles__c INCLUDES ' + includesClause + ' ' +
                'ORDER BY LastPublishedDate DESC ' +
                'LIMIT 200';
            
            return Database.query(query);
        }
    }
    
    
    public class InputWrapper {
        @InvocableVariable(required=true)
        public Id userId;
    }
    
    
    public class KnowledgeArticleWrapper {
        @InvocableVariable public String KnowledgeTitle;
        @InvocableVariable public String KnowledgeSummary;
        @InvocableVariable public String knowledgeFAQAnswer;
        @InvocableVariable public String KnowledgeUrl;
    }
    
    @InvocableMethod(
        label='Knowledge Articles Based On Role'
        description='Fetch Knowledge articles based on User Community Identity'
        category='Knowledge Articles'
    )
    public static List<List<KnowledgeArticleWrapper>> getKnowledgeArticles(List<InputWrapper> inputs) {
        
        List<List<KnowledgeArticleWrapper>> allResponses = new List<List<KnowledgeArticleWrapper>>();
        
        try {
            if (inputs == null || inputs.isEmpty()) {
                allResponses.add(new List<KnowledgeArticleWrapper>());
                return allResponses;
            }

            for (InputWrapper input : inputs) {

                if (input.userId == null) {
                    allResponses.add(new List<KnowledgeArticleWrapper>());
                    continue;
                }

                Id userId = input.userId;
                
                User u = [
                    SELECT Id, Profile.Name
                    FROM User
                    WHERE Id = :userId
                    LIMIT 1
                ];
                
                if (u.Profile != null && u.Profile.Name == 'Mosambi Profile') {
                    allResponses.add(new List<KnowledgeArticleWrapper>());
                    continue;
                }
                
                
                Set<String> communityIdentities = new Set<String>();
                
                for (Role__c r : [
                    SELECT Community_Identity__c
                    FROM Role__c
                    WHERE User__c = :userId
                    AND Community_Identity__c != null
                ]) {
                    if (!String.isBlank(r.Community_Identity__c)) {
                        for (String val : r.Community_Identity__c.split(';')) {
                            String trimmed = val.trim();
                            if (!String.isBlank(trimmed)) {
                                communityIdentities.add(trimmed);
                            }
                        }
                    }
                }
                
                if (communityIdentities.isEmpty()) {
                    allResponses.add(new List<KnowledgeArticleWrapper>());
                    continue;
                }
                
                
                List<String> formattedValues = new List<String>();
                
                for (String val : communityIdentities) {
                    formattedValues.add('\'' + String.escapeSingleQuotes(val) + '\'');
                }
                
                String includesClause = '(' + String.join(formattedValues, ',') + ')';
                
               
                List<Knowledge__kav> articles = new ArticleQueryExecutor().fetchArticles(includesClause);
                
                
                String baseUrl = getKnowledgeArticleBaseUrl();
                
                
                List<KnowledgeArticleWrapper> articleList = new List<KnowledgeArticleWrapper>();
                
                for (Knowledge__kav article : articles) {
                    KnowledgeArticleWrapper wrapper = new KnowledgeArticleWrapper();
                    wrapper.KnowledgeTitle     = article.Title;
                    wrapper.KnowledgeSummary   = article.Summary;
                    wrapper.knowledgeFAQAnswer = article.FAQ_Answer__c;
                    wrapper.KnowledgeUrl       = (baseUrl != null && article.UrlName != null)
                        ? baseUrl + '/s/article/' + article.UrlName
                        : null;
                    
                    articleList.add(wrapper);
                }
                
                allResponses.add(articleList);
            }
            
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'KnowledgeArticleBasedOnUserRole.getKnowledgeArticles',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage()
            );
            allResponses.add(new List<KnowledgeArticleWrapper>());
        }
        
        return allResponses;
    }
}