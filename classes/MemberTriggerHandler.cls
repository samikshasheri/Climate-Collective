public with sharing class MemberTriggerHandler {

      private static final Map<String, String> COMMUNITY_TO_OBJECT_API = new Map<String, String>{
        'Startup'          => 'Startup__c',
        'Investor'         => 'Investor__c',
        'Foundation'       => 'Foundation__c',
        'Corporate'        => 'Corporate__c',
        'Service_Providers'=> 'Service_Providers__c',
        'Government_Agency'=> 'Government_Agency__c',
        'ESO'              => 'ESO__c'
    };
public static void handleAfterUpdate(
        List<Member__c> newList,
        Map<Id, Member__c> oldMap
    ) {
        List<Member__c> newlyApprovedMembers = new List<Member__c>();

        for (Member__c member : newList) {
            Member__c oldMember = oldMap.get(member.Id);
            if (member.Approval_Status__c == 'Accepted'
                && oldMember.Approval_Status__c != 'Accepted') {
                newlyApprovedMembers.add(member);
            }
        }

        if (newlyApprovedMembers.isEmpty()) {
            return;
        }

        processMemberApprovals(newlyApprovedMembers);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Core processing
    // ─────────────────────────────────────────────────────────────────────────
    private static void processMemberApprovals(List<Member__c> approvedMembers) {

        // Collect user Ids and team Ids from approved members
        Set<Id> userIds  = new Set<Id>();
        Set<Id> teamIds  = new Set<Id>();

        // Map: userId -> approved Member__c (last one wins if two approvals for same user in one batch)
        Map<Id, Member__c> userIdToApprovedMember = new Map<Id, Member__c>();

        for (Member__c member : approvedMembers) {
            userIds.add(member.User__c);
            teamIds.add(member.Teams__c);
            userIdToApprovedMember.put(member.User__c, member);
        }

        // Step 1: Find each user's primary Role__c and its Community_Identity__c
        // Map: userId -> primary Role__c
        Map<Id, Role__c> userIdToPrimaryRole = new Map<Id, Role__c>();

        for (Role__c role : [
            SELECT Id, User__c, Community_Identity__c, isPrimary__c
            FROM Role__c
            WHERE User__c IN :userIds
              AND isPrimary__c = true
              AND Community_Identity__c != null
        ]) {
            userIdToPrimaryRole.put(role.User__c, role);
        }

        // Step 2: For each user, determine which junction object to query
        // Group users by their Community_Identity__c value to batch SOQL per object
        // Map: junction object API name -> Set of Teams__c Ids to query
        Map<String, Set<Id>> objectApiToTeamIds = new Map<String, Set<Id>>();

        // Map: userId -> junction object API name (so we know which object to look up per user)
        Map<Id, String> userIdToJunctionObjectApi = new Map<Id, String>();

        for (Id userId : userIdToApprovedMember.keySet()) {
            Role__c primaryRole = userIdToPrimaryRole.get(userId);
            if (primaryRole == null) {
                continue;
            }

            String communityIdentity = primaryRole.Community_Identity__c;
            String junctionObjectApi = COMMUNITY_TO_OBJECT_API.get(communityIdentity);
            if (junctionObjectApi == null) {
                continue;
            }

            userIdToJunctionObjectApi.put(userId, junctionObjectApi);

            if (!objectApiToTeamIds.containsKey(junctionObjectApi)) {
                objectApiToTeamIds.put(junctionObjectApi, new Set<Id>());
            }
            objectApiToTeamIds.get(junctionObjectApi).add(
                userIdToApprovedMember.get(userId).Teams__c
            );
        }

        // Step 3: Query each relevant junction object to get Account__c per Teams__c
        // Map: junctionObjectApi -> (Teams__c Id -> Account__c Id)
        Map<String, Map<Id, Id>> objectApiToTeamIdToAccount = new Map<String, Map<Id, Id>>();

        for (String junctionObjectApi : objectApiToTeamIds.keySet()) {
            Set<Id> teamIdsForObject = objectApiToTeamIds.get(junctionObjectApi);
            Map<Id, Id> teamIdToAccountId = new Map<Id, Id>();

            // Dynamic SOQL — object name and fields are controlled entirely by our
            // internal constant map, never from user input
            String query = 'SELECT Id, Teams__c, Account__c '
                         + 'FROM ' + junctionObjectApi + ' '
                         + 'WHERE Teams__c IN : teamIdsForObject'
                         + ' AND Account__c != null';

            for (SObject record : Database.query(query)) {
                Id teamId     = (Id) record.get('Teams__c');
                Id accountId  = (Id) record.get('Account__c');
                // One junction record per team — if multiple exist, last one wins
                teamIdToAccountId.put(teamId, accountId);
            }

            objectApiToTeamIdToAccount.put(junctionObjectApi, teamIdToAccountId);
        }

        // Step 4: Query all Member__c records for these users (to toggle isCurrentMember__c)
        // Map: userId -> List of all their Member__c records
        Map<Id, List<Member__c>> userIdToAllMembers = new Map<Id, List<Member__c>>();

        for (Member__c member : [
            SELECT Id, User__c, Teams__c, isCurrentMember__c
            FROM Member__c
            WHERE User__c IN :userIds
        ]) {
            if (!userIdToAllMembers.containsKey(member.User__c)) {
                userIdToAllMembers.put(member.User__c, new List<Member__c>());
            }
            userIdToAllMembers.get(member.User__c).add(member);
        }

        // Step 5: Query User_Basic__c for these users
        Map<Id, User_Basic__c> userIdToUserBasic = new Map<Id, User_Basic__c>();

        for (User_Basic__c ub : [
            SELECT Id, User__c, Account__c
            FROM User_Basic__c
            WHERE User__c IN :userIds
        ]) {
            userIdToUserBasic.put(ub.User__c, ub);
        }

        // Step 6: Build update lists
        List<Member__c>    membersToUpdate    = new List<Member__c>();
        List<User_Basic__c> userBasicsToUpdate = new List<User_Basic__c>();

        for (Id userId : userIdToApprovedMember.keySet()) {
            Member__c approvedMember  = userIdToApprovedMember.get(userId);
            String junctionObjectApi  = userIdToJunctionObjectApi.get(userId);

            // Toggle isCurrentMember__c across all Member__c records for this user
            List<Member__c> allUserMembers = userIdToAllMembers.get(userId);
            if (allUserMembers != null) {
                for (Member__c m : allUserMembers) {
                    if (m.Id == approvedMember.Id) {
                        // Newly approved — ensure checked
                        if (!m.isCurrentMember__c) {
                            membersToUpdate.add(new Member__c(
                                Id                 = m.Id,
                                isCurrentMember__c = true
                            ));
                        }
                    } else {
                        // All other Member__c records for this user — uncheck
                        if (m.isCurrentMember__c) {
                            membersToUpdate.add(new Member__c(
                                Id                 = m.Id,
                                isCurrentMember__c = false
                            ));
                        }
                    }
                }
            }

            // Resolve Account from the junction object via Teams__c
            if (junctionObjectApi == null) {
                continue;
            }

            Map<Id, Id> teamIdToAccountId = objectApiToTeamIdToAccount.get(junctionObjectApi);
            if (teamIdToAccountId == null) {
                continue;
            }

            Id newAccountId = teamIdToAccountId.get(approvedMember.Teams__c);
            if (newAccountId == null) {
                continue;
            }

            User_Basic__c ub = userIdToUserBasic.get(userId);
            if (ub != null && ub.Account__c != newAccountId) {
                userBasicsToUpdate.add(new User_Basic__c(
                    Id        = ub.Id,
                    Account__c = newAccountId,
                    Designation__c = userIdToApprovedMember.get(userId).memberType__c,
                    Currently_working_here__c = false,
                    Workplace_Location__CountryCode__s = null,
                    Workplace_Location__StateCode__s = null,
                    Workplace_Location__City__s = null,
                    Workplace_Location__PostalCode__s = null,
                    Workplace_Location__Street__s = null,
                    StartDate__c = null,
                    EndDate__c  = null,
                    Job_Decription__c = null,
                    Working_Type__c = null
                ));
            }
        }

        // Step 7: DML — separate calls to avoid mixed-object DML issues
        if (!userBasicsToUpdate.isEmpty()) {
            update userBasicsToUpdate;
        }
        if (!membersToUpdate.isEmpty()) {
            update membersToUpdate;
        }

    }
}