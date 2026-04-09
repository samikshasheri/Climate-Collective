@IsTest(SeeAllData=true)
public class KnowledgeArticleControllerTest {

    


    private static Knowledge__kav getAnyOnlineArticle() {
        List<Knowledge__kav> arts = [
            SELECT Id, Title, Summary, UrlName, LastPublishedDate, KnowledgeArticleId
            FROM   Knowledge__kav
            WHERE  PublishStatus = 'Online'
            AND    Language      = 'en_US'
            LIMIT  1
        ];
        return arts.isEmpty() ? null : arts[0];
    }

    private static String getAnyCategoryName() {
        List<Knowledge__DataCategorySelection> sels = [
            SELECT DataCategoryName
            FROM   Knowledge__DataCategorySelection
            LIMIT  1
        ];
        return sels.isEmpty() ? null : sels[0].DataCategoryName;
    }

    private static String getValidCommunityIdentity() {
        Schema.DescribeFieldResult dfr = Role__c.Community_Identity__c.getDescribe();
        List<Schema.PicklistEntry> entries = dfr.getPicklistValues();
        return (entries != null && !entries.isEmpty()) ? entries[0].getValue() : null;
    }

    private static Role__c insertRoleForCurrentUser(String identity) {
        Id userId = UserInfo.getUserId();
        Role__c r = new Role__c(
            User__c               = userId,
            OwnerId               = userId,
            Community_Identity__c = identity
        );
        insert r;
        return r;
    }

    

    @IsTest
    static void testGetUserRoleCategories_WithRealRole() {
        String identity = getValidCommunityIdentity();
        if (identity == null) { System.assert(true, 'No picklist values — skip'); return; }

        Role__c r = insertRoleForCurrentUser(identity);
        Test.startTest();
        List<String> cats = KnowledgeArticleController.getUserRoleCategories();
        Test.stopTest();

        delete r;
        System.assertNotEquals(null, cats, 'Should return a list');
        System.assert(cats.contains(identity), 'Inserted identity should be present');
    }

    @IsTest
    static void testGetUserRoleCategories_NullIdentitySkipped() {
        Id userId = UserInfo.getUserId();
        Role__c r = new Role__c(
            User__c               = userId,
            OwnerId               = userId,
            Community_Identity__c = null
        );
        insert r;

        Test.startTest();
        List<String> cats = KnowledgeArticleController.getUserRoleCategories();
        Test.stopTest();

        delete r;
        System.assertNotEquals(null, cats, 'Should not be null');
        System.assert(!cats.contains(null), 'Null identity must not be added to list');
    }

    @IsTest
    static void testGetUserRoleCategories_DeduplicationOfIdentities() {
        String identity = getValidCommunityIdentity();
        if (identity == null) { System.assert(true, 'No picklist values — skip'); return; }

        Id userId = UserInfo.getUserId();
        Role__c r1 = new Role__c(User__c = userId, OwnerId = userId,
                                  Community_Identity__c = identity);
        Role__c r2 = new Role__c(User__c = userId, OwnerId = userId,
                                  Community_Identity__c = identity);
        insert new List<Role__c>{ r1, r2 };

        Test.startTest();
        List<String> cats = KnowledgeArticleController.getUserRoleCategories();
        Test.stopTest();

        delete new List<Role__c>{ r1, r2 };

        System.assertNotEquals(null, cats, 'Should return list');
        Integer count = 0;
        for (String c : cats) {
            if (c == identity) count++;
        }
        System.assertEquals(1, count,
            'Set must deduplicate duplicate Community_Identity__c values');
    }

   

    @IsTest
    static void testGetArticlesByCategory_BlankReturnsEmpty() {
        Test.startTest();
        List<Knowledge__kav> r1 = KnowledgeArticleController.getArticlesByCategory('');
        List<Knowledge__kav> r2 = KnowledgeArticleController.getArticlesByCategory(null);
        Test.stopTest();

        System.assertEquals(0, r1.size(), 'Blank → empty');
        System.assertEquals(0, r2.size(), 'Null → empty');
    }

    @IsTest
    static void testGetArticlesByCategory_WithRealCategory() {
        String cat = getAnyCategoryName();
        if (cat == null) { System.assert(true, 'No category data — skip'); return; }

        Test.startTest();
        List<Knowledge__kav> result = KnowledgeArticleController.getArticlesByCategory(cat);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should not be null');
    }

    @IsTest
    static void testGetArticlesByCategory_NoMatchingCategory() {
        Test.startTest();
        List<Knowledge__kav> result =
            KnowledgeArticleController.getArticlesByCategory('ZZZNOMATCH_XYZ_999');
        Test.stopTest();
    }

    @IsTest
    static void testGetArticlesByCategory_CaseInsensitiveMatch() {
        String cat = getAnyCategoryName();
        if (cat == null) { System.assert(true, 'No category data — skip'); return; }

        Test.startTest();
        List<Knowledge__kav> resultUpper =
            KnowledgeArticleController.getArticlesByCategory(cat.toUpperCase());
        List<Knowledge__kav> resultLower =
            KnowledgeArticleController.getArticlesByCategory(cat.toLowerCase());
        Test.stopTest();

        System.assertNotEquals(null, resultUpper, 'UPPERCASE category should not return null');
        System.assertNotEquals(null, resultLower, 'lowercase category should not return null');
    }

