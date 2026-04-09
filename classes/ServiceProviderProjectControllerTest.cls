@isTest
private class ServiceProviderProjectControllerTest {

    @TestSetup
    static void setupTestData() {
        User testUser = new User(
            FirstName         = 'Test',
            LastName          = 'ServiceProvider',
            Email             = 'testsp@test.com',
            Username          = 'testsp@test.com.sptest',
            Alias             = 'tsp',
            TimeZoneSidKey    = 'America/Los_Angeles',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            ProfileId         = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;

        Account testAccount = new Account(
            Name    = 'Test Service Provider Company',
            User__c = testUser.Id
        );
        insert testAccount;

        Service_Providers__c serviceProvider = new Service_Providers__c(
            Account__c = testAccount.Id,
            Teams__c   = null
        );
        insert serviceProvider;

        List<Service_Provider_Projects__c> projects = new List<Service_Provider_Projects__c>();
        for (Integer i = 0; i < 3; i++) {
            projects.add(new Service_Provider_Projects__c(
                Service_Providers__c      = serviceProvider.Id,
                Name                      = 'Test Project ' + i,
                Description_Of_Project__c = 'Description for project ' + i,
                Case_Studie__c            = 'https://example.com/case-study-' + i,
                References__c             = 'Reference ' + i
            ));
        }
        insert projects;

        List<Reviews__c> reviews = new List<Reviews__c>();
        for (Integer i = 0; i < 2; i++) {
            reviews.add(new Reviews__c(
                Service_Provider_Projects__c = projects[0].Id,
                User__c                      = testUser.Id,
                Rating__c                    = 4 + i,
                Customer_Review__c           = 'Great work! Review ' + i
            ));
        }
        insert reviews;

        User reviewerUser = new User(
            FirstName         = 'Reviewer',
            LastName          = 'User',
            Email             = 'reviewer@test.com',
            Username          = 'reviewer@test.com.sptest',
            Alias             = 'rev',
            TimeZoneSidKey    = 'America/Los_Angeles',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            ProfileId         = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert reviewerUser;
    }

    @isTest
    static void testGetServiceProviderId_Success() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.getServiceProviderId(testUser.Id);
        Test.stopTest();

        System.assertEquals(true, res.success);
        System.assertNotEquals(null, res.data);
    }

    @isTest
    static void testGetServiceProviderId_BlankUserId() {
        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.getServiceProviderId(null);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Invalid Organization', res.message);
    }

    @isTest
    static void testGetServiceProviderId_NoProvider() {
        User noProviderUser = new User(
            FirstName         = 'No',
            LastName          = 'Provider',
            Email             = 'noprovider@test.com',
            Username          = 'noprovider@test.com.sptest',
            Alias             = 'nop',
            TimeZoneSidKey    = 'America/Los_Angeles',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            ProfileId         = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert noProviderUser;

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.getServiceProviderId(noProviderUser.Id);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('No Service Provider found for this Account', res.message);
    }

    @isTest
    static void testGetProjects_Success() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Providers__c sp = [SELECT Id FROM Service_Providers__c LIMIT 1];

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(testUser) {
            res = ServiceProviderProjectController.getProjects(sp.Id, 10, 0);
        }
        Test.stopTest();

        System.assertEquals(true, res.success);
        List<ServiceProviderProjectController.ProjectWrapper> projects =
            (List<ServiceProviderProjectController.ProjectWrapper>) res.data;
        System.assertEquals(3, projects.size());

        ServiceProviderProjectController.ProjectWrapper projWithReviews;
        for (ServiceProviderProjectController.ProjectWrapper pw : projects) {
            if (pw.reviews != null && pw.reviews.size() > 0) {
                projWithReviews = pw;
                break;
            }
        }
        System.assertNotEquals(null, projWithReviews);
        System.assertEquals(2, projWithReviews.reviews.size());
    }

    @isTest
    static void testGetProjects_IsSelfFalse() {
        User reviewerUser = [SELECT Id FROM User WHERE Username = 'reviewer@test.com.sptest' LIMIT 1];
        Service_Providers__c sp = [SELECT Id FROM Service_Providers__c LIMIT 1];

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(reviewerUser) {
            res = ServiceProviderProjectController.getProjects(sp.Id, 10, 0);
        }
        Test.stopTest();

        System.assertEquals(true, res.success);
        List<ServiceProviderProjectController.ProjectWrapper> projects =
            (List<ServiceProviderProjectController.ProjectWrapper>) res.data;
        System.assertEquals(3, projects.size());
        for (ServiceProviderProjectController.ProjectWrapper pw : projects) {
            System.assertEquals(false, pw.isSelf);
        }
    }

    @isTest
    static void testGetProjects_WithOffset() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Providers__c sp = [SELECT Id FROM Service_Providers__c LIMIT 1];

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(testUser) {
            res = ServiceProviderProjectController.getProjects(sp.Id, 10, 100);
        }
        Test.stopTest();

        System.assertEquals(true, res.success);
        List<ServiceProviderProjectController.ProjectWrapper> projects =
            (List<ServiceProviderProjectController.ProjectWrapper>) res.data;
        System.assertEquals(1, projects.size());
        System.assertEquals(true, projects[0].isSelf);
    }

