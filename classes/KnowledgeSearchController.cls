public with sharing class KnowledgeSearchController {
        
        private static final String SITE_NAME = 'mosambi';
        private static final Set<String> CUSTOMER_PROFILE_NAMES = new Set<String>{'Mosambi Admins', 'Customer User Login Plus'};
        
        private static final List<String> TARGET_CATEGORIES = new List<String>{
            'Generic', 'Whitepapers', 'CaseStudies', 'Articles', 'Reports'
        };
        private static final List<String> GENERIC_ONLY = new List<String>{ 'Generic' };
        
        // =======================
        // SITE URL
        // =======================
        private static String getKnowledgeArticleBaseUrl() {
            try{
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
                
            }catch(Exception e){
                IntegrationLogs.logIntegration('KnowledgeSearchController.getKnowledgeArticleBaseUrl',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
                return null;
            }
            
        }
        
        // =======================
        // CLEAN KEYWORD
        // Strips punctuation that breaks SOSL or contains() checks
        // Preserves hyphens (meaningful in terms like "purpose-driven")
        // =======================
        private static String cleanKeyword(String keyword) {
            try{
                if (String.isBlank(keyword)) return keyword;
                // Remove all punctuation except hyphens and spaces
                keyword = keyword.replaceAll('[^a-zA-Z0-9\\-\\s]', '');
                // Collapse multiple spaces
                keyword = keyword.trim().replaceAll('\\s+', ' ');
                return keyword;
                
            }catch(Exception e){
                IntegrationLogs.logIntegration('KnowledgeSearchController.cleanKeyword',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
                return null;
            }
            
        }
        
        // =======================
        // BUILD SOSL SAFE TERM
        // For SOSL specifically:
        //   - Replace hyphens with space (hyphen = NOT operator in SOSL)
        //   - Remove single-char words
        //   - Remove stop words
        // =======================
        private static String buildSoslSearchString(String keyword) {
            try{
                List<String> soslStopWords = new List<String>{
                    'what', 'why', 'how', 'when', 'where', 'who', 'which',
                    'is', 'are', 'was', 'were', 'be', 'been', 'being',
                    'the', 'a', 'an', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for',
                    'of', 'with', 'from', 'by', 'about', 'as', 'into', 'through',
                    'does', 'do', 'did', 'can', 'could', 'should', 'would',
                    'give', 'me', 'tell', 'explain', 'describe', 'show',
                    'more', 'most', 'very', 'just', 'also', 'than', 'its', 'it', 'if'
                };
                
                // Replace hyphens with space BEFORE splitting (hyphen = NOT in SOSL)
                String normalized = keyword.toLowerCase().replace('-', ' ');
                
                List<String> words = normalized.split(' ');
                List<String> soslTerms = new List<String>();
                
                for (String word : words) {
                    String trimmed = word.trim();
                    // Skip blanks, single chars, and stop words
                    if (String.isNotBlank(trimmed)
                        && trimmed.length() >= 2
                    && !soslStopWords.contains(trimmed)) {
                        soslTerms.add(String.escapeSingleQuotes(trimmed));
                    }
                }
                
                if (soslTerms.isEmpty()) return null;
                
                return String.join(soslTerms, ' OR ');
                
            }catch(Exception e){
                IntegrationLogs.logIntegration('KnowledgeSearchController.buildSoslSearchString',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
                return null;
            }
            
        }
        
        // =======================
        // INVOCABLE METHOD
        // =======================
        @InvocableMethod(
        label='Search Knowledge Base'
            description='Supports multiple keywords separated by comma or AND'
            category='Knowledge'
            )
        public static List<AgentResponse> searchKnowledgeBase(List<AgentRequest> requests) {
            try{
                List<AgentResponse> responses = new List<AgentResponse>();
                
                for (AgentRequest request : requests) {
                    
                    List<String> allowedCategories = resolveCategories(request.userId);
                    
                    // Split multiple keywords
                    List<String> keywords = splitKeywords(request.searchKeyword);
                    
                    if (keywords.size() == 1) {
                        // Single keyword - existing behavior
                        List<KnowledgeArticleWrapper> articles = processSearch(keywords[0], allowedCategories);
                        
                        AgentResponse response = articles.isEmpty()
                            ? buildNoResultsResponse(allowedCategories)
                            : buildArticleResponse(articles, keywords[0]);
                        
                        response.currentUserId = request.userId;
                        response.allCategories = String.join(allowedCategories, ', ');
                        response.totalCategories = allowedCategories.size();
                        response.totalArticlesFound = articles.size();
                        
                        responses.add(response);
                        
                    } else {
                        // Multiple keywords
                        AgentResponse response = processMultipleKeywords(keywords, allowedCategories, request.userId);
                        responses.add(response);
                    }
                }
                
                return responses;
                
            }catch(Exception e){
                IntegrationLogs.logIntegration('KnowledgeSearchController.searchKnowledgeBase',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
                return null;
            }
            
            
        }
        
        // =======================
        // SPLIT KEYWORDS
        // =======================
        private static List<String> splitKeywords(String searchKeyword) {
            try{
                if (String.isBlank(searchKeyword)) {
                    return new List<String>{ '' };
                }
                
                List<String> keywords = new List<String>();
                
                String normalized = searchKeyword.toLowerCase();
                
                // Replace " and " with ","
                normalized = normalized.replace(' and ', ',');
                
                // Split by comma
                List<String> parts = normalized.split(',');
                
                for (String part : parts) {
                    String trimmed = part.trim();
                    if (String.isNotBlank(trimmed)) {
                        keywords.add(trimmed);
                    }
                }
                
                // If no splits occurred, return original
                if (keywords.isEmpty()) {
                    keywords.add(searchKeyword.trim());
                }
                
                
                return keywords;
                
            }catch(Exception e){
                IntegrationLogs.logIntegration('KnowledgeSearchController.splitKeywords',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
                return null;
            }
            
        }
        
        // =======================
        // PROCESS SINGLE SEARCH
        // =======================
        private static List<KnowledgeArticleWrapper> processSearch(
            String keyword,
        List<String> allowedCategories
        ) {
            try{
                List<KnowledgeArticleWrapper> articles;
                
                if (String.isNotBlank(keyword)) {
                    // Try exact title match first
                    articles = findExactArticle(keyword, allowedCategories);
                    
                    // If no exact match -> fallback to keyword search
                    if (articles.isEmpty()) {
                        articles = performArticleSearch(keyword, allowedCategories);
                    }
                } else {
                    articles = getAllArticles(allowedCategories);
                }
                
                return articles;
                
            }catch(Exception e){
                IntegrationLogs.logIntegration('KnowledgeSearchController.processSearch',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
                return null;
            }
            
        }
        
        // =======================
        // PROCESS MULTIPLE KEYWORDS
        // =======================
        private static AgentResponse processMultipleKeywords(
            List<String> keywords,
        List<String> allowedCategories,
        String userId
        ) {
            try{
                AgentResponse response = new AgentResponse();
                response.success = true;
                response.currentUserId = userId;
                response.allCategories = String.join(allowedCategories, ', ');
                response.totalCategories = allowedCategories.size();
                
                String baseUrl = getKnowledgeArticleBaseUrl();
                String combinedResponse = '';
                Integer totalArticles = 0;
                
                for (Integer i = 0; i < keywords.size(); i++) {
                    String keyword = keywords[i];
                    
                    List<KnowledgeArticleWrapper> articles = processSearch(keyword, allowedCategories);
                    
                    if (i > 0) {
                        combinedResponse += '\n---\n\n';
                    }
                    
                    combinedResponse += '📚 Articles Related to "' + keyword + '"\n\n';
                    
                    if (articles.isEmpty()) {
                        combinedResponse += 'No articles found for this topic.\n';
                    } else {
                        combinedResponse += 'Found ' + articles.size() + ' article(s)\n\n';
                        
                        Integer articleNum = 1;
                        for (KnowledgeArticleWrapper a : articles) {
                            combinedResponse += articleNum++ + '. ' + a.Title + '\n';
                            combinedResponse += '📝 ' + a.Summary + '\n';
                            combinedResponse += '🔗 ' + baseUrl + '/s/article/' + a.UrlName + '\n\n';
                            if (articleNum > 25) break;
                        }
                        
                        totalArticles += articles.size();
                    }
                }
                
                response.formattedResponse = combinedResponse;
                response.totalArticlesFound = totalArticles;
                response.message = 'Search completed for ' + keywords.size() + ' topics';
                
                return response;
                
            }catch(Exception e){
                IntegrationLogs.logIntegration('KnowledgeSearchController.processMultipleKeywords',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
                return null;
            }
            
        }
        
        // =======================
        // CATEGORY RESOLUTION
        // =======================
        private static List<String> resolveCategories(String userId) {
            try{
                if (String.isBlank(userId)) {
                    return GENERIC_ONLY;
                }
                
                if (userId.equalsIgnoreCase('guest')) {
                    
                    return GENERIC_ONLY;
                }
                
                List<User> users = [
            SELECT Profile.Name
            FROM User
            WHERE Id = :userId
            LIMIT 1
        ];
                
                if (users.isEmpty()) {
                    
                    return GENERIC_ONLY;
                }
                
                User u = users[0];
               
                
                return CUSTOMER_PROFILE_NAMES.contains(u.Profile.Name)
                    ? TARGET_CATEGORIES
                    : GENERIC_ONLY;
                
            }catch(Exception e){
                IntegrationLogs.logIntegration('KnowledgeSearchController.resolveCategories',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
                return null;
            }
            
        }
        
        // =======================
        // SEARCH (SOSL)
        // =======================
        private static List<KnowledgeArticleWrapper> performArticleSearch(
            String keyword,
        List<String> allowedCategories
        ) {
            try{
                List<KnowledgeArticleWrapper> wrapped = new List<KnowledgeArticleWrapper>();
                if (String.isBlank(keyword)) return wrapped;
                
                // Clean keyword (removes ?, !, etc. but keeps hyphens for contains() later)
                keyword = cleanKeyword(keyword);
                if (String.isBlank(keyword)) return wrapped;
                
                // Build SOSL-safe search string (hyphens replaced, stop words removed, single chars removed)
                String soslSearchString = buildSoslSearchString(keyword);
                
                if (String.isBlank(soslSearchString)) {
                    
                    return wrapped;
                }
                
            String soslQuery = 'FIND {' + soslSearchString + '} IN ALL FIELDS ' +
            'RETURNING Knowledge__kav(' +
                'Id, Title, Summary, UrlName, LastPublishedDate ' +
                'WHERE PublishStatus = \'Online\' ' +
                'AND Language = \'en_US\' ' +
                'AND IsLatestVersion = TRUE' +
                ') LIMIT 200';
            
            
            
            List<List<SObject>> results = Search.query(soslQuery);
            
            if (results.isEmpty() || results[0].isEmpty()) {
                
                return wrapped;
            }
            
            
            
            Set<Id> ids = new Set<Id>();
            for (SObject s : results[0]) {
                ids.add(s.Id);
            }
            
            // Filter by meaningful keywords (uses original cleaned keyword with hyphens intact)
            Set<Id> keywordFilteredIds = filterByAllKeywords(ids, keyword);
            
            
            Set<Id> filteredIds = filterByCategories(keywordFilteredIds, allowedCategories);
            
            
            getCategoryMap(filteredIds, allowedCategories);
            
            for (SObject s : results[0]) {
                Knowledge__kav kav = (Knowledge__kav)s;
                if (filteredIds.contains(kav.Id)) {
                    wrapped.add(new KnowledgeArticleWrapper(kav));
                }
            }
            
            return wrapped;
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeSearchController.performArticleSearch',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    // =======================
    // KEYWORD FILTER
    // =======================
    @TestVisible
    private static Set<Id> filterByAllKeywords(Set<Id> articleIds, String keyword) {
        try{
           
            // Clean keyword before filtering to remove ? and other special chars
            keyword = cleanKeyword(keyword);
           
            
            // Remove common stop words
            List<String> stopWords = new List<String>{
                'what', 'why', 'how', 'when', 'where', 'who', 'which',
                'is', 'are', 'was', 'were', 'be', 'been', 'being',
                'the', 'a', 'an', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for',
                'of', 'with', 'from', 'by', 'about', 'as', 'into', 'through',
                'does', 'do', 'did', 'can', 'could', 'should', 'would',
                'give', 'me', 'tell', 'explain', 'describe', 'show',
                'article', 'articles', 'difference', 'between', 'more', 'most',
                'very', 'just', 'also', 'than', 'its', 'it', 'if'
            };
            
            List<String> words = keyword.toLowerCase().split(' ');
            List<String> meaningfulKeywords = new List<String>();
            
            for (String word : words) {
                String cleaned = word.trim();
                if (String.isNotBlank(cleaned) &&
                    cleaned.length() >= 3 &&
                !stopWords.contains(cleaned)) {
                    meaningfulKeywords.add(cleaned);
                }
            }
            
           
            
            // If no meaningful keywords, return all
            if (meaningfulKeywords.isEmpty()) {
                
                return articleIds;
            }
            
            // If only 1 meaningful keyword, return all (SOSL already filtered)
            if (meaningfulKeywords.size() == 1) {
                
                return articleIds;
            }
            
            // For 2+ meaningful keywords, check if MOST are present
            List<Knowledge__kav> articles = [
            SELECT Id, Title, Summary, FAQ_Answer__c
            FROM Knowledge__kav
            WHERE Id IN :articleIds
        ];
            
           
            
            Set<Id> filteredIds = new Set<Id>();
            
            for (Knowledge__kav article : articles) {
                String combinedText = '';
                if (article.Title != null) combinedText += article.Title + ' ';
                if (article.Summary != null) combinedText += article.Summary + ' ';
                if (article.FAQ_Answer__c != null) {
                    String cleaned = article.FAQ_Answer__c.stripHtmlTags();
                    cleaned = cleaned.replace('&nbsp;', ' ');
                    cleaned = cleaned.replace('&amp;', '&');
                    combinedText += cleaned;
                }
                
                combinedText = combinedText.toLowerCase();
                
                Integer matchCount = 0;
                
                for (String word : meaningfulKeywords) {
                    Boolean wordFound = false;
                    
                    // Exact match
                    if (combinedText.contains(word)) {
                        wordFound = true;
                    }
                    // Hyphen variation: "purpose-driven" matches "purpose driven" and vice versa
                    else if (word.contains('-') && combinedText.contains(word.replace('-', ' '))) {
                        wordFound = true;
                    }
                    else if (combinedText.contains(word.replace(' ', '-'))) {
                        wordFound = true;
                    }
                    // Plural: add 's'
                    else if (combinedText.contains(word + 's')) {
                        wordFound = true;
                    }
                    // 'ies' ending
                    else if (word.endsWith('y') && combinedText.contains(word.substring(0, word.length()-1) + 'ies')) {
                        wordFound = true;
                    }
                    // Singular when search is plural with 's'
                    else if (word.endsWith('s') && word.length() > 3 && combinedText.contains(word.substring(0, word.length()-1))) {
                        wordFound = true;
                    }
                    // Singular when search is plural with 'ies'
                    else if (word.endsWith('ies') && word.length() > 4) {
                        String singular = word.substring(0, word.length()-3) + 'y';
                        if (combinedText.contains(singular)) {
                            wordFound = true;
                        }
                    }
                    // Stem matching (first 5 chars)
                    else if (word.length() >= 5) {
                        String stem = word.substring(0, 5);
                        if (combinedText.contains(stem)) {
                            wordFound = true;
                        }
                    }
                    
                    if (wordFound) {
                        matchCount++;
                    }
                }
                
                // Include article if at least 50% of meaningful keywords match
                // OR if 2+ keywords match
                Decimal matchPercentage = (Decimal)matchCount / meaningfulKeywords.size();
                
                
                
                if (matchPercentage >= 0.5 || matchCount >= 2) {
                    filteredIds.add(article.Id);
                    
                } else {
                   
                }
            }
            
            
            return filteredIds;
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeSearchController.filterByAllKeywords',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    // =======================
    // GET ALL ARTICLES
    // =======================
    private static List<KnowledgeArticleWrapper> getAllArticles(List<String> allowedCategories) {
        try{
            Set<Id> filteredIds = filterByCategories(null, allowedCategories);
            if (filteredIds.isEmpty()) return new List<KnowledgeArticleWrapper>();
            
            List<Knowledge__kav> articles = [
            SELECT Id, Title, Summary, UrlName, LastPublishedDate
            FROM Knowledge__kav
            WHERE PublishStatus = 'Online'
            AND Language = 'en_US'
            AND IsLatestVersion = TRUE
            AND Id IN :filteredIds
            ORDER BY LastPublishedDate DESC
            LIMIT 200
        ];
            
            Map<Id, String> categoryMap = getCategoryMap(filteredIds, allowedCategories);
            
            List<KnowledgeArticleWrapper> wrapped = new List<KnowledgeArticleWrapper>();
            for (Knowledge__kav kav : articles) {
                wrapped.add(new KnowledgeArticleWrapper(kav));
            }
            
            return wrapped;
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeSearchController.getAllArticles',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
        
    }
    
    // =======================
    // CATEGORY FILTER
    // =======================
    private static Set<Id> filterByCategories(
        Set<Id> existingIds,
    List<String> allowedCategories
    ) {
        try{
            List<Knowledge__DataCategorySelection> selections = [
            SELECT ParentId, DataCategoryName
            FROM Knowledge__DataCategorySelection
        ];
            
            Map<Id, Set<String>> articleToCats = new Map<Id, Set<String>>();
            for (Knowledge__DataCategorySelection sel : selections) {
                if (!articleToCats.containsKey(sel.ParentId)) {
                    articleToCats.put(sel.ParentId, new Set<String>());
                }
                articleToCats.get(sel.ParentId).add(sel.DataCategoryName);
            }
            
            Set<Id> result = new Set<Id>();
            
            for (Id articleId : articleToCats.keySet()) {
                
                if (existingIds != null && !existingIds.contains(articleId)) continue;
                
                for (String allowed : allowedCategories) {
                    for (String actual : articleToCats.get(articleId)) {
                        if (allowed.equalsIgnoreCase(actual)) {
                            result.add(articleId);
                            break;
                        }
                    }
                }
            }
            return result;
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeSearchController.filterByCategories',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    // =======================
    // CATEGORY MAP
    // =======================
    @TestVisible
    private static Map<Id, String> getCategoryMap(
        Set<Id> articleIds,
    List<String> allowedCategories
    ) {
        try{
            Map<Id, String> mapResult = new Map<Id, String>();
            if (articleIds.isEmpty()) return mapResult;
            
            for (Knowledge__DataCategorySelection sel : [
            SELECT ParentId, DataCategoryName
            FROM Knowledge__DataCategorySelection
            WHERE ParentId IN :articleIds
        ]) {
                for (String allowed : allowedCategories) {
                    if (allowed.equalsIgnoreCase(sel.DataCategoryName)
                    && !mapResult.containsKey(sel.ParentId)) {
                        mapResult.put(sel.ParentId, sel.DataCategoryName);
                    }
                }
            }
            return mapResult;
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeSearchController.getCategoryMap',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    // =======================
    // RESPONSES
    // =======================
    @TestVisible
    private static AgentResponse buildArticleResponse(
        List<KnowledgeArticleWrapper> articles,
    String searchedKeyword
    ) {
        try{
            AgentResponse res = new AgentResponse();
            String baseUrl = getKnowledgeArticleBaseUrl();
            
            String text = 'Found ' + articles.size() + ' article(s)\n\n';
            Integer i = 1;
            
            for (KnowledgeArticleWrapper a : articles) {
                text += i++ + '. ' + a.Title + '\n';
                text += '📝 ' + a.Summary + '\n';
                text += '🔗 ' + baseUrl + '/s/article/' + a.UrlName + '\n\n';
                if (i > 25) break;
            }
            
            res.success = true;
            res.formattedResponse = text;
            res.message = 'Search completed successfully';
            return res;
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeSearchController.buildArticleResponse',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    private static AgentResponse buildNoResultsResponse(List<String> allowedCategories) {
        try{
            AgentResponse res = new AgentResponse();
            res.success = true;
            res.message = 'No results found';
            res.formattedResponse =
                'No articles found in categories: ' + String.join(allowedCategories, ', ');
            return res;
            
        }catch(Exception e ){
            IntegrationLogs.logIntegration('KnowledgeSearchController.buildNoResultsResponse',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    // =======================
    // EXACT ARTICLE MATCH
    // =======================
    private static String normalizeQuestion(String input) {
        try{
            if (String.isBlank(input)) return null;
            
            String q = input.toLowerCase();
            
            // Remove common question phrases
            List<String> junk = new List<String>{ 'what is', 'what are', 'define', 'explain', 'tell me about' };
            for (String j : junk) q = q.replace(j, '');
            
            // Allow hyphens and colons, remove only other punctuation (including ?)
            q = q.replaceAll('[^a-z0-9 :\\-]', '');
            q = q.trim().replaceAll('\\s+', ' ');
            
            return q;
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeSearchController.normalizeQuestion',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    private static List<KnowledgeArticleWrapper> findExactArticle(
        String searchKeyword,
    List<String> allowedCategories
    ) {
        try{
            String normalized = normalizeQuestion(searchKeyword);
            if (String.isBlank(normalized)) return new List<KnowledgeArticleWrapper>();
            
            List<Knowledge__kav> matches = [
            SELECT Id, Title, Summary, UrlName, LastPublishedDate
            FROM Knowledge__kav
            WHERE PublishStatus = 'Online'
            AND Language = 'en_US'
            AND IsLatestVersion = TRUE
            AND Title = :normalized
            LIMIT 2
        ];
            
            if (matches.size() != 1) {
                return new List<KnowledgeArticleWrapper>();
            }
            
            // Check category
            Set<Id> allowedIds = filterByCategories(new Set<Id>{ matches[0].Id }, allowedCategories);
            if (!allowedIds.contains(matches[0].Id)) return new List<KnowledgeArticleWrapper>();
            
            return new List<KnowledgeArticleWrapper>{ new KnowledgeArticleWrapper(matches[0]) };
            
        }catch(Exception e){
            IntegrationLogs.logIntegration('KnowledgeSearchController.findExactArticle',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return null;
        }
        
    }
    
    // =======================
    // REQUEST / RESPONSE
    // =======================
    public class AgentRequest {
        @InvocableVariable public String searchKeyword;
        @InvocableVariable public String userId;
    }
    
    public class AgentResponse {
        @InvocableVariable public Boolean success;
        @InvocableVariable public String message;
        @InvocableVariable public String currentUserId;
        @InvocableVariable public String allCategories;
        @InvocableVariable public Integer totalCategories;
        @InvocableVariable public Integer totalArticlesFound;
        @InvocableVariable public String formattedResponse;
    }
    
    // =======================
    // WRAPPER
    // =======================
    public class KnowledgeArticleWrapper {
        public Id articleId;
        public String Title;
        public String Summary;
        public String UrlName;
        public DateTime LastPublishedDate;
        
        public KnowledgeArticleWrapper(Knowledge__kav kav) {
            articleId = kav.Id;
            Title = kav.Title;
            Summary = kav.Summary;
            UrlName = kav.UrlName;
            LastPublishedDate = kav.LastPublishedDate;
        }
    }
}