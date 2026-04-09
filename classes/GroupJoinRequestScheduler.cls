global class GroupJoinRequestScheduler implements Schedulable {

    global void execute(SchedulableContext sc) {

        Datetime sinceTime = System.now().addMinutes(-6);
        Id networkId=[SELECT Id FROM Network Where Name='Mosambi' LIMIT 1].Id;
        List<CollaborationGroup> crmCollaborationGroupList = [SELECT Id FROM CollaborationGroup  WHERE NetworkId=:networkId];
        Set<Id> collaborationGroupIdsSet = new Set<Id>();
        for(CollaborationGroup collabgroup : crmCollaborationGroupList){
            collaborationGroupIdsSet.add(collabgroup.Id);
        }

        List<CollaborationGroupMemberRequest> requests = [
            SELECT Id,CollaborationGroupId 
            FROM CollaborationGroupMemberRequest
            WHERE Status = 'Pending'
            AND CreatedDate >= :sinceTime
			AND CollaborationGroupId IN :collaborationGroupIdsSet
        ];

        for (CollaborationGroupMemberRequest r : requests) {
            GroupJoinRequestNotificationService.sendNotification(r.Id);
        }
    }
}