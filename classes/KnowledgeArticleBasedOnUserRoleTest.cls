@isTest
private class KnowledgeArticleBasedOnUserRoleTest {
    
   
    private static final String COMMUNITY_STARTUP    = 'Startup';
    private static final String COMMUNITY_INVESTOR   = 'Investor';
    private static final String COMMUNITY_FOUNDATION = 'Foundation';
    private static final String COMMUNITY_ESO        = 'ESO';
    
    
    private static User createUser(String lastName, String profileName) {
        Profile p = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];
        User u = new User(
            FirstName         = 'Test',
            LastName          = lastName,
            Email             = lastName.toLowerCase() + '@testorg.com',
            Username          = lastName.toLowerCase() + '@testorg.com.test' + System.currentTimeMillis(),
            Alias             = lastName.left(8),
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id
        );
        insert u;
        return u;
    }
    
    private static Role__c createRole(Id userId, String communityIdentity) {
        Role__c role = new Role__c(
            User__c               = userId,
            Community_Identity__c = communityIdentity,
            isPrimary__c          = true
        );
        insert role;
        return role;
    }
    
    private static Knowledge__kav createArticle(String title, String summary, String faqAnswer, String roles) {
        Knowledge__kav article = new Knowledge__kav(
            Title         = title,
            UrlName       = title.replaceAll(' ', '-').toLowerCase() + '-' + System.currentTimeMillis(),
            Summary       = summary,
            FAQ_Answer__c = faqAnswer,
            Roles__c      = roles,
            Language      = 'en_US'
        );
        insert article;
        
        Knowledge__kav inserted = [
            SELECT Id, KnowledgeArticleId
            FROM Knowledge__kav
            WHERE Id = :article.Id
            LIMIT 1
        ];
        
        KbManagement.PublishingService.publishArticle(inserted.KnowledgeArticleId, true);
        
        return [
            SELECT Id, Title, Summary, FAQ_Answer__c, KnowledgeArticleId
            FROM Knowledge__kav
            WHERE KnowledgeArticleId = :inserted.KnowledgeArticleId
            AND PublishStatus = 'Online'
            AND IsLatestVersion = true
            LIMIT 1
        ];
    }
    
    @isTest
    static void testNullInput_ReturnsEmpty() {
        Test.startTest();
        List<List<KnowledgeArticleBasedOnUserRole.KnowledgeArticleWrapper>> result =
            KnowledgeArticleBasedOnUserRole.getKnowledgeArticles(null);
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Null input should return one outer entry');
        System.assertEquals(0, result[0].size(), 'Null input inner list should be empty');
    }
    
    @isTest
    static void testEmptyInput_ReturnsEmpty() {
        Test.startTest();
        List<List<KnowledgeArticleBasedOnUserRole.KnowledgeArticleWrapper>> result =
            KnowledgeArticleBasedOnUserRole.getKnowledgeArticles(
                new List<KnowledgeArticleBasedOnUserRole.InputWrapper>()
            );
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Empty input should return one outer entry');
        System.assertEquals(0, result[0].size(), 'Empty input inner list should be empty');
    }
    
    @isTest
    static void testNullUserId_ReturnsEmpty() {
        KnowledgeArticleBasedOnUserRole.InputWrapper wrapper =
            new KnowledgeArticleBasedOnUserRole.InputWrapper();
        wrapper.userId = null;
        
        Test.startTest();
        List<List<KnowledgeArticleBasedOnUserRole.KnowledgeArticleWrapper>> result =
            KnowledgeArticleBasedOnUserRole.getKnowledgeArticles(
                new List<KnowledgeArticleBasedOnUserRole.InputWrapper>{ wrapper }
            );
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should return one outer entry');
        System.assertEquals(0, result[0].size(), 'Null userId inner list should be empty');
    }

    @isTest
    static void testMosambiProfile_ReturnsEmpty() {
        List<Profile> profiles = [SELECT Id FROM Profile WHERE Name = 'Mosambi Profile' LIMIT 1];
        if (profiles.isEmpty()) {
            return;
        }
        
        User u = createUser('MosambiUser', 'Mosambi Profile');
        
        KnowledgeArticleBasedOnUserRole.InputWrapper wrapper =
            new KnowledgeArticleBasedOnUserRole.InputWrapper();
        wrapper.userId = u.Id;
        
        Test.startTest();
        List<List<KnowledgeArticleBasedOnUserRole.KnowledgeArticleWrapper>> result =
            KnowledgeArticleBasedOnUserRole.getKnowledgeArticles(
                new List<KnowledgeArticleBasedOnUserRole.InputWrapper>{ wrapper }
            );
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should return one outer entry');
        System.assertEquals(0, result[0].size(), 'Mosambi Profile user inner list should be empty');
    }
    
    @isTest
    static void testUserWithNoRoles_ReturnsEmpty() {
        User u = createUser('NoRoleUser', 'Standard User');
        
        KnowledgeArticleBasedOnUserRole.InputWrapper wrapper =
            new KnowledgeArticleBasedOnUserRole.InputWrapper();
        wrapper.userId = u.Id;
        
        Test.startTest();
        List<List<KnowledgeArticleBasedOnUserRole.KnowledgeArticleWrapper>> result =
            KnowledgeArticleBasedOnUserRole.getKnowledgeArticles(
                new List<KnowledgeArticleBasedOnUserRole.InputWrapper>{ wrapper }
            );
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should return one outer entry');
        System.assertEquals(0, result[0].size(), 'User with no roles inner list should be empty');
    }

    @isTest
    static void testUserWithRole_NoMatchingArticles_ReturnsEmpty() {
        User u = createUser('NoArticleUser', 'Standard User');
        createRole(u.Id, COMMUNITY_FOUNDATION);
        
        KnowledgeArticleBasedOnUserRole.InputWrapper wrapper =
            new KnowledgeArticleBasedOnUserRole.InputWrapper();
        wrapper.userId = u.Id;
        
        Test.startTest();
        List<List<KnowledgeArticleBasedOnUserRole.KnowledgeArticleWrapper>> result =
            KnowledgeArticleBasedOnUserRole.getKnowledgeArticles(
                new List<KnowledgeArticleBasedOnUserRole.InputWrapper>{ wrapper }
            );
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should return one outer entry');
        System.assertEquals(0, result[0].size(), 'Should return empty inner list when no matching articles');
    }
    


    @isTest
    static void testCatchBlock_InvalidUserId_TriggersCatch() {
        KnowledgeArticleBasedOnUserRole.InputWrapper w =
            new KnowledgeArticleBasedOnUserRole.InputWrapper();
        w.userId = (Id)'005000000000000AAA';

        Test.startTest();
        List<List<KnowledgeArticleBasedOnUserRole.KnowledgeArticleWrapper>> result =
            KnowledgeArticleBasedOnUserRole.getKnowledgeArticles(
                new List<KnowledgeArticleBasedOnUserRole.InputWrapper>{ w }
            );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should return one outer entry from catch block');
        System.assertEquals(0, result[0].size(), 'Catch block inner list should be empty');
    }
}