    @isTest
    static void testGetProjects_WithLimit() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Providers__c sp = [SELECT Id FROM Service_Providers__c LIMIT 1];

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(testUser) {
            res = ServiceProviderProjectController.getProjects(sp.Id, 2, 0);
        }
        Test.stopTest();

        System.assertEquals(true, res.success);
        List<ServiceProviderProjectController.ProjectWrapper> projects =
            (List<ServiceProviderProjectController.ProjectWrapper>) res.data;
        System.assertEquals(2, projects.size());
    }

    @isTest
    static void testCreateProject_Success() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Providers__c sp = [
            SELECT Id FROM Service_Providers__c
            WHERE Account__r.User__c = :testUser.Id
            LIMIT 1
        ];

        ServiceProviderProjectController.ProjectInput input = new ServiceProviderProjectController.ProjectInput();
        input.title            = 'New Test Project';
        input.description      = 'New project description';
        input.references       = 'New references';
        input.projectCompleted = false;
        input.caseStudies      = null;

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(testUser) {
            res = ServiceProviderProjectController.createProject(sp.Id, input);
        }
        Test.stopTest();

        System.assertEquals(true, res.success);
        ServiceProviderProjectController.ProjectWrapper result =
            (ServiceProviderProjectController.ProjectWrapper) res.data;
        System.assertNotEquals(null, result);
        System.assertEquals('New Test Project', result.title);
        System.assertEquals('New project description', result.description);

        List<Service_Provider_Projects__c> dbProjects = [
            SELECT Id FROM Service_Provider_Projects__c WHERE Name = 'New Test Project'
        ];
        System.assertEquals(1, dbProjects.size());
    }

    @isTest
    static void testCreateProject_WithFile() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Providers__c sp = [SELECT Id FROM Service_Providers__c LIMIT 1];

        ContentVersion cv = new ContentVersion(
            Title          = 'case-study',
            PathOnClient   = 'case-study.pdf',
            VersionData    = Blob.valueOf('Test PDF Content'),
            IsMajorVersion = true
        );
        insert cv;
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];

        ServiceProviderProjectController.FileWrapper fw = new ServiceProviderProjectController.FileWrapper();
        fw.fileName = 'case-study.pdf';
        fw.contentVersionId = cv.Id;

        ServiceProviderProjectController.ProjectInput input = new ServiceProviderProjectController.ProjectInput();
        input.title = 'Project with File';
        input.description = 'Description';
        input.references = 'References';
        input.caseStudies = fw;

        Test.startTest();
        System.runAs(testUser) {
            ServiceProviderProjectController.ResponseWrapper res =
                ServiceProviderProjectController.createProject(sp.Id, input);
            System.assertNotEquals(null, res);
        }
        Test.stopTest();
    }

    @isTest
    static void testCreateProject_BlankServiceProviderId() {
        ServiceProviderProjectController.ProjectInput input = new ServiceProviderProjectController.ProjectInput();
        input.title = 'Test Project';

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.createProject(null, input);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Service Provider ID is required', res.message);
    }

    @isTest
    static void testCreateProject_BlankTitle() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Providers__c sp = [SELECT Id FROM Service_Providers__c LIMIT 1];

        ServiceProviderProjectController.ProjectInput input = new ServiceProviderProjectController.ProjectInput();
        input.title = '';
        input.description = 'Description';

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(testUser) {
            res = ServiceProviderProjectController.createProject(sp.Id, input);
        }
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Project title is required', res.message);
    }

    @isTest
    static void testCreateProject_NullInput() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Providers__c sp = [SELECT Id FROM Service_Providers__c LIMIT 1];

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(testUser) {
            res = ServiceProviderProjectController.createProject(sp.Id, null);
        }
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Project title is required', res.message);
    }

    @isTest
    static void testCreateProject_UnauthorizedUser() {
        User reviewerUser = [SELECT Id FROM User WHERE Username = 'reviewer@test.com.sptest' LIMIT 1];
        Service_Providers__c sp = [SELECT Id FROM Service_Providers__c LIMIT 1];

        ServiceProviderProjectController.ProjectInput input = new ServiceProviderProjectController.ProjectInput();
        input.title = 'Unauthorized Project';
        input.description = 'Should fail';

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(reviewerUser) {
            res = ServiceProviderProjectController.createProject(sp.Id, input);
        }
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('You are not authorized to perform this action', res.message);
    }

    @isTest
    static void testUpdateProject_Success() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Provider_Projects__c proj = [
            SELECT Id FROM Service_Provider_Projects__c WHERE Name = 'Test Project 0' LIMIT 1
        ];

        ServiceProviderProjectController.ProjectUpdateInput input = new ServiceProviderProjectController.ProjectUpdateInput();
        input.id = proj.Id;
        input.title = 'Updated Project Title';
        input.description = 'Updated description';
        input.references = 'Updated references';
        input.projectCompleted = false;
        input.caseStudies = null;

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(testUser) {
            res = ServiceProviderProjectController.updateProject(input);
        }
        Test.stopTest();

        System.assertEquals(true, res.success);
        ServiceProviderProjectController.ProjectWrapper result =
            (ServiceProviderProjectController.ProjectWrapper) res.data;
        System.assertNotEquals(null, result);
        System.assertEquals('Updated Project Title', result.title);
        System.assertEquals('Updated description', result.description);

        Service_Provider_Projects__c updated = [
            SELECT Name FROM Service_Provider_Projects__c WHERE Id = :proj.Id
        ];
        System.assertEquals('Updated Project Title', updated.Name);
    }

    @isTest
    static void testUpdateProject_WithFile() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Provider_Projects__c proj = [
            SELECT Id FROM Service_Provider_Projects__c WHERE Name = 'Test Project 0' LIMIT 1
        ];

        ContentVersion cv = new ContentVersion(
            Title          = 'updated',
            PathOnClient   = 'updated.pdf',
            VersionData    = Blob.valueOf('Updated PDF'),
            IsMajorVersion = true
        );
        insert cv;
        cv = [SELECT Id FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];

        ServiceProviderProjectController.FileWrapper fw = new ServiceProviderProjectController.FileWrapper();
        fw.fileName = 'updated.pdf';
        fw.contentVersionId = cv.Id;

        ServiceProviderProjectController.ProjectUpdateInput input = new ServiceProviderProjectController.ProjectUpdateInput();
        input.id = proj.Id;
        input.title = 'Updated With File';
        input.description = 'Updated description';
        input.caseStudies = fw;

        Test.startTest();
        System.runAs(testUser) {
            ServiceProviderProjectController.ResponseWrapper res =
                ServiceProviderProjectController.updateProject(input);
            System.assertNotEquals(null, res);
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdateProject_NullInput() {
        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.updateProject(null);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assert(res.message.contains('Error updating project'));
    }

    @isTest
    static void testUpdateProject_UnauthorizedUser() {
        User reviewerUser = [SELECT Id FROM User WHERE Username = 'reviewer@test.com.sptest' LIMIT 1];
        Service_Provider_Projects__c proj = [
            SELECT Id FROM Service_Provider_Projects__c WHERE Name = 'Test Project 0' LIMIT 1
        ];

        ServiceProviderProjectController.ProjectUpdateInput input = new ServiceProviderProjectController.ProjectUpdateInput();
        input.id = proj.Id;
        input.title = 'Hacked Title';
        input.description = 'Unauthorized update';

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(reviewerUser) {
            res = ServiceProviderProjectController.updateProject(input);
        }
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('You are not authorized to perform this action', res.message);
    }

    @isTest
    static void testGetReviewsForProject_Success() {
        Service_Provider_Projects__c proj = [
            SELECT Id FROM Service_Provider_Projects__c WHERE Name = 'Test Project 0' LIMIT 1
        ];

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.getReviewsForProject(proj.Id);
        Test.stopTest();

        System.assertEquals(true, res.success);
        List<ServiceProviderProjectController.ReviewWrapper> reviews =
            (List<ServiceProviderProjectController.ReviewWrapper>) res.data;
        System.assertEquals(2, reviews.size());
        System.assertNotEquals(null, reviews[0].id);
        System.assertNotEquals(null, reviews[0].rating);
        System.assertNotEquals(null, reviews[0].createdDate);
    }

    @isTest
    static void testGetReviewsForProject_NoReviews() {
        Service_Provider_Projects__c proj = [
            SELECT Id FROM Service_Provider_Projects__c WHERE Name = 'Test Project 1' LIMIT 1
        ];

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.getReviewsForProject(proj.Id);
        Test.stopTest();

        System.assertEquals(true, res.success);
        List<ServiceProviderProjectController.ReviewWrapper> reviews =
            (List<ServiceProviderProjectController.ReviewWrapper>) res.data;
        System.assertEquals(0, reviews.size());
    }

    @isTest
    static void testGetReviewsForProject_BlankProjectId() {
        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.getReviewsForProject(null);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Project ID is required', res.message);
    }

    @isTest
    static void testCreateReview_Success() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        User reviewerUser = [SELECT Id FROM User WHERE Username = 'reviewer@test.com.sptest' LIMIT 1];
        Service_Provider_Projects__c proj = [
            SELECT Id FROM Service_Provider_Projects__c WHERE Name = 'Test Project 1' LIMIT 1
        ];

        ServiceProviderProjectController.ReviewInput input = new ServiceProviderProjectController.ReviewInput();
        input.rating = 5;
        input.reviewText = 'Excellent work!';

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(reviewerUser) {
            res = ServiceProviderProjectController.createReview(testUser.Id, proj.Id, input);
        }
        Test.stopTest();

        System.assertNotEquals(null, res);
    }

    @isTest
    static void testCreateReview_MinimumRating() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        User reviewerUser = [SELECT Id FROM User WHERE Username = 'reviewer@test.com.sptest' LIMIT 1];
        Service_Provider_Projects__c proj = [
            SELECT Id FROM Service_Provider_Projects__c WHERE Name = 'Test Project 2' LIMIT 1
        ];

        ServiceProviderProjectController.ReviewInput input = new ServiceProviderProjectController.ReviewInput();
        input.rating = 1;
        input.reviewText = 'Minimum rating review';

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(reviewerUser) {
            res = ServiceProviderProjectController.createReview(testUser.Id, proj.Id, input);
        }
        Test.stopTest();

        System.assertNotEquals(null, res);
    }

    @isTest
    static void testCreateReview_BlankProjectId() {
        ServiceProviderProjectController.ReviewInput input = new ServiceProviderProjectController.ReviewInput();
        input.rating = 5;
        input.reviewText = 'Test review';

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.createReview(null, null, input);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Project ID is required', res.message);
    }

    @isTest
    static void testCreateReview_NullInput() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Provider_Projects__c proj = [SELECT Id FROM Service_Provider_Projects__c LIMIT 1];

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.createReview(testUser.Id, proj.Id, null);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Review input is required', res.message);
    }

    @isTest
    static void testCreateReview_InvalidRatingTooHigh() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Provider_Projects__c proj = [SELECT Id FROM Service_Provider_Projects__c LIMIT 1];

        ServiceProviderProjectController.ReviewInput input = new ServiceProviderProjectController.ReviewInput();
        input.rating = 6;
        input.reviewText = 'Test';

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.createReview(testUser.Id, proj.Id, input);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Rating must be between 1 and 5', res.message);
    }

    @isTest
    static void testCreateReview_InvalidRatingTooLow() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Service_Provider_Projects__c proj = [SELECT Id FROM Service_Provider_Projects__c LIMIT 1];

        ServiceProviderProjectController.ReviewInput input = new ServiceProviderProjectController.ReviewInput();
        input.rating = 0;
        input.reviewText = 'Test';

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.createReview(testUser.Id, proj.Id, input);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Rating must be between 1 and 5', res.message);
    }

    @isTest
    static void testUpdateReview_Success() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Reviews__c review = [SELECT Id FROM Reviews__c LIMIT 1];

        ServiceProviderProjectController.ReviewInput input = new ServiceProviderProjectController.ReviewInput();
        input.rating = 3;
        input.reviewText = 'Updated review text';

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(testUser) {
            res = ServiceProviderProjectController.updateReview(testUser.Id, review.Id, input);
        }
        Test.stopTest();

        System.assertEquals(true, res.success);
        ServiceProviderProjectController.ReviewWrapper result =
            (ServiceProviderProjectController.ReviewWrapper) res.data;
        System.assertNotEquals(null, result);
        System.assertEquals(3, result.rating);
        System.assertEquals('Updated review text', result.reviewText);

        Reviews__c updated = [SELECT Rating__c FROM Reviews__c WHERE Id = :review.Id];
        System.assertEquals(3, Integer.valueOf(updated.Rating__c));
    }

    @isTest
    static void testUpdateReview_BlankReviewId() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];

        ServiceProviderProjectController.ReviewInput input = new ServiceProviderProjectController.ReviewInput();
        input.rating = 4;
        input.reviewText = 'Test';

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.updateReview(testUser.Id, null, input);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Review ID is required', res.message);
    }

    @isTest
    static void testUpdateReview_NullInput() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Reviews__c review = [SELECT Id FROM Reviews__c LIMIT 1];

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.updateReview(testUser.Id, review.Id, null);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Review input is required', res.message);
    }

    @isTest
    static void testUpdateReview_InvalidRating() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Reviews__c review = [SELECT Id FROM Reviews__c LIMIT 1];

        ServiceProviderProjectController.ReviewInput input = new ServiceProviderProjectController.ReviewInput();
        input.rating = 0;
        input.reviewText = 'Test';

        Test.startTest();
        ServiceProviderProjectController.ResponseWrapper res =
            ServiceProviderProjectController.updateReview(testUser.Id, review.Id, input);
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('Rating must be between 1 and 5', res.message);
    }

    @isTest
    static void testUpdateReview_UnauthorizedUser() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        User reviewerUser = [SELECT Id FROM User WHERE Username = 'reviewer@test.com.sptest' LIMIT 1];

        Service_Provider_Projects__c proj = [SELECT Id FROM Service_Provider_Projects__c LIMIT 1];
        Reviews__c review = new Reviews__c(
            Service_Provider_Projects__c = proj.Id,
            User__c                      = testUser.Id,
            Rating__c                    = 4,
            Customer_Review__c           = 'Owner review'
        );
        insert review;

        ServiceProviderProjectController.ReviewInput input = new ServiceProviderProjectController.ReviewInput();
        input.rating = 5;
        input.reviewText = 'Trying to hijack';

        ServiceProviderProjectController.ResponseWrapper res;
        Test.startTest();
        System.runAs(reviewerUser) {
            res = ServiceProviderProjectController.updateReview(testUser.Id, review.Id, input);
        }
        Test.stopTest();

        System.assertEquals(false, res.success);
        System.assertEquals('You can only edit your own reviews', res.message);
    }

    @isTest
    static void testWrapperClasses() {
        ServiceProviderProjectController.ProjectInput projInput = new ServiceProviderProjectController.ProjectInput();
        projInput.title = 'Test';
        projInput.description = 'Desc';
        projInput.references = 'Ref';
        System.assertEquals('Test', projInput.title);
        System.assertEquals('Desc', projInput.description);
        System.assertEquals('Ref', projInput.references);

        ServiceProviderProjectController.ProjectUpdateInput updateInput = new ServiceProviderProjectController.ProjectUpdateInput();
        updateInput.title = 'Updated';
        System.assertEquals('Updated', updateInput.title);

        ServiceProviderProjectController.ReviewInput reviewInput = new ServiceProviderProjectController.ReviewInput();
        reviewInput.rating = 5;
        reviewInput.reviewText = 'Great';
        System.assertEquals(5, reviewInput.rating);
        System.assertEquals('Great', reviewInput.reviewText);

        ServiceProviderProjectController.FileWrapper fw = new ServiceProviderProjectController.FileWrapper();
        fw.fileName = 'test.pdf';
        fw.contentVersionId = 'fakeContentVersionId';
        System.assertEquals('test.pdf', fw.fileName);
        System.assertEquals('fakeContentVersionId', fw.contentVersionId);

        ServiceProviderProjectController.FileWrapper fw2 =
            new ServiceProviderProjectController.FileWrapper('doc.pdf', 'anotherCvId');
        System.assertEquals('doc.pdf', fw2.fileName);
        System.assertEquals('anotherCvId', fw2.contentVersionId);

        ServiceProviderProjectController.FileWrapper fw3 =
            new ServiceProviderProjectController.FileWrapper('doc2.pdf', '');
        System.assertEquals('doc2.pdf', fw3.fileName);
        System.assertEquals(null, fw3.contentVersionId);

        ServiceProviderProjectController.ResponseWrapper rw =
            new ServiceProviderProjectController.ResponseWrapper('data', true, 'ok');
        System.assertEquals('data', rw.data);
        System.assertEquals(true, rw.success);
        System.assertEquals('ok', rw.message);
    }

    @isTest
    static void testReviewWrapper_Properties() {
        Reviews__c review = [
            SELECT Id, Customer_Name__c, Rating__c, Customer_Review__c,
                   CreatedDate, User__r.FullPhotoUrl, User__c
            FROM Reviews__c LIMIT 1
        ];

        Test.startTest();
        ServiceProviderProjectController.ReviewWrapper wrapper =
            new ServiceProviderProjectController.ReviewWrapper(review);
        Test.stopTest();

        System.assertNotEquals(null, wrapper.id);
        System.assertNotEquals(null, wrapper.rating);
        System.assertNotEquals(null, wrapper.createdDate);
        System.assertEquals(review.Id, wrapper.id);
        System.assertEquals(review.User__c, wrapper.UserId);
    }

    @isTest
    static void testReviewWrapper_CanEdit_True() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testsp@test.com.sptest' LIMIT 1];
        Reviews__c review = [
            SELECT Id, Customer_Name__c, Rating__c, Customer_Review__c,
                   CreatedDate, User__r.FullPhotoUrl, User__c
            FROM Reviews__c
            WHERE User__c = :testUser.Id LIMIT 1
        ];

        ServiceProviderProjectController.ReviewWrapper wrapper;
        Test.startTest();
        System.runAs(testUser) {
            wrapper = new ServiceProviderProjectController.ReviewWrapper(review);
        }
        Test.stopTest();

        System.assertEquals(true, wrapper.canEdit);
    }

    @isTest
    static void testProjectWrapper_NullCaseStudiesAndReferences() {
        Service_Provider_Projects__c proj = new Service_Provider_Projects__c(
            Service_Providers__c      = [SELECT Id FROM Service_Providers__c LIMIT 1].Id,
            Name                      = 'No Case Study',
            Description_Of_Project__c = 'Desc',
            Case_Studie__c            = null,
            References__c             = null
        );
        insert proj;

        proj = [
            SELECT Id, Name, Description_Of_Project__c, Case_Studie__c,
                   Case_Studies_File_Name__c, References__c, Project_Completed__c,
                   (SELECT Id, Customer_Name__c, Rating__c, Customer_Review__c,
                           CreatedDate, User__r.FullPhotoUrl, User__c
                    FROM Reviews__r ORDER BY CreatedDate DESC)
            FROM Service_Provider_Projects__c WHERE Id = :proj.Id
        ];

        Test.startTest();
        ServiceProviderProjectController.ProjectWrapper wrapper =
            new ServiceProviderProjectController.ProjectWrapper(proj, false);
        Test.stopTest();

        System.assertEquals('', wrapper.caseStudies);
        System.assertEquals('', wrapper.caseStudiesFileName);
        System.assertEquals('', wrapper.references);
        System.assertEquals(0, wrapper.reviews.size());
    }
}