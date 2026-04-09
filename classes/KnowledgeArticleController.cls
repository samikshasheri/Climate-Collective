public without sharing class KnowledgeArticleController {
    
    @AuraEnabled(cacheable=true)
    public static List<String> getUserRoleCategories() {
        try{
            Set<String> categories = new Set<String>();
            Id currentUserId = UserInfo.getUserId();
            
            List<Role__c> roles = [
            SELECT Community_Identity__c, OwnerId
            FROM Role__c
            WHERE User__c = :currentUserId OR OwnerId = :currentUserId
        ];
            
            for (Role__c r : roles) {
                if (r.Community_Identity__c != null) {
                    categories.add(r.Community_Identity__c);
                }
            }
            
            return new List<String>(categories);
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeArticleController.getUserRoleCategories',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Knowledge__kav> getArticlesByCategory(String categoryName) {
        try{
            if (String.isBlank(categoryName)) {
                return new List<Knowledge__kav>();
            }
            
            List<Knowledge__DataCategorySelection> selections = [
            SELECT ParentId, DataCategoryName
            FROM Knowledge__DataCategorySelection
        ];
            
            Set<Id> articleIds = new Set<Id>();
            for (Knowledge__DataCategorySelection sel : selections) {
                if (sel.DataCategoryName != null &&
                sel.DataCategoryName.equalsIgnoreCase(categoryName)) {
                    articleIds.add(sel.ParentId);
                }
            }
            
            if (articleIds.isEmpty()) {
                return new List<Knowledge__kav>();
            }
            
            return [
            SELECT Id, Title, Summary, UrlName, LastPublishedDate
            FROM Knowledge__kav
            WHERE Id IN :articleIds
            AND PublishStatus = 'Online'
            AND Language = 'en_US'
        ];
        }catch(Exception e){
            
            return null;
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static List<KnowledgeArticleWrapper> getArticlesByKeyword(String keyword) {
        try{
            if (String.isBlank(keyword)) {
                return new List<KnowledgeArticleWrapper>();
            }
            
            Set<String> accessibleCategories = new Set<String>(getUserRoleCategories());
            Set<String> lowerAccessible = new Set<String>();
            for (String c : accessibleCategories) {
                if (c != null) lowerAccessible.add(c.toLowerCase());
            }
            
            if (lowerAccessible.isEmpty()) {
                return new List<KnowledgeArticleWrapper>();
            }
            
            List<Knowledge__kav> matchedArticles = [
            SELECT Id, Title, Summary, UrlName, LastPublishedDate, KnowledgeArticleId
            FROM Knowledge__kav
            WHERE PublishStatus = 'Online'
            AND Language = 'en_US'
            AND Title LIKE :('%' + keyword + '%')
            ORDER BY LastPublishedDate DESC
            LIMIT 100
        ];
            
            if (matchedArticles.isEmpty()) {
                return new List<KnowledgeArticleWrapper>();
            }
            
            Set<Id> matchedIds = new Set<Id>();
            Set<Id> matchedArticleIds = new Set<Id>();
            for (Knowledge__kav a : matchedArticles) {
                matchedIds.add(a.Id);
                if (a.KnowledgeArticleId != null) {
                    matchedArticleIds.add(a.KnowledgeArticleId);
                }
            }
            
            List<Knowledge__DataCategorySelection> selections = [
            SELECT ParentId, DataCategoryName
            FROM Knowledge__DataCategorySelection
            WHERE ParentId IN :matchedIds OR ParentId IN :matchedArticleIds
        ];
            
            Map<Id, String> versionCategoryMap = new Map<Id, String>();
            Map<Id, String> articleCategoryMap = new Map<Id, String>();
            
            for (Knowledge__DataCategorySelection sel : selections) {
                if (sel.DataCategoryName != null) {
                    String parentStr = String.valueOf(sel.ParentId);
                    if (parentStr.startsWith('kA0')) {
                        articleCategoryMap.put(sel.ParentId, sel.DataCategoryName);
                    } else {
                        versionCategoryMap.put(sel.ParentId, sel.DataCategoryName);
                    }
                }
            }
            
            List<KnowledgeArticleWrapper> wrapped = new List<KnowledgeArticleWrapper>();
            for (Knowledge__kav kav : matchedArticles) {
                String category = null;
                
                if (versionCategoryMap.containsKey(kav.Id)) {
                    category = versionCategoryMap.get(kav.Id);
                } else if (kav.KnowledgeArticleId != null && articleCategoryMap.containsKey(kav.KnowledgeArticleId)) {
                    category = articleCategoryMap.get(kav.KnowledgeArticleId);
                }
                
                if (category != null) {
                    wrapped.add(new KnowledgeArticleWrapper(kav, category));
                }
            }
            
            return wrapped;
            
        }catch(Exception e){
            return null;
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static List<KnowledgeArticleWrapper> getAllArticles() {
        try{
            return getArticlesBySingleCategory('Articles');
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeArticleController.getAllArticles',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static List<KnowledgeArticleWrapper> getWhitepapersArticles() {
        try{
            return getArticlesBySingleCategory('Whitepapers');
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeArticleController.getWhitepapersArticles',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static List<KnowledgeArticleWrapper> getCaseStudiesArticles() {
        try{
            return getArticlesBySingleCategory('CaseStudies');
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeArticleController.getCaseStudiesArticles',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static List<KnowledgeArticleWrapper> getReportsArticles() {
        try{
            return getArticlesBySingleCategory('Reports');
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeArticleController.getReportsArticles',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static List<KnowledgeArticleWrapper> getGenericArticles() {
        try{
            return getArticlesBySingleCategory('Generic');
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeArticleController.getGenericArticles',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    private static List<KnowledgeArticleWrapper> getArticlesBySingleCategory(String cat) {
        try{
            
            
            List<Knowledge__DataCategorySelection> allSelections = [
            SELECT ParentId, DataCategoryName
            FROM Knowledge__DataCategorySelection
        ];
            
            
            
            Set<Id> allVersionIds = new Set<Id>();
            Integer matchCount = 0;
            
            for (Knowledge__DataCategorySelection sel : allSelections) {
                if (sel.DataCategoryName != null && sel.DataCategoryName.equalsIgnoreCase(cat)) {
                    allVersionIds.add(sel.ParentId);
                    matchCount++;
                }
            }
            
            
            
            if (allVersionIds.isEmpty()) {
                return new List<KnowledgeArticleWrapper>();
            }
            
            
            
            List<Knowledge__kav> allVersions = [
            SELECT Id, KnowledgeArticleId, PublishStatus
            FROM Knowledge__kav
            WHERE Id IN :allVersionIds
        ];
            
            
            
            Set<Id> knowledgeArticleIds = new Set<Id>();
            for (Knowledge__kav ver : allVersions) {
                if (ver.KnowledgeArticleId != null) {
                    knowledgeArticleIds.add(ver.KnowledgeArticleId);
                    
                }
            }
            
            
            
            List<Knowledge__kav> publishedArticles = [
            SELECT Id, Title, Summary, UrlName, LastPublishedDate, KnowledgeArticleId
            FROM Knowledge__kav
            WHERE KnowledgeArticleId IN :knowledgeArticleIds
            AND PublishStatus = 'Online'
            AND Language = 'en_US'
            ORDER BY LastPublishedDate DESC
        ];
            
            
            
            List<KnowledgeArticleWrapper> wrapped = new List<KnowledgeArticleWrapper>();
            for (Knowledge__kav kav : publishedArticles) {
                wrapped.add(new KnowledgeArticleWrapper(kav, cat));
                
            }
            
            return wrapped;
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeArticleController.getArticlesBySingleCategory',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static List<KnowledgeArticleWrapper> getAllTypesArticles(Boolean isCommunityGuest) {
        try{
            
            
            List<KnowledgeArticleWrapper> allResults = new List<KnowledgeArticleWrapper>();
            
            if (isCommunityGuest == true) {
                allResults.addAll(getGenericArticles());
                
            } else {
                List<KnowledgeArticleWrapper> articles = getAllArticles();
                List<KnowledgeArticleWrapper> whitepapers = getWhitepapersArticles();
                List<KnowledgeArticleWrapper> caseStudies = getCaseStudiesArticles();
                List<KnowledgeArticleWrapper> reports = getReportsArticles();
                List<KnowledgeArticleWrapper> generic = getGenericArticles();
                
                
                
                allResults.addAll(articles);
                allResults.addAll(whitepapers);
                allResults.addAll(caseStudies);
                allResults.addAll(reports);
                allResults.addAll(generic);
            }
            
            Map<Id, KnowledgeArticleWrapper> uniqueMap = new Map<Id, KnowledgeArticleWrapper>();
            for (KnowledgeArticleWrapper wrapper : allResults) {
                if (!uniqueMap.containsKey(wrapper.Id)) {
                    uniqueMap.put(wrapper.Id, wrapper);
                }
            }
            
            List<KnowledgeArticleWrapper> finalResults = uniqueMap.values();
            
            
            
            return finalResults;
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeArticleController.getAllTypesArticles',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static Knowledge__kav getArticleById(Id articleId) {
        try{
            return [
            SELECT Id, Title, UrlName, Summary, FAQ_Answer__c,
                   IsVisibleInPrm, IsVisibleInCsp,
                   IsVisibleInApp, IsVisibleInPkb,
                   CreatedDate, FirstPublishedDate, LastModifiedDate, LastPublishedDate
            FROM Knowledge__kav
            WHERE Id = :articleId
            LIMIT 1
        ];
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeArticleController.getArticleById',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    public class KnowledgeArticleWrapper {
        @AuraEnabled public Id Id { get; set; }
        @AuraEnabled public String Title { get; set; }
        @AuraEnabled public String Summary { get; set; }
        @AuraEnabled public String UrlName { get; set; }
        @AuraEnabled public String Category { get; set; }
        @AuraEnabled public DateTime LastPublishedDate { get; set; }
        
        public KnowledgeArticleWrapper(Knowledge__kav article, String category) {
            this.Id = article.Id;
            this.Title = article.Title;
            this.Summary = article.Summary;
            this.UrlName = article.UrlName;
            this.Category = category;
            this.LastPublishedDate = article.LastPublishedDate;
        }
    }
}