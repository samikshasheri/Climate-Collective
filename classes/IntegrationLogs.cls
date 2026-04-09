public class IntegrationLogs {
  
    public static void logIntegration(
        String integrationName,
        String errorMessage
    ) {
        try {
            Integration_Log__c log = new Integration_Log__c();
            log.Integration_Name__c = integrationName;
            log.Error_Message__c = errorMessage;
            log.Timestamp__c = System.now();
            insert log;
        } catch (Exception ex) {
        }
    }
}