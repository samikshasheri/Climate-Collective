@isTest
private class KnowledgeArticleWrapperTest {

    @IsTest
    static void testFullCoverageWithDataCategories() {
        User kUser = createKnowledgeUser();
        
        System.runAs(kUser) {
            Knowledge__kav kav = new Knowledge__kav(
                Title = 'Test Coverage',
                Summary = 'Summary',
                UrlName = 'test-coverage-unique',
                Language = 'en_US'
            );
            insert kav;

            kav = [SELECT Id, Title, Summary, UrlName, LastPublishedDate, KnowledgeArticleId 
                   FROM Knowledge__kav 
                   WHERE Id = :kav.Id];

            Knowledge__DataCategorySelection sel1 = new Knowledge__DataCategorySelection(
                ParentId = kav.KnowledgeArticleId, 
                DataCategoryGroupName = 'All',     
                DataCategoryName = 'All'           
            );
            
            Knowledge__DataCategorySelection sel2 = new Knowledge__DataCategorySelection(
                ParentId = kav.Id,                 
                DataCategoryGroupName = 'All',     
                DataCategoryName = 'All'           
            );

            try {
                insert new List<Knowledge__DataCategorySelection>{sel1, sel2};
            } catch (Exception e) {
            }

            Test.startTest();
            KnowledgeArticleWrapper wrapper = new KnowledgeArticleWrapper(kav, 'Articles');
            Test.stopTest();

            System.assertEquals(kav.Id, wrapper.Id);
            System.assertEquals('Test Coverage', wrapper.Title);
        }
    }

    @IsTest
    static void testDateTernaryCoverage() {
        String dateVal = '2026-03-22T12:00:00.000+0000';
        String jsonStr = '{"attributes":{"type":"Knowledge__kav"},' +
                         '"Title":"Published",' + 
                         '"Summary":"Summary",' +
                         '"UrlName":"published-article",' +
                         '"LastPublishedDate":"' + dateVal + '"}';
        
        Knowledge__kav mockKav = (Knowledge__kav)JSON.deserialize(jsonStr, Knowledge__kav.class);

        Test.startTest();
        KnowledgeArticleWrapper wrapper = new KnowledgeArticleWrapper(mockKav, 'Support');
        Test.stopTest();

        System.assertNotEquals('', wrapper.LastPublishedDate);
    }

    private static User createKnowledgeUser() {
        Profile p = [SELECT Id FROM Profile WHERE Name='System Administrator' LIMIT 1];
        String uniqueName = 'kuser' + DateTime.now().getTime();
        User u = new User(
            Alias = 'kuser', Email= uniqueName + '@test.com', 
            EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US', 
            LocaleSidKey='en_US', ProfileId = p.Id, 
            TimeZoneSidKey='America/Los_Angeles', UserName= uniqueName + '@test.com',
            UserPermissionsKnowledgeUser = true 
        );
        return u;
    }
}