@IsTest
public class IntegrationLogsTest {

    @IsTest
    static void testLogIntegration_success() {
        Test.startTest();
        IntegrationLogs.logIntegration(
            'RoleController.getRole',
            'Test error message'
        );
        Test.stopTest();

        Integration_Log__c log = [
            SELECT Integration_Name__c, Error_Message__c, Timestamp__c
            FROM Integration_Log__c
            WHERE Integration_Name__c = 'RoleController.getRole'
            LIMIT 1
        ];

        System.assertEquals(
            'RoleController.getRole',
            log.Integration_Name__c,
            'Integration name should be stored correctly'
        );
        System.assertEquals(
            'Test error message',
            log.Error_Message__c,
            'Error message should be stored correctly'
        );
        System.assertNotEquals(
            null,
            log.Timestamp__c,
            'Timestamp should be populated'
        );
    }
}