public without sharing class ClimateTechLeaders {
    
    
        
    public class LeaderData {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public String photoUrl;
        @AuraEnabled public String bannerUrl;
        @AuraEnabled public String title;
        @AuraEnabled public String category;
        @AuraEnabled public String description;
        @AuraEnabled public Integer following;
        @AuraEnabled public Integer followers;
        @AuraEnabled public Boolean isFollowing;
        @AuraEnabled public String  company;
        @AuraEnabled public Boolean isOrganization; 
    }
    
    private class ConnectionWrapper {
        public Integer following;
        public Integer followers;
        
        public ConnectionWrapper() {
            following = 0;
            followers = 0;
        }
    }
    
    
        
    @AuraEnabled(cacheable=true)
    public static List<String> getCommunityIdentities() {
        List<String> communityIdentities = MosambiUtility.getPicklistValues('Role__c', 'Community_Identity__c');
        return communityIdentities;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<LeaderData> getAllLeaders() {
        
        Id currentUserId = UserInfo.getUserId();
        Id networkId = MosambiUtility.getNetworkId();
        
        
        Set<Id> networkUserIds = new Set<Id>();
        for (NetworkMember nm : [
            SELECT MemberId
            FROM NetworkMember
            WHERE NetworkId = :networkId
        ]) {
            networkUserIds.add(nm.MemberId);
        }
        
        if (networkUserIds.isEmpty()) {
            return new List<LeaderData>();
        }
        
        
        List<User> users = [
            SELECT Id, FirstName, LastName, FullPhotoUrl, BannerPhotoUrl,
                   AboutMe, Title, Account.Name, Account.IsMosambiOrg__c
            FROM User
            WHERE IsActive = true
              AND (Profile.Name = 'Mosambi Admins' OR Profile.Name = 'Customer User Login Plus')
              AND Id IN :networkUserIds
              AND Id != :currentUserId
              ORDER BY FirstName
        ];
        
        if (users.isEmpty()) {
            return new List<LeaderData>();
        }
        
        Set<Id> userIds = new Set<Id>();
        for (User u : users) userIds.add(u.Id);
        
       
        Map<Id, Role__c> roleMap = new Map<Id, Role__c>();
        for (Role__c r : [
            SELECT User__c, Community_Identity__c
            FROM Role__c
            WHERE User__c IN :userIds AND isPrimary__c = true
        ]) {
            roleMap.put(r.User__c, r);
        }
        
        
        Map<Id, Boolean> followMap = new Map<Id, Boolean>();
        for (EntitySubscription es : [
            SELECT ParentId
            FROM EntitySubscription
            WHERE SubscriberId = :currentUserId
              AND ParentId IN :userIds
              AND NetworkId = :networkId
        ]) {
            followMap.put(es.ParentId, true);
        }
        
       
        Map<Id, ConnectionWrapper> connectionMap =
            getBulkConnectionCounts(userIds, networkId);
        
        
        List<LeaderData> result = new List<LeaderData>();
        for (User u : users) {
            result.add(
                buildLeaderData(
                u,
            roleMap.get(u.Id),
            connectionMap.get(u.Id),
            followMap
                )
                );
        }
        
        return result;
    }
    
    
        
    private static Map<Id, ConnectionWrapper>
    getBulkConnectionCounts(Set<Id> userIds, Id networkId) {
        
        Map<Id, ConnectionWrapper> result = new Map<Id, ConnectionWrapper>();
        
        for (Id uid : userIds) {
            result.put(uid, new ConnectionWrapper());
        }
        
       
        for (AggregateResult ar : [
            SELECT ParentId pid, COUNT(Id) total
            FROM EntitySubscription
            WHERE ParentId IN :userIds
              AND NetworkId = :networkId
            GROUP BY ParentId
        ]) {
            result.get((Id) ar.get('pid')).followers =
                (Integer) ar.get('total');
        }
        
        
        for (AggregateResult ar : [
            SELECT SubscriberId sid, COUNT(Id) total
            FROM EntitySubscription
            WHERE SubscriberId IN :userIds
              AND NetworkId = :networkId
            GROUP BY SubscriberId
        ]) {
            result.get((Id) ar.get('sid')).following =
                (Integer) ar.get('total');
        }
        
        return result;
    }
    
    
        
    private static LeaderData buildLeaderData(
        User u,
    Role__c role,
    ConnectionWrapper cw,
    Map<Id, Boolean> followMap
    ) {
        LeaderData ld = new LeaderData();
        ld.id = u.Id;
        if(String.isBlank(u.FirstName)){
            ld.name = u.LastName;
        }else{
            ld.name = u.FirstName + ' ' + u.LastName;
        }
        ld.photoUrl = u.FullPhotoUrl;
        ld.bannerUrl = u.BannerPhotoUrl;
        ld.title = u.Title;
        ld.description = u.AboutMe;
        ld.company = u.Account.Name;
        ld.isOrganization = u.Account.IsMosambiOrg__c == true;
        ld.category = (role != null && String.isNotBlank(role.Community_Identity__c))
            ? role.Community_Identity__c
            : null;
        ld.followers = cw != null ? cw.followers : 0;
        ld.following = cw != null ? cw.following : 0;
        ld.isFollowing = followMap.containsKey(u.Id);
        return ld;
    }
    
        
    @AuraEnabled
    public static void followUser(String followerId, String followeeId) {
        Id networkId = MosambiUtility.getNetworkId();
        
        if (followerId == followeeId) {
            throw new AuraHandledException('You cannot follow yourself');
        }
        
        if ([
            SELECT COUNT()
            FROM EntitySubscription
            WHERE SubscriberId = :followerId
              AND ParentId = :followeeId
              AND NetworkId = :networkId
        ] == 0) {
            insert new EntitySubscription(
                SubscriberId = followerId,
            ParentId = followeeId,
            NetworkId = networkId
                );
            EntitySubscriptionHandler.sendBellForFollowChange(followerId,followeeId, true);
        }
    }
    
    @AuraEnabled
    public static void unfollowUser(String followerId, String followeeId) {
        Id networkId = MosambiUtility.getNetworkId();
        delete [
            SELECT Id
            FROM EntitySubscription
            WHERE SubscriberId = :followerId
              AND ParentId = :followeeId
              AND NetworkId = :networkId
        ];
    }
}