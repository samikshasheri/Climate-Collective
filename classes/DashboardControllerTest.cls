@IsTest
private class DashboardControllerTest {

    @TestSetup
    static void setupData() {
        
        insert new Account(
            Name = 'Provider 1',
            Fee__c = 1000
        );
        
        insert new Site_Events__c(
            Name = 'Future Event',
            End_Date_and_Time__c = System.now().addDays(5)
        );
    }

  
    @IsTest
    static void testDashboardData_Success() {

        Test.startTest();
        Map<String, String> result =
            DashboardController.getDashboardData();
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.containsKey('activeMembers'));
        System.assertEquals(true, result.containsKey('gmv'));
        System.assertEquals(true, result.containsKey('knowledgeItems'));
        System.assertEquals(true, result.containsKey('upcomingEvents'));

        System.assertEquals(
            1000,
            Decimal.valueOf(result.get('gmv'))
        );
        System.assertEquals(
            1,
            Integer.valueOf(result.get('upcomingEvents'))
        );
    }

    @IsTest
    static void testDashboardData_Exceptions() {

        DashboardController.throwActiveMemberEx = true;
        DashboardController.throwGMVEx = true;
        DashboardController.throwKnowledgeEx = true;
        DashboardController.throwEventsEx = true;

        Test.startTest();
        Map<String, String> result =
            DashboardController.getDashboardData();
        Test.stopTest();

        System.assertEquals('0', result.get('activeMembers'));
        System.assertEquals('0', result.get('gmv'));
        System.assertEquals('0', result.get('knowledgeItems'));
        System.assertEquals('0', result.get('upcomingEvents'));

        DashboardController.throwActiveMemberEx = false;
        DashboardController.throwGMVEx = false;
        DashboardController.throwKnowledgeEx = false;
        DashboardController.throwEventsEx = false;
    }
}