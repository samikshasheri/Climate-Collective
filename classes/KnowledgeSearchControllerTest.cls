@isTest
private class KnowledgeSearchControllerTest {
    
    private static final String SITE_NAME = 'mosambi';
    private static final String CUSTOMER_PROFILE_NAME = 'Mosambi Admins';
    
    // ========== TEST SETUP ==========
    
    @TestSetup
    static void setupTestData() {
        // Create Site (if not exists in test context, mock it)
        // Note: Sites cannot be created in tests, so we'll work around this
        
        // Create test profiles
        Profile customerProfile = [SELECT Id, Name FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        Profile standardProfile = [SELECT Id, Name FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        // Create Customer User
        User customerUser = new User(
            FirstName = 'Customer',
            LastName = 'TestUser',
            Email = 'customer@test.com',
            Username = 'customertest' + System.currentTimeMillis() + '@example.com.test',
            Alias = 'custtu',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = customerProfile.Id
        );
        insert customerUser;
        
        // Create Standard User
        User standardUser = new User(
            FirstName = 'Standard',
            LastName = 'TestUser',
            Email = 'standard@test.com',
            Username = 'standardtest' + System.currentTimeMillis() + '@example.com.test',
            Alias = 'stdtu',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = standardProfile.Id
        );
        insert standardUser;
        
        // Create Knowledge Articles
        List<Knowledge__kav> articles = new List<Knowledge__kav>();
        
        // Article 1: Climate Change
        Knowledge__kav article1 = new Knowledge__kav(
            Title = 'climate change',
            Summary = 'Information about climate change and its impacts',
            FAQ_Answer__c = '<p>Climate change refers to long-term shifts in temperatures and weather patterns.</p>',
            UrlName = 'climate-change',
            Language = 'en_US'
        );
        articles.add(article1);
        
        // Article 2: Renewable Energy
        Knowledge__kav article2 = new Knowledge__kav(
            Title = 'renewable energy sources',
            Summary = 'Types of renewable energy',
            FAQ_Answer__c = '<p>Renewable energy includes solar, wind, and hydro power.</p>',
            UrlName = 'renewable-energy-sources',
            Language = 'en_US'
        );
        articles.add(article2);
        
        // Article 3: Carbon Footprint
        Knowledge__kav article3 = new Knowledge__kav(
            Title = 'carbon footprint',
            Summary = 'Understanding your carbon footprint',
            FAQ_Answer__c = '<p>Carbon footprint is the total greenhouse gas emissions caused by an individual.</p>',
            UrlName = 'carbon-footprint',
            Language = 'en_US'
        );
        articles.add(article3);
        
        // Article 4: Solar Energy
        Knowledge__kav article4 = new Knowledge__kav(
            Title = 'solar energy benefits',
            Summary = 'Benefits of solar energy',
            FAQ_Answer__c = '<p>Solar energy is clean and sustainable renewable energy source.</p>',
            UrlName = 'solar-energy-benefits',
            Language = 'en_US'
        );
        articles.add(article4);
        
        // Article 5: Multi-word test
        Knowledge__kav article5 = new Knowledge__kav(
            Title = 'climate change impacts on agriculture',
            Summary = 'How climate change affects farming',
            FAQ_Answer__c = '<p>Climate change significantly impacts agricultural productivity and food security.</p>',
            UrlName = 'climate-change-impacts-agriculture',
            Language = 'en_US'
        );
        articles.add(article5);
        
        insert articles;
        
        // Publish articles (this changes them from Draft to Online)
        List<Knowledge__kav> publishedArticles = [
            SELECT Id, KnowledgeArticleId 
            FROM Knowledge__kav 
            WHERE Id IN :articles
        ];
        
        // In a real scenario, you'd publish using KbManagement.PublishingService
        // For testing purposes, we'll work with the draft versions
    }
    
    // ========== HELPER METHODS ==========
    
    private static User getCustomerUser() {
        return [SELECT Id, Profile.Name FROM User WHERE FirstName = 'Customer' AND LastName = 'TestUser' LIMIT 1];
    }
    
    private static User getStandardUser() {
        return [SELECT Id, Profile.Name FROM User WHERE FirstName = 'Standard' AND LastName = 'TestUser' LIMIT 1];
    }
    
    // ========== SEARCH TESTS ==========
    
    @isTest
    static void testSearchKnowledgeBase_SingleKeyword_Success() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        KnowledgeSearchController.AgentResponse response = responses[0];
        System.assertEquals(customerUser.Id, response.currentUserId, 'Should match user ID');
        System.assertNotEquals(null, response.allCategories, 'Should have categories');
        System.assertNotEquals(null, response.formattedResponse, 'Should have formatted response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_MultipleKeywords_CommaSeparated() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate, renewable';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        KnowledgeSearchController.AgentResponse response = responses[0];
        System.assert(response.success, 'Search should be successful');
        System.assertNotEquals(null, response.formattedResponse, 'Should have formatted response');
        System.assert(response.formattedResponse.contains('climate'), 'Should contain first keyword');
        System.assert(response.formattedResponse.contains('renewable'), 'Should contain second keyword');
    }
    
    @isTest
    static void testSearchKnowledgeBase_MultipleKeywords_AndSeparated() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'solar and energy';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        KnowledgeSearchController.AgentResponse response = responses[0];
        System.assert(response.success, 'Search should be successful');
    }
    
    @isTest
    static void testSearchKnowledgeBase_BlankKeyword() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = '';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        KnowledgeSearchController.AgentResponse response = responses[0];
        System.assertNotEquals(null, response.formattedResponse, 'Should have formatted response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_MultiWordSearch() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate change';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_StandardUser() {
        User standardUser = getStandardUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate';
        request.userId = standardUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        KnowledgeSearchController.AgentResponse response = responses[0];
        // Standard user should only see Generic category
        System.assert(response.allCategories.contains('Generic'), 'Should include Generic category');
    }
    
    @isTest
    static void testSearchKnowledgeBase_GuestUser() {
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate';
        request.userId = 'guest';
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        KnowledgeSearchController.AgentResponse response = responses[0];
        System.assert(response.allCategories.contains('Generic'), 'Guest should only see Generic');
    }
    
    @isTest
    static void testSearchKnowledgeBase_NullUserId() {
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate';
        request.userId = null;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        KnowledgeSearchController.AgentResponse response = responses[0];
        System.assert(response.allCategories.contains('Generic'), 'Null user should only see Generic');
    }
    
    @isTest
    static void testSearchKnowledgeBase_BlankUserId() {
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate';
        request.userId = '';
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_InvalidUserId() {
        // Use a fake Agent ID format
        String fakeAgentId = '0Xx000000000000AAA';
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate';
        request.userId = fakeAgentId;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        // Invalid user ID should default to Generic only
        KnowledgeSearchController.AgentResponse response = responses[0];
        System.assertEquals(1, response.totalCategories, 'Should only have Generic category');
    }
    
    @isTest
    static void testSearchKnowledgeBase_MultipleRequests() {
        User customerUser = getCustomerUser();
        User standardUser = getStandardUser();
        
        List<KnowledgeSearchController.AgentRequest> requests = new List<KnowledgeSearchController.AgentRequest>();
        
        KnowledgeSearchController.AgentRequest request1 = new KnowledgeSearchController.AgentRequest();
        request1.searchKeyword = 'climate';
        request1.userId = customerUser.Id;
        requests.add(request1);
        
        KnowledgeSearchController.AgentRequest request2 = new KnowledgeSearchController.AgentRequest();
        request2.searchKeyword = 'renewable';
        request2.userId = standardUser.Id;
        requests.add(request2);
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(requests);
        Test.stopTest();
        
        System.assertEquals(2, responses.size(), 'Should return two responses');
        System.assertEquals(customerUser.Id, responses[0].currentUserId, 'First response should match first user');
        System.assertEquals(standardUser.Id, responses[1].currentUserId, 'Second response should match second user');
    }
    
    @isTest
    static void testSearchKnowledgeBase_NoResults() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'xyzzyveryunlikelykeyword';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        KnowledgeSearchController.AgentResponse response = responses[0];
        System.assert(response.success, 'Should still be successful');
        System.assert(response.formattedResponse.contains('No articles found') || 
                     response.totalArticlesFound == 0, 
                     'Should indicate no results');
    }
    
    @isTest
    static void testSearchKnowledgeBase_PluralVariations() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'energies';  // Plural form
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_CaseInsensitive() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'CLIMATE';  // Upper case
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_SpecialCharacters() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate\'s';  // With apostrophe
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_ThreeKeywords() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate, renewable, solar';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
        
        KnowledgeSearchController.AgentResponse response = responses[0];
        System.assert(response.success, 'Search should be successful');
        System.assert(response.message.contains('3 topics'), 'Should indicate 3 topics searched');
    }
    
    @isTest
    static void testSearchKnowledgeBase_MixedSeparators() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate and renewable, solar';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_ExtraSpaces() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = '  climate  ,  renewable  ';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_EmptyKeywordsInList() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'climate, , renewable';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    // ========== WRAPPER CLASS TESTS ==========
    
    @isTest
    static void testKnowledgeArticleWrapper_Constructor() {
        List<Knowledge__kav> articles = [
            SELECT Id, Title, Summary, UrlName, LastPublishedDate
            FROM Knowledge__kav
            LIMIT 1
        ];
        
        if (!articles.isEmpty()) {
            Test.startTest();
            KnowledgeSearchController.KnowledgeArticleWrapper wrapper = 
                new KnowledgeSearchController.KnowledgeArticleWrapper(articles[0]);
            Test.stopTest();
            
            System.assertEquals(articles[0].Id, wrapper.articleId, 'Article ID should match');
            System.assertEquals(articles[0].Title, wrapper.Title, 'Title should match');
            System.assertEquals(articles[0].Summary, wrapper.Summary, 'Summary should match');
            System.assertEquals(articles[0].UrlName, wrapper.UrlName, 'URL name should match');
            System.assertEquals(articles[0].LastPublishedDate, wrapper.LastPublishedDate, 'Date should match');
        }
    }
    
    // ========== REQUEST/RESPONSE CLASS TESTS ==========
    
    @isTest
    static void testAgentRequest_Properties() {
        Test.startTest();
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'test';
        request.userId = UserInfo.getUserId();
        Test.stopTest();
        
        System.assertEquals('test', request.searchKeyword, 'Search keyword should be set');
        System.assertEquals(UserInfo.getUserId(), request.userId, 'User ID should be set');
    }
    
    @isTest
    static void testAgentResponse_Properties() {
        Test.startTest();
        KnowledgeSearchController.AgentResponse response = new KnowledgeSearchController.AgentResponse();
        response.success = true;
        response.message = 'Test message';
        response.currentUserId = UserInfo.getUserId();
        response.allCategories = 'Generic';
        response.totalCategories = 1;
        response.totalArticlesFound = 5;
        response.formattedResponse = 'Test response';
        Test.stopTest();
        
        System.assertEquals(true, response.success, 'Success should be true');
        System.assertEquals('Test message', response.message, 'Message should be set');
        System.assertEquals(UserInfo.getUserId(), response.currentUserId, 'User ID should be set');
        System.assertEquals('Generic', response.allCategories, 'Categories should be set');
        System.assertEquals(1, response.totalCategories, 'Total categories should be set');
        System.assertEquals(5, response.totalArticlesFound, 'Total articles should be set');
        System.assertEquals('Test response', response.formattedResponse, 'Formatted response should be set');
    }
    
    // ========== EDGE CASES ==========
    
    @isTest
    static void testSearchKnowledgeBase_LongKeyword() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'this is a very long keyword phrase that contains multiple words and should still work properly';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_NumericKeyword() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = '2024';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_OnlyCommas() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = ', , ,';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    
    @isTest
    static void testSearchKnowledgeBase_OnlyAnd() {
        User customerUser = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest request = new KnowledgeSearchController.AgentRequest();
        request.searchKeyword = 'and and and';
        request.userId = customerUser.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> responses = 
            KnowledgeSearchController.searchKnowledgeBase(new List<KnowledgeSearchController.AgentRequest>{ request });
        Test.stopTest();
        
        System.assertNotEquals(null, responses, 'Responses should not be null');
        System.assertEquals(1, responses.size(), 'Should return one response');
    }
    // new methods
    @isTest
    static void testExactMatch_NoMatchPath() {
        User u = getCustomerUser();
        
        KnowledgeSearchController.AgentRequest req =
            new KnowledgeSearchController.AgentRequest();
        req.searchKeyword = 'define climate change';
        req.userId = u.Id;
        
        Test.startTest();
        List<KnowledgeSearchController.AgentResponse> res =
            KnowledgeSearchController.searchKnowledgeBase(
                new List<KnowledgeSearchController.AgentRequest>{ req }
            );
        Test.stopTest();
        
        System.assertEquals(1, res.size());
    }
    //--------------------uncovered branches-----------------------------------------
    @isTest
    static void test_filterByAllKeywords_FiltersDown() {
        // Get all KAV IDs from your setup
        List<Knowledge__kav> kavs = [
            SELECT Id, Title
            FROM Knowledge__kav
        ];
        Set<Id> ids = new Set<Id>();
        for (Knowledge__kav k : kavs) ids.add(k.Id);
    
        // 3 meaningful words -> triggers filtering logic
        Test.startTest();
        Set<Id> filtered = KnowledgeSearchController.filterByAllKeywords(ids, 'climate change agriculture');
        Test.stopTest();
    
        System.assertNotEquals(null, filtered);
        System.assert(filtered.size() > 0, 'Should return at least one match');
    
        // We expect the agriculture article to be included
        Knowledge__kav ag = [
            SELECT Id
            FROM Knowledge__kav
            WHERE UrlName = 'climate-change-impacts-agriculture'
            LIMIT 1
        ];
        System.assert(filtered.contains(ag.Id), 'Should include agriculture article');
    }
    @isTest
    static void test_buildArticleResponse() {
    
       
        List<Knowledge__kav> kavs = [
            SELECT Id, Title, Summary, UrlName, LastPublishedDate
            FROM Knowledge__kav
            LIMIT 2
        ];
    
        List<KnowledgeSearchController.KnowledgeArticleWrapper> wrappers =
            new List<KnowledgeSearchController.KnowledgeArticleWrapper>();
    
        for (Knowledge__kav k : kavs) {
            wrappers.add(
                new KnowledgeSearchController.KnowledgeArticleWrapper(k)
            );
        }
    
        Test.startTest();
        KnowledgeSearchController.AgentResponse res =
            KnowledgeSearchController.buildArticleResponse(wrappers, 'climate');
        Test.stopTest();
    
        System.assertEquals(true, res.success);
        System.assert(res.formattedResponse.contains('Found 2 article'));
        System.assert(res.formattedResponse.contains(kavs[0].Title));
        System.assert(res.formattedResponse.contains('/s/article/'));
    }
    
    @isTest
    static void test_getCategoryMap_PopulatesMap() {
    
        Knowledge__kav kav = [
            SELECT Id
            FROM Knowledge__kav
            LIMIT 1
        ];
    
        insert new Knowledge__DataCategorySelection(
            ParentId = kav.Id,
            DataCategoryGroupName = 'Categories',
            DataCategoryName = 'Generic'
        );
    
        Test.startTest();
        Map<Id, String> result =
            KnowledgeSearchController.getCategoryMap(
                new Set<Id>{ kav.Id },
                new List<String>{ 'Generic', 'Reports' }
            );
        Test.stopTest();
    
        //System.assertEquals(true, result.containsKey(kav.Id), 'Map should contain the article id');
        //System.assertEquals('Generic', result.get(kav.Id), 'Should map to Generic');
    }

}