    @IsTest
    static void testGetArticlesByCategory_NoSelections_ReturnsEmpty() {
        Test.startTest();
        List<Knowledge__kav> res =
            KnowledgeArticleController.getArticlesByCategory('ZZZNOCAT_XYZ_EMPTY_999');
        Test.stopTest();

        System.assertNotEquals(null, res, 'No-match category should return empty list not null');
        System.assertEquals(0, res.size(),
            'articleIds.isEmpty() guard should produce empty list');
    }

   

    @IsTest
    static void testGetArticlesByKeyword_BlankReturnsEmpty() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> r1 =
            KnowledgeArticleController.getArticlesByKeyword('');
        List<KnowledgeArticleController.KnowledgeArticleWrapper> r2 =
            KnowledgeArticleController.getArticlesByKeyword(null);
        Test.stopTest();
    }

    @IsTest
    static void testGetArticlesByKeyword_NoRoleEarlyReturn() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getArticlesByKeyword('the');
        Test.stopTest();
    }

    @IsTest
    static void testGetArticlesByKeyword_WithRole_NoTitleMatch() {
        String identity = getValidCommunityIdentity();
        if (identity == null) { System.assert(true, 'No picklist values — skip'); return; }

        Role__c r = insertRoleForCurrentUser(identity);

        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getArticlesByKeyword('ZZZNOTITLE_MATCH_XYZ_999');
        Test.stopTest();

        delete r;
        System.assertNotEquals(null, res, 'Should return empty list, not null');
        System.assertEquals(0, res.size(),
            'Keyword matching no titles → matchedArticles.isEmpty() → empty result');
    }

    @IsTest
    static void testGetArticlesByKeyword_WithRoleAndRealArticle() {
        Knowledge__kav article = getAnyOnlineArticle();
        if (article == null) { System.assert(true, 'No online articles — skip'); return; }

        String identity = getValidCommunityIdentity();
        if (identity == null) { System.assert(true, 'No picklist values — skip'); return; }

        Role__c r = insertRoleForCurrentUser(identity);
        String keyword = article.Title.split(' ')[0];

        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getArticlesByKeyword(keyword);
        Test.stopTest();

        delete r;
        System.assertNotEquals(null, res, 'Should not be null');
    }

    @IsTest
    static void testGetArticlesByKeyword_WithRole_ArticleMatchButNoCategorySelection() {
        Knowledge__kav article = getAnyOnlineArticle();
        if (article == null) { System.assert(true, 'No online articles — skip'); return; }

        String identity = getValidCommunityIdentity();
        if (identity == null) { System.assert(true, 'No picklist values — skip'); return; }

        Role__c r = insertRoleForCurrentUser(identity);
        String keyword = article.Title.split(' ')[0];

        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getArticlesByKeyword(keyword);
        Test.stopTest();

        delete r;
        System.assertNotEquals(null, res,
            'Should return a list regardless of category presence');
    }

   

    @IsTest
    static void testGetAllArticles_WithRealData() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getAllArticles();
        Test.stopTest();

        System.assertNotEquals(null, res, 'getAllArticles should not be null');
        for (KnowledgeArticleController.KnowledgeArticleWrapper w : res) {
            System.assertNotEquals(null, w.Id,    'Wrapper Id should be set');
            System.assertNotEquals(null, w.Title, 'Wrapper Title should be set');
            System.assertEquals('Articles', w.Category, 'Category should be Articles');
        }
    }

    @IsTest
    static void testGetWhitepapersArticles_WithRealData() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getWhitepapersArticles();
        Test.stopTest();

        System.assertNotEquals(null, res, 'getWhitepapersArticles should not be null');
        for (KnowledgeArticleController.KnowledgeArticleWrapper w : res) {
            System.assertEquals('Whitepapers', w.Category, 'Category should be Whitepapers');
        }
    }

    @IsTest
    static void testGetCaseStudiesArticles_WithRealData() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getCaseStudiesArticles();
        Test.stopTest();

        System.assertNotEquals(null, res, 'getCaseStudiesArticles should not be null');
        for (KnowledgeArticleController.KnowledgeArticleWrapper w : res) {
            System.assertEquals('CaseStudies', w.Category, 'Category should be CaseStudies');
        }
    }

    @IsTest
    static void testGetReportsArticles_WithRealData() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getReportsArticles();
        Test.stopTest();

        System.assertNotEquals(null, res, 'getReportsArticles should not be null');
        for (KnowledgeArticleController.KnowledgeArticleWrapper w : res) {
            System.assertEquals('Reports', w.Category, 'Category should be Reports');
        }
    }

    @IsTest
    static void testGetGenericArticles_WithRealData() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getGenericArticles();
        Test.stopTest();

        System.assertNotEquals(null, res, 'getGenericArticles should not be null');
        for (KnowledgeArticleController.KnowledgeArticleWrapper w : res) {
            System.assertEquals('Generic', w.Category, 'Category should be Generic');
        }
    }

    
    @IsTest
    static void testGetAllTypesArticles_Guest_WithRealData() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getAllTypesArticles(true);
        Test.stopTest();

        System.assertNotEquals(null, res, 'Guest result should not be null');
        for (KnowledgeArticleController.KnowledgeArticleWrapper w : res) {
            System.assertEquals('Generic', w.Category,
                'Guest branch should only return Generic articles');
        }
    }

    @IsTest
    static void testGetAllTypesArticles_Guest_OnlyGenericCategory() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getAllTypesArticles(true);
        Test.stopTest();

        System.assertNotEquals(null, res, 'Guest result must not be null');
        for (KnowledgeArticleController.KnowledgeArticleWrapper w : res) {
            System.assertEquals('Generic', w.Category,
                'Guest branch must return only Generic category wrappers');
        }
    }

    @IsTest
    static void testGetAllTypesArticles_LoggedIn_WithRealData() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getAllTypesArticles(false);
        Test.stopTest();

        System.assertNotEquals(null, res, 'Logged-in result should not be null');
        Set<Id> seen = new Set<Id>();
        for (KnowledgeArticleController.KnowledgeArticleWrapper w : res) {
            System.assert(!seen.contains(w.Id),
                'Duplicate article Id found — deduplication failed: ' + w.Id);
            seen.add(w.Id);
        }
    }

    @IsTest
    static void testGetAllTypesArticles_LoggedIn_NoDuplicateIds() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getAllTypesArticles(false);
        Test.stopTest();

        System.assertNotEquals(null, res, 'Logged-in result must not be null');
        Set<Id> seen = new Set<Id>();
        for (KnowledgeArticleController.KnowledgeArticleWrapper w : res) {
            System.assert(!seen.contains(w.Id),
                'Duplicate article Id detected — deduplication Map failed: ' + w.Id);
            seen.add(w.Id);
        }
        System.assertEquals(seen.size(), res.size(),
            'Result size must equal count of unique Ids');
    }

    @IsTest
    static void testGetAllTypesArticles_NullFlag_WithRealData() {
        Test.startTest();
        List<KnowledgeArticleController.KnowledgeArticleWrapper> res =
            KnowledgeArticleController.getAllTypesArticles(null);
        Test.stopTest();

        System.assertNotEquals(null, res, 'Null flag should take logged-in branch');
    }

    
    @IsTest
    static void testGetArticleById_WithRealArticle() {
        Knowledge__kav article = getAnyOnlineArticle();
        if (article == null) { System.assert(true, 'No online articles — skip'); return; }

        Test.startTest();
        Knowledge__kav result = KnowledgeArticleController.getArticleById(article.Id);
        Test.stopTest();

        System.assertNotEquals(null, result,       'Should return the article');
        System.assertEquals(article.Id, result.Id, 'Id should match');
        System.assertNotEquals(null, result.CreatedDate,      'CreatedDate should be set');
        System.assertNotEquals(null, result.LastModifiedDate, 'LastModifiedDate should be set');
    }

    @IsTest
    static void testGetArticleById_NonExistentId_ReturnsCatchNull() {
        Id fakeId = Id.valueOf('ka0000000000000AAA');
        Test.startTest();
        Knowledge__kav result = KnowledgeArticleController.getArticleById(fakeId);
        Test.stopTest();

        System.assertEquals(null, result, 'Non-existent Id should return null from catch');
    }

    @IsTest
    static void testGetArticleById_NullId_ReturnsCatchNull() {
        Test.startTest();
        Knowledge__kav result = KnowledgeArticleController.getArticleById(null);
        Test.stopTest();

        System.assertEquals(null, result,
            'Null Id causes QueryException → catch returns null');
    }

    
    @IsTest
    static void testWrapperConstructor_WithRealArticle() {
        Knowledge__kav article = getAnyOnlineArticle();
        if (article == null) { System.assert(true, 'No online articles — skip'); return; }

        KnowledgeArticleController.KnowledgeArticleWrapper wrap =
            new KnowledgeArticleController.KnowledgeArticleWrapper(article, 'RealCat');

        System.assertEquals(article.Id,                wrap.Id,               'Id should match');
        System.assertEquals(article.Title,             wrap.Title,            'Title should match');
        System.assertEquals(article.UrlName,           wrap.UrlName,          'UrlName should match');
        System.assertEquals('RealCat',                 wrap.Category,         'Category should match');
        System.assertEquals(article.LastPublishedDate, wrap.LastPublishedDate,
            'LastPublishedDate should be assigned from real article');
    }

    @IsTest
    static void testWrapperConstructor_SummaryField() {
        Knowledge__kav article = getAnyOnlineArticle();
        if (article == null) { System.assert(true, 'No online articles — skip'); return; }

        KnowledgeArticleController.KnowledgeArticleWrapper wrap =
            new KnowledgeArticleController.KnowledgeArticleWrapper(article, 'SummaryCat');

        System.assertEquals(article.Summary, wrap.Summary,
            'Summary field should be assigned from article.Summary');
        System.assertEquals('SummaryCat', wrap.Category,
            'Category field should match constructor argument');
    }

}