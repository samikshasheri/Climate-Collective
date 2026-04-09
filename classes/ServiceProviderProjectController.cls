public with sharing class ServiceProviderProjectController {
    public class ProjectUpdateInput {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String title { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public FileWrapper caseStudies { get; set; }
        @AuraEnabled public String references { get; set; }
        @AuraEnabled public Boolean projectCompleted { get; set; }
    }
    
    public class ProjectInput {
        @AuraEnabled public String title { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public FileWrapper caseStudies { get; set; }
        @AuraEnabled public String references { get; set; }
        @AuraEnabled public Boolean projectCompleted { get; set; }
    }
    
    public class ReviewInput {
        @AuraEnabled public Integer rating { get; set; }
        @AuraEnabled public String reviewText { get; set; }
    }
    
    public class ReviewWrapper {
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String authorName { get; set; }
        @AuraEnabled public Integer rating { get; set; }
        @AuraEnabled public String reviewText { get; set; }
        @AuraEnabled public String createdDate { get; set; }
        @AuraEnabled public String profilePic { get; set; }
        @AuraEnabled public String UserId { get; set; }
        @AuraEnabled public Boolean canEdit { get; set; }
        @AuraEnabled public List<Object> stars { get; set; }
        
        public ReviewWrapper(Reviews__c review) {
            this.id = review.Id;
            this.authorName = review.Customer_Name__c;
            this.profilePic = review.User__r.FullPhotoUrl;
            this.rating = Integer.valueOf(review.Rating__c);
            this.reviewText = review.Customer_Review__c;
            this.createdDate = review.CreatedDate.format('MMM dd, yyyy');
            this.UserId = review.User__c;
            if (this.UserId == UserInfo.getUserId()) {
                this.canEdit = true;
            }
        }
    }
    
    public class FileWrapper {
        @AuraEnabled public String fileName { get; set; }
        @AuraEnabled public String contentVersionId { get; set; }
        
        public FileWrapper() {}
        
        public FileWrapper(String fileName, String contentVersionId) {
            this.fileName = fileName;
            this.contentVersionId = String.isNotBlank(contentVersionId) ? contentVersionId : null;
        }
    }
    
    public class ProjectWrapper {
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String title { get; set; }
        @AuraEnabled public String caseStudiesFileName { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public Boolean isSelf { get; set; }
        @AuraEnabled public String caseStudies { get; set; }
        @AuraEnabled public String references { get; set; }
        @AuraEnabled public Boolean projectCompleted { get; set; }
        @AuraEnabled public List<ReviewWrapper> reviews { get; set; }
        
        public ProjectWrapper(Service_Provider_Projects__c proj, Boolean isSelf) {
            this.id = proj.Id;
            this.title = proj.Name;
            this.isSelf = isSelf;
            this.description = proj.Description_Of_Project__c;
            this.caseStudies = proj.Case_Studie__c != null ? proj.Case_Studie__c : '';
            this.caseStudiesFileName = proj.Case_Studies_File_Name__c != null ? proj.Case_Studies_File_Name__c : '';
            this.references = proj.References__c != null ? proj.References__c : '';
            this.projectCompleted = proj.Project_Completed__c;
            
            this.reviews = new List<ReviewWrapper>();
            if (proj.Reviews__r != null && !proj.Reviews__r.isEmpty()) {
                for (Reviews__c review : proj.Reviews__r) {
                    this.reviews.add(new ReviewWrapper(review));
                }
            }
        }
    }
    
    public class ResponseWrapper {
        @AuraEnabled public Object data { get; set; }
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public String message { get; set; }
        
        public ResponseWrapper(Object data, Boolean success, String message) {
            this.data = data;
            this.success = success;
            this.message = message;
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getServiceProviderId(Id userId) {
        try {
            if (String.isBlank(userId)) {
                return new ResponseWrapper(null, false, 'Invalid Organization');
            }
            
            List<Service_Providers__c> providers = [
                SELECT Id
                FROM Service_Providers__c
                WHERE Account__r.User__c = :userId
                LIMIT 1
            ];
            
            if (providers.isEmpty()) {
                return new ResponseWrapper(null, false, 'No Service Provider found for this Account');
            }
            
            return new ResponseWrapper(providers[0].Id, true, '');
            
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ServiceProviderProjectController.getServiceProviderId',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Error retrieving Service Provider: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getProjects(Id serviceProviderId, Integer limitSize, Integer offsetSize) {
        try {
            List<Service_Provider_Projects__c> projects = [
                SELECT Id, Name, Description_Of_Project__c, Case_Studie__c,
                    Case_Studies_File_Name__c, References__c, Project_Completed__c,
                    (SELECT Id, Customer_Name__c, Rating__c, Customer_Review__c,
                            CreatedDate, User__r.FullPhotoUrl, User__c
                     FROM Reviews__r
                     ORDER BY CreatedDate DESC)
                FROM Service_Provider_Projects__c
                WHERE Service_Providers__c = :serviceProviderId
                ORDER BY CreatedDate DESC
                LIMIT :limitSize
                OFFSET :offsetSize
            ];
            
            List<Service_Providers__c> serviceProvider = [
                SELECT Id, Teams__c, Account__r.User__c
                FROM Service_Providers__c
                WHERE Id = :serviceProviderId
            ];
            
            Boolean isSelf = MosambiUtility.isSelf(serviceProvider[0].Account__r.User__c);
            if (projects.size() == 0) {
                List<ProjectWrapper> results = new List<ProjectWrapper>();
                results.add(new ProjectWrapper(new Service_Provider_Projects__c(), isSelf));
                return new ResponseWrapper(results, true, '');
            }
            
            List<ProjectWrapper> results = new List<ProjectWrapper>();
            for (Service_Provider_Projects__c proj : projects) {
                results.add(new ProjectWrapper(proj, isSelf));
            }
            return new ResponseWrapper(results, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ServiceProviderProjectController.getProjects',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Error fetching projects: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper createProject(Id serviceProviderId, ProjectInput input) {
        try {
            List<Service_Providers__c> serviceProvider = [
                SELECT Id, Teams__c, Account__r.User__c
                FROM Service_Providers__c
                WHERE Id = :serviceProviderId
            ];
            
            if (String.isBlank(serviceProviderId)) {
                return new ResponseWrapper(null, false, 'Service Provider ID is required');
            }
            
            Boolean isSelf = MosambiUtility.isSelf(serviceProvider[0].Account__r.User__c);
            if (!isSelf) {
                return new ResponseWrapper(null, false, 'You are not authorized to perform this action');
            }
            if (input == null || String.isBlank(input.title)) {
                return new ResponseWrapper(null, false, 'Project title is required');
            }
            
            Service_Provider_Projects__c proj = new Service_Provider_Projects__c();
            proj.Service_Providers__c = serviceProviderId;
            proj.Name = input.title;
            proj.Description_Of_Project__c = input.description;
            proj.References__c = input.references != null ? input.references : null;
            proj.Project_Completed__c = input.projectCompleted;
            
            if (input.caseStudies != null && !String.isBlank(input.caseStudies.fileName) && !String.isBlank(input.caseStudies.contentVersionId)) {
                FileUploadController.UploadResult file = FileUploadController.generatePublicURL(input.caseStudies.contentVersionId);
                if (!String.isBlank(file.distributionPublicUrl)) {
                    proj.Case_Studie__c = file.distributionPublicUrl;
                    proj.Case_Studies_File_Name__c = input.caseStudies.fileName;
                }
            }
            
            insert proj;
            
            Service_Provider_Projects__c insertedProj = [
                SELECT Id, Name, Description_Of_Project__c, Case_Studie__c, References__c, Project_Completed__c, Case_Studies_File_Name__c,
                       (SELECT Id, Customer_Name__c, Rating__c, Customer_Review__c, CreatedDate, User__r.FullPhotoUrl, User__c
                        FROM Reviews__r
                        ORDER BY CreatedDate DESC)
                FROM Service_Provider_Projects__c
                WHERE Id = :proj.Id
                LIMIT 1
            ];
            
            return new ResponseWrapper(new ProjectWrapper(insertedProj, isSelf), true, '');
            
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ServiceProviderProjectController.createProject',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Error creating project: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper updateProject(ProjectUpdateInput input) {
        try {
            List<Service_Provider_Projects__c> serviceproviderproject = [
                SELECT Id, Service_Providers__c
                FROM Service_Provider_Projects__c
                WHERE Id = :input.id
            ];
            List<Service_Providers__c> serviceProvider = [
                SELECT Id, Teams__c, Account__r.User__c
                FROM Service_Providers__c
                WHERE Id = :serviceproviderproject[0].Service_Providers__c
            ];
            Boolean isSelf = MosambiUtility.isSelf(serviceProvider[0].Account__r.User__c);
            if (!isSelf) {
                return new ResponseWrapper(null, false, 'You are not authorized to perform this action');
            }
            if (input == null || input.id == null) {
                return new ResponseWrapper(null, false, 'Project Id is required for update');
            }
            
            Service_Provider_Projects__c proj = [
                SELECT Id, Name, Description_Of_Project__c, Case_Studie__c, References__c, Project_Completed__c
                FROM Service_Provider_Projects__c
                WHERE Id = :input.id
                LIMIT 1
            ];
            
            proj.Name = input.title;
            proj.Description_Of_Project__c = input.description;
            proj.References__c = input.references != null ? input.references : null;
            proj.Project_Completed__c = input.projectCompleted;
            
            if (input.caseStudies != null && !String.isBlank(input.caseStudies.fileName) && !String.isBlank(input.caseStudies.contentVersionId)) {
                FileUploadController.UploadResult file = FileUploadController.generatePublicURL(input.caseStudies.contentVersionId);
                if (!String.isBlank(file.distributionPublicUrl)) {
                    proj.Case_Studie__c = file.distributionPublicUrl;
                    proj.Case_Studies_File_Name__c = input.caseStudies.fileName;
                }
            }
            
            update proj;
            
            Service_Provider_Projects__c updatedProj = [
                SELECT Id, Name, Description_Of_Project__c, Case_Studie__c, References__c, Project_Completed__c, Case_Studies_File_Name__c,
                       (SELECT Id, Customer_Name__c, Rating__c, Customer_Review__c, CreatedDate,
                               User__r.FullPhotoUrl, User__c
                        FROM Reviews__r
                        ORDER BY CreatedDate DESC)
                FROM Service_Provider_Projects__c
                WHERE Id = :proj.Id
                LIMIT 1
            ];
            
            return new ResponseWrapper(new ProjectWrapper(updatedProj, isSelf), true, '');
            
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ServiceProviderProjectController.updateProject',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Error updating project: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getReviewsForProject(Id projectId) {
        try {
            if (String.isBlank(projectId)) {
                return new ResponseWrapper(null, false, 'Project ID is required');
            }
            
            List<Reviews__c> reviews = [
                SELECT Id, Customer_Name__c, Rating__c, Customer_Review__c, CreatedDate, User__r.FullPhotoUrl, User__c
                FROM Reviews__c
                WHERE Service_Provider_Projects__c = :projectId
                ORDER BY CreatedDate DESC
            ];
            
            List<ReviewWrapper> results = new List<ReviewWrapper>();
            for (Reviews__c review : reviews) {
                results.add(new ReviewWrapper(review));
            }
            return new ResponseWrapper(results, true, '');
            
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ServiceProviderProjectController.getReviewsForProject',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Error fetching reviews: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper createReview(Id userId, Id projectId, ReviewInput input) {
        try {
            if (String.isBlank(projectId)) {
                return new ResponseWrapper(null, false, 'Project ID is required');
            }
            if (input == null) {
                return new ResponseWrapper(null, false, 'Review input is required');
            }
            if (input.rating == null || input.rating < 1 || input.rating > 5) {
                return new ResponseWrapper(null, false, 'Rating must be between 1 and 5');
            }
            
            Id currentUserId = UserInfo.getUserId();
            User u = [SELECT Id, Contact.AccountId FROM User WHERE Id = :currentUserId];
            Account acc = [SELECT Id FROM Account WHERE Id = :u.Contact.AccountId];
            
            Reviews__c review = new Reviews__c();
            review.Service_Provider_Projects__c = projectId;
            review.User__c = currentUserId;
            review.Rating__c = input.rating;
            review.Customer_Review__c = input.reviewText;
            
            insert review;
            
            List<Service_Provider_Projects__c> projects = [
                SELECT Service_Providers__c
                FROM Service_Provider_Projects__c
                WHERE Id = :projectId
            ];
            List<AggregateResult> aggResult = [
                SELECT AVG(Rating__c) avgRating, COUNT(Id) reviewCount
                FROM Reviews__c
                WHERE Service_Provider_Projects__r.Service_Providers__c = :projects[0].Service_Providers__c
            ];
            
            List<Account> serviceProviderAcc = [
                SELECT Id, Total_Reviews_Received_by_the_Org__c, Customer_Rating__c
                FROM Account
                WHERE User__c = :userId
            ];
            
            Decimal averageRating = (Decimal) aggResult[0].get('avgRating');
            Decimal normalizedRating = averageRating.setScale(2);
            
            if (serviceProviderAcc != null) {
                Integer totalReviews = Integer.valueOf(aggResult[0].get('reviewCount'));
                serviceProviderAcc[0].Total_Reviews_Received_by_the_Org__c = totalReviews;
                serviceProviderAcc[0].Customer_Rating__c = normalizedRating;
                
                List<Database.SaveResult> results = Database.update(serviceProviderAcc, false);
                for (Database.SaveResult sr : results) {
                    if (!sr.isSuccess()) {
                        System.debug('Failed to update account ID: ' + sr.getId());
                        for (Database.Error err : sr.getErrors()) {
                            System.debug('Error message: ' + err.getMessage());
                        }
                    }
                }
            }
            
            Reviews__c insertedReview = [
                SELECT Id, Customer_Name__c, Rating__c, Customer_Review__c, CreatedDate, User__r.FullPhotoUrl, User__c
                FROM Reviews__c
                WHERE Id = :review.Id
                LIMIT 1
            ];
            
            return new ResponseWrapper(new ReviewWrapper(insertedReview), true, '');
            
        } catch (DmlException e) {
            IntegrationLogs.logIntegration(
                'ServiceProviderProjectController.createReview',
                e.getDmlMessage(0) + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Database error: ' + e.getDmlMessage(0));
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ServiceProviderProjectController.createReview',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Error creating review: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper updateReview(Id userId, Id reviewId, ReviewInput input) {
        try {
            if (String.isBlank(reviewId)) {
                return new ResponseWrapper(null, false, 'Review ID is required');
            }
            if (input == null) {
                return new ResponseWrapper(null, false, 'Review input is required');
            }
            if (input.rating == null || input.rating < 1 || input.rating > 5) {
                return new ResponseWrapper(null, false, 'Rating must be between 1 and 5');
            }
            
            Reviews__c review = [
                SELECT Id, Rating__c, Customer_Review__c, User__c, User__r.FullPhotoUrl, Service_Provider_Projects__c
                FROM Reviews__c
                WHERE Id = :reviewId
                LIMIT 1
            ];
            
            if (review.User__c != UserInfo.getUserId()) {
                return new ResponseWrapper(null, false, 'You can only edit your own reviews');
            }
            
            review.Rating__c = input.rating;
            review.Customer_Review__c = input.reviewText;
            
            update review;
            
            List<Service_Provider_Projects__c> projects = [
                SELECT Service_Providers__c
                FROM Service_Provider_Projects__c
                WHERE Id = :review.Service_Provider_Projects__c
            ];
            List<AggregateResult> aggResult = [
                SELECT AVG(Rating__c) avgRating, COUNT(Id) reviewCount
                FROM Reviews__c
                WHERE Service_Provider_Projects__r.Service_Providers__c = :projects[0].Service_Providers__c
            ];
            
            List<Account> serviceProviderAcc = [
                SELECT Id, Total_Reviews_Received_by_the_Org__c, Customer_Rating__c
                FROM Account
                WHERE User__c = :userId
            ];
            
            Decimal averageRating = (Decimal) aggResult[0].get('avgRating');
            Decimal normalizedRating = averageRating.setScale(2);
            
            if (serviceProviderAcc != null) {
                Integer totalReviews = Integer.valueOf(aggResult[0].get('reviewCount'));
                serviceProviderAcc[0].Total_Reviews_Received_by_the_Org__c = totalReviews;
                serviceProviderAcc[0].Customer_Rating__c = normalizedRating;
                
                List<Database.SaveResult> results = Database.update(serviceProviderAcc, false);
                for (Database.SaveResult sr : results) {
                    if (!sr.isSuccess()) {
                        System.debug('Failed to update account ID: ' + sr.getId());
                        for (Database.Error err : sr.getErrors()) {
                            System.debug('Error message: ' + err.getMessage());
                        }
                    }
                }
            }
            
            Reviews__c updatedReview = [
                SELECT Id, Customer_Name__c, Rating__c, Customer_Review__c, CreatedDate, User__r.FullPhotoUrl, User__c
                FROM Reviews__c
                WHERE Id = :review.Id
                LIMIT 1
            ];
            
            return new ResponseWrapper(new ReviewWrapper(updatedReview), true, '');
            
        } catch (DmlException e) {
            IntegrationLogs.logIntegration(
                'ServiceProviderProjectController.updateReview',
                e.getDmlMessage(0) + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Database error: ' + e.getDmlMessage(0));
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ServiceProviderProjectController.updateReview',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Error updating review: ' + e.getMessage());
        }
    }
}