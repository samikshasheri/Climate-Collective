public without sharing class ProfileDetailsController {
    
    @AuraEnabled(cacheable=true)
    public  static ResponseWrapper isCurrentUser(String userId) {
        try{
            if(String.isBlank(userId)) {
                return new ResponseWrapper(null, false, 'Invalid User');
            }
            Boolean isSelf = MosambiUtility.isSelf(userId);
            return new ResponseWrapper(isSelf, true, '');
        }
        catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.isCurrentUser',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper isOrganization(String userId) {
        try{
            if(String.isBlank(userId)) {
                return new ResponseWrapper(null, false, 'Invalid User');
            }
            
            List<User> user = [SELECT isOrganization__c FROM User WHERE Id =: userId LIMIT 1];
            if(user.size() == 0) {
                return new ResponseWrapper(null, false, 'Invalid User');
            }
            
            return new ResponseWrapper(user[0].isOrganization__c, true, '');
            
        }
        catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getCurrentUserProfile(String targetId) {
        try{
            if (String.isBlank(targetId)) {
                return new ResponseWrapper(null, false, 'Invalid User');
            }
            
            Boolean self = MosambiUtility.isSelf(targetId);
            Boolean isFollower = false;
            Boolean isFollowing = false;
            
            if(!self) {
                Map<String, Boolean> follow = MosambiUtility.userDataVisiblity(targetId);
                isFollower = follow.get('isFollower');
                isFollowing = follow.get('isFollowing');
            }
            
            String userId = targetId.subString(0,15);
            User currentUser;
            String queryUserProfile = 'SELECT Id, FirstName, LastName, Name, AboutMe, FullPhotoUrl , Banner_image__c, Username, Email, ' +
                'Street, City, State, PostalCode, Country ' +
                'FROM User WHERE Id = \''+ userId + '\' LIMIT 1';
            
            currentUser = Database.query(queryUserProfile);
            List<User> con= [SELECT Contact.Approval_Status__c FROM user Where id=:UserInfo.getUserId()];
            Boolean isApproved;
            if(!con.isEmpty()){
                if(con[0].Contact.Approval_Status__c=='Approved'){
                    isApproved = true;
                }
            }
            
            
            String firstName = currentUser.FirstName != null ? currentUser.FirstName : '';
            String lastName = currentUser.LastName != null ? currentUser.LastName : '';
            String name = currentUser.Name != null ? currentUser.Name : '';
            
            String aboutMe = currentUser.AboutMe != null ? currentUser.AboutMe : '';
            String backgroundProfilePic = currentUser.Banner_image__c != null ? currentUser.Banner_image__c : '';
            String fullPhotoUrl = currentUser.FullPhotoUrl  != null ? currentUser.FullPhotoUrl  : '';
            String email = currentUser.Email != null ? currentUser.Email : '';
            
            
            String address = '';
            if(currentUser.City != null) address += currentUser.City + ', ';
            if(currentUser.State != null) address += currentUser.State + ', ';
            if(currentUser.Country != null) address += currentUser.Country;
            UserProfileWrapper profileWrapper = new UserProfileWrapper(
                firstName, lastName, name, email, aboutMe,
                fullPhotoUrl, backgroundProfilePic, address,
                self, isFollower, isFollowing, isApproved
            );
            return new ResponseWrapper(profileWrapper, true, '');
        }catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getPrimaryRole(String targetId) {
        try{
            if (String.isBlank(targetId)) {
                return new ResponseWrapper(null, false, 'Invalid User');
            }
            String userId = targetId.subString(0,15);
            List<Role__c> roles = [
                SELECT Id, User__c, isPrimary__c, Community_Identity__c, Associated_Contact__c
                FROM Role__c
                WHERE User__c = :userId AND isPrimary__c = true
                LIMIT 1
            ];
            if (roles.isEmpty() || roles[0].Associated_Contact__c == null) {
                return new ResponseWrapper(null, true, '');
            }
            return new ResponseWrapper(roles[0].Community_Identity__c, true, '');
            //return NULL;
        }catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
        
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getConnectionCounts(String userId) {
        try {
            if (String.isEmpty(userId)) {
                return new ResponseWrapper(null, false, 'Invalid User');
            }
            userId = userId.subString(0, 15);
            Id netId = MosambiUtility.getNetworkId();
            
            AggregateResult[] followers = [SELECT COUNT(Id) total FROM EntitySubscription WHERE ParentId     = :userId AND NetworkId = :netId];
            AggregateResult[] following = [SELECT COUNT(Id) total FROM EntitySubscription WHERE SubscriberId = :userId AND NetworkId = :netId];
            
            Integer followingCount = following.isEmpty() ? 0 : (Integer) following[0].get('total');
            Integer followersCount = followers.isEmpty() ? 0 : (Integer) followers[0].get('total');
            
            return new ResponseWrapper(new ConnectionWrapper(followingCount, followersCount), true, '');
        } catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getUserRoles(String userId) {
        try {
            if (String.isBlank(userId)) {
                return new ResponseWrapper(null, false, 'Invalid User');
            }
            userId = userId.subString(0, 15);
            List<Role__c> roles = [
                SELECT Id, Associated_Contact__c, isPrimary__c
                FROM Role__c
                WHERE User__c = :userId AND Approval_Status__c = 'Approved'
                ORDER BY isPrimary__c DESC
            ];
            List<RolesWrapper> rolesWrapper = new List<RolesWrapper>();
            for (Role__c role : roles) {
                rolesWrapper.add(new RolesWrapper(role.Id, role.Associated_Contact__c, role.isPrimary__c));
            }
            return new ResponseWrapper(rolesWrapper, true, '');
        } catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }

    @AuraEnabled
    public static ResponseWrapper updateBannerPhotoUrl(String contentVersionId, String userId) {
        try {
            FileUploadController.UploadResult result = FileUploadController.generatePublicURL(contentVersionId);
            User u = new User(Id = userId, Banner_image__c = result.contentDownloadUrl);
            update u;
            return new ResponseWrapper(u.Banner_image__c, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.updateBannerPhotoUrl',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }

    @AuraEnabled
    public static ResponseWrapper uploadProfilePic(String contentVersionId, String userId) {
        try {
            Id netId = MosambiUtility.getNetworkId();
            ContentVersion doc = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersionId];
            ConnectApi.UserProfiles.setPhoto(netId, userId, doc.ContentDocumentId, null);
            User u = [SELECT Id, FullPhotoUrl FROM User WHERE Id = :userId LIMIT 1];
            return new ResponseWrapper(u.FullPhotoUrl, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.uploadProfilePic',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }

    @AuraEnabled
    public static ResponseWrapper updateUserProfile(
        String userId, String aboutMe, String firstName, String lastName, String email
    ) {
        try {
            if (String.isBlank(userId)) {
                return new ResponseWrapper(null, false, 'Unauthorized User');
            }
            if (!MosambiUtility.isSelf(userId)) {
                return new ResponseWrapper(null, false, 'Unauthorized User');
            }
            
            User u = [SELECT Id, AboutMe, FirstName, LastName FROM User WHERE Id = :userId LIMIT 1];
            if (!String.isBlank(aboutMe))   u.AboutMe   = aboutMe;
            if (!String.isBlank(firstName)) u.FirstName = firstName;
            if (!String.isBlank(lastName))  u.LastName  = lastName;
            update u;
            
            List<Member__c> members = [SELECT Id, Name FROM Member__c WHERE User__c = :userId];
            for (Member__c m : members) {
                m.Name = u.FirstName + ' ' + u.LastName;
            }
            if (members.size() > 0) {
                update members[0];
            }
            
            return new ResponseWrapper(
                new UpdatedUserProfileWrapper(u.FirstName, u.LastName, u.AboutMe),
                true, ''
            );
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.updateUserProfile',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }

    @AuraEnabled
    public static ResponseWrapper followUser(String followingId) {
        try {
            if (String.isEmpty(followingId)) {
                return new ResponseWrapper(null, false, 'Invalid User');
            }
            Id netId = MosambiUtility.getNetworkId();
            EntitySubscription sub = new EntitySubscription(
                SubscriberId = UserInfo.getUserId(),
                ParentId     = followingId,
                NetworkId    = netId
            );
            Database.insert(sub);
            EntitySubscriptionHandler.sendBellForFollowChange(UserInfo.getUserId(), followingId, true);
            return new ResponseWrapper(true, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.followUser',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, e.getMessage());
        }
    }

    @AuraEnabled
    public static ResponseWrapper UnfollowUser(String followingId) {
        try {
            if (String.isEmpty(followingId)) {
                return new ResponseWrapper(null, false, 'Invalid User');
            }
            Id netId = MosambiUtility.getNetworkId();
            List<EntitySubscription> sub = [
                SELECT Id FROM EntitySubscription
                WHERE NetworkId = :netId
                AND SubscriberId = :UserInfo.getUserId()
                AND ParentId = :followingId
                LIMIT 1
            ];
            if (!sub.isEmpty()) {
                Database.delete(sub[0]);
                return new ResponseWrapper(true, true, '');
            }
            return new ResponseWrapper(false, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.UnfollowUser',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getPicklistValues(String objName, String fieldName) {
        try {
            List<String> picklistValues = new List<String>();
            Schema.SObjectType sobjectType = Schema.getGlobalDescribe().get(objName);
            if (sobjectType == null) {
                return new ResponseWrapper(picklistValues, true, '');
            }
            Schema.DescribeSObjectResult describe = sobjectType.getDescribe();
            Map<String, Schema.SObjectField> fieldMap = describe.fields.getMap();
            Schema.SObjectField field = fieldMap.get(fieldName);
            if (field == null) {
                return new ResponseWrapper(picklistValues, true, '');
            }
            Schema.DescribeFieldResult fieldResult = field.getDescribe();
            for (Schema.PicklistEntry entry : fieldResult.getPicklistValues()) {
                picklistValues.add(entry.getLabel());
            }
            return new ResponseWrapper(picklistValues, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.getPicklistValues',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getGroupsCount(Id userId) {
        try {
            Integer cnt = [SELECT COUNT() FROM CollaborationGroupMember WHERE MemberId = :userId];
            return new ResponseWrapper(cnt, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.getGroupsCount',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }

    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getFilesCount(Id userId) {
        try {
            Integer cnt = [SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId = :userId];
            return new ResponseWrapper(cnt, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.getFilesCount',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }

    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getCasesCreatedByUserCount(Id userId) {
        try {
            Integer cnt = [SELECT COUNT() FROM Case WHERE CreatedById = :userId];
            return new ResponseWrapper(cnt, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.getCasesCreatedByUserCount',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }

    public class UpdatedUserProfileWrapper {
        @AuraEnabled public String firstName;
        @AuraEnabled public String lastName;
        @AuraEnabled public String aboutMe;
        
        
        public UpdatedUserProfileWrapper(String firstName, String lastName, String aboutMe) {
            this.aboutMe = aboutMe;
            this.firstName = firstName;
            this.lastName = lastName;
        }
    }
    
    
    
    public class UserProfileWrapper {
        @AuraEnabled public String firstName;
        @AuraEnabled public String lastName;
        @AuraEnabled public String name;
        @AuraEnabled public String email;
        @AuraEnabled public String aboutMe;
        @AuraEnabled public String profileImageUrl;
        @AuraEnabled public String backgroundProfilePic;
        @AuraEnabled public String address;
        @AuraEnabled public Boolean self;
        @AuraEnabled public Boolean isFollower;
        @AuraEnabled public Boolean isFollowing;
        @AuraEnabled public Boolean isApproved;
        
        
        public UserProfileWrapper(String firstName, String lastName, String name,String email,
                                  String aboutMe,String profileImageUrl, String backgroundProfilePic,String address,Boolean self, Boolean isFollower, Boolean isFollowing,Boolean isApproved) {
                                      this.firstName = firstName;
                                      this.lastName = lastName;
                                      this.name = name;
                                      this.email = email;
                                      this.aboutMe = aboutMe;
                                      this.profileImageUrl = profileImageUrl;
                                      this.backgroundProfilePic = backgroundProfilePic;
                                      this.address = address;
                                      this.self = self;
                                      this.isFollower = isFollower;
                                      this.isFollowing = isFollowing;
                                      this.isApproved = isApproved;
                                  }
    }
    
    
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getUserRolesMethod(String userId) {
        try {
            if (String.isBlank(userId)) {
                return new ResponseWrapper(new List<RolesWrapper>(), true, '');
            }
            userId = userId.substring(0, 15);
            List<Role__c> roles = [
                SELECT Id, Community_Identity__c, IsPrimary__c
                FROM Role__c
                WHERE User__c = :userId
                AND (IsPrimary__c = true OR Investor_Verification_Status__c = 'Approved')
                ORDER BY IsPrimary__c DESC, CreatedDate ASC
            ];
            List<RolesWrapper> result = new List<RolesWrapper>();
            for (Role__c r : roles) {
                result.add(new RolesWrapper(r.Id, r.Community_Identity__c, r.IsPrimary__c));
            }
            return new ResponseWrapper(result, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ProfileDetailsController.getUserRolesMethod',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
    
    public class RolesWrapper {
        @AuraEnabled public String role;      // Community Identity
        @AuraEnabled public Boolean isPrimary;
        @AuraEnabled public String roleId;
        
        
        public RolesWrapper(String roleId, String role, Boolean isPrimary) {
            this.roleId = roleId;
            this.role = role;
            this.isPrimary = isPrimary;
        }
    }
    
    
    public class ProfilePicUpdateWrapper {
        Id communityId;
        Id contentDocumentId;
        public ProfilePicUpdateWrapper(Id communityId, Id contentDocumentId) {
            this.communityId = communityId;
            this.contentDocumentId = contentDocumentId;
        }
    }
    
    public class ConnectionWrapper {
        @AuraEnabled public Integer following;
        @AuraEnabled public Integer followers;
        public ConnectionWrapper(Integer following, Integer followers) {
            this.following = following;
            this.followers = followers;
        }
    }
    
    public class CompanyInvestment {
        @AuraEnabled public Integer id { get; set; }
        @AuraEnabled public String company { get; set; }
        @AuraEnabled public Decimal investedAmount { get; set; }
        @AuraEnabled public String industry { get; set; }
        @AuraEnabled public Date investedDate { get; set; }
        @AuraEnabled public Decimal equityPercentage { get; set; }
        
    }
    public class ResponseWrapper {
        @AuraEnabled public Object data    { get; set; }
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public String message  { get; set; }
        
        public ResponseWrapper(Object data, Boolean success, String message) {
            this.data    = data;
            this.success = success;
            this.message = message;
        }
    }
}