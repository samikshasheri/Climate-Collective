public with sharing class DashboardController {

    
    @TestVisible private static Boolean throwActiveMemberEx = false;
    @TestVisible private static Boolean throwGMVEx = false;
    @TestVisible private static Boolean throwKnowledgeEx = false;
    @TestVisible private static Boolean throwEventsEx = false;

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getDashboardData() {
        Map<String, String> summaryData = new Map<String, String>();

        summaryData.put('activeMembers', String.valueOf(getActiveMembersCount()));
        summaryData.put('gmv', String.valueOf(getGMV()));
        summaryData.put('knowledgeItems', String.valueOf(getGuestGenericKnowledgeCount()));
        summaryData.put('upcomingEvents', String.valueOf(getUpcomingEventsCount()));

        return summaryData;
    }

    private static Integer getActiveMembersCount() {
        try {
            if (Test.isRunningTest() && throwActiveMemberEx) {
                throw new AuraHandledException('Forced exception');
            }

            return [
                SELECT COUNT()
                FROM User
                WHERE IsActive = true
                AND ( Profile.UserLicense.Name = 'Customer Community Plus' OR Profile.UserLicense.Name = 'Customer Community Plus Login')
            ];
    } catch (Exception e) {
        IntegrationLogs.logIntegration('DashboardController.getActiveMembersCount',
            e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
        return 0;

        
    }
    }

    private static Decimal getGMV() {
        try {
            if (Test.isRunningTest() && throwGMVEx) {
                throw new AuraHandledException('Forced exception');
            }

            AggregateResult result =
                [SELECT SUM(Fee__c) total FROM Account];

            return (Decimal) result.get('total') != null
                ? (Decimal) result.get('total')
                : 0;
        } catch (Exception e) {
            IntegrationLogs.logIntegration('DashboardController.getGMV',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return 0;
            
        }
    }

public static Integer getGuestGenericKnowledgeCount() {
    try {
        List<Knowledge__DataCategorySelection> selections = [
            SELECT
                ParentId,
                DataCategoryName,
                Parent.PublishStatus,
                Parent.IsVisibleInCsp,
                Parent.IsLatestVersion
            FROM Knowledge__DataCategorySelection
            WHERE Parent.PublishStatus = 'Online'
              AND Parent.IsVisibleInCsp = true
              AND Parent.IsLatestVersion = true
        ];

        Set<Id> genericKnowledgeArticleIds = new Set<Id>();

        for (Knowledge__DataCategorySelection sel : selections) {
            if (sel.DataCategoryName != null 
                && sel.DataCategoryName.equalsIgnoreCase('Generic')) {
                genericKnowledgeArticleIds.add(sel.ParentId);
            }
        }
        return genericKnowledgeArticleIds.size();

    } catch (Exception e) {
        IntegrationLogs.logIntegration('DashboardController.getGuestGenericKnowledgeCount',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return 0;
        
    }
}

    public static Integer getUpcomingEventsCount() {

        try {
            if (Test.isRunningTest() && throwEventsEx) {
                throw new AuraHandledException('Forced exception');
            }

            return [
                SELECT COUNT()
                FROM Site_Events__c
                WHERE End_Date_and_Time__c >= :Datetime.now()
            ];
        } catch (Exception e) {
            IntegrationLogs.logIntegration('DashboardController.getUpcomingEventsCount',
                e.getTypeName() + ' | Line ' + e.getLineNumber() + ' | ' + e.getMessage());
            return 0;
            
        }
    }
}