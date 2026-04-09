public with sharing class TeamMemberController {
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getTeamMembers(Id userId, Integer limitSize, Integer offsetSize) {
        try {
            
            if(userId == null) {
                return new ResponseWrapper(null, false, 'Invalid Data');
            }
            
            // Get Account RecordType Name
            List<Account> acc = [
                SELECT Id, RecordType.Name
                FROM Account
                WHERE User__c = :userId
                LIMIT 1
                ];
            
            if(acc.size() == 0) {
                return new ResponseWrapper(null, false, 'Invalide Organization');
            }
            
            String recordTypeName = acc[0].RecordType.Name;
            
            // Get Team Id from junction method
            Map<String, Id> roleBasedJuctionObject =
                LinkOrganizationController.getOrganizationRecordId(
                String.valueOf(acc[0].Id),
            recordTypeName
                );
            
            if (roleBasedJuctionObject == null ||
            !roleBasedJuctionObject.containsKey('Teams__c')) {
                return new ResponseWrapper(new List<TeamMemberWrapper>(), true, '');
            }
            
            Id teamId = roleBasedJuctionObject.get('Teams__c');
            
            // Get Members
            List<Member__c> members = [
                        SELECT UserName__c, Email__c, MemberType__c,User__r.FullPhotoUrl,Mosambi_Profile__c
                        FROM Member__c
                        WHERE Teams__c = :teamId AND Approval_Status__c = 'Accepted' AND isCurrentMember__c = true
                        ORDER BY CreatedDate DESC LIMIT :limitSize OFFSET :offsetSize
                        ];
            
            // Wrap and return
            List<TeamMemberWrapper> result = new List<TeamMemberWrapper>();
            for (Member__c m : members) {
                result.add(new TeamMemberWrapper(m));
            }
            return new ResponseWrapper(result, true, '');
        } catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
        
    }
    
    // INNER WRAPPER CLASS
    public class TeamMemberWrapper {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String email;
        @AuraEnabled public String memberType;
        @AuraEnabled public String imageUrl;
        @AuraEnabled public String mosambiProfile;
        
        
        
        public TeamMemberWrapper(Member__c m) {
            id = m.Id;
            name = m.UserName__c;
            email = m.Email__c;
            memberType = m.memberType__c;
            imageUrl = m.User__r.FullPhotoUrl;
            mosambiProfile=m.Mosambi_Profile__c;
        }
    }
    
    public class ResponseWrapper {
        @AuraEnabled public Object data {get; set;}
        @AuraEnabled public Boolean success {get; set;}
        @AuraEnabled public String message {get; set;}
        
        ResponseWrapper( Object data, Boolean success, String message) {
            this.data = data;
            this.success = success;
            this.message = message;
        }
    }
}