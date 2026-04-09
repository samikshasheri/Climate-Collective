public with sharing class ClimateFooterController {

    @TestVisible private static Boolean throwTestException = false;

    public class FooterLinksWrapper {
        @AuraEnabled public String email;
        @AuraEnabled public String instagram;
        @AuraEnabled public String linkedin;
        @AuraEnabled public String address;

        public FooterLinksWrapper(
            String email,
            String instagram,
            String linkedin,
            String address
        ) {
            this.email = email;
            this.instagram = instagram;
            this.linkedin = linkedin;
            this.address = address;
        }
    }

    public class SupportCaseWrapper {
        @AuraEnabled public String supportEmail;
        @AuraEnabled public String phoneNumber;

        public SupportCaseWrapper(String supportEmail, String phoneNumber) {
            this.supportEmail = supportEmail;
            this.phoneNumber = phoneNumber;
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
    public static ResponseWrapper getFooterSettings() {
        try {
            if (Test.isRunningTest() && throwTestException) {
                throw new AuraHandledException('Forced test exception');
            }

            Communication_Links__mdt footerConfig = Communication_Links__mdt.getInstance('CCF_FooterLinks');

            if (footerConfig == null) {
                return new ResponseWrapper(null, false, 'Footer links configuration not found');
            }

            FooterLinksWrapper footerData = new FooterLinksWrapper(
                footerConfig.Email__c,
                footerConfig.Instagram__c,
                footerConfig.LinkedIn__c,
                footerConfig.Address__c
            );

            return new ResponseWrapper(footerData, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ClimateFooterController.getFooterSettings',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }

    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getSupportCaseSettings() {
        try {
            if (Test.isRunningTest() && throwTestException) {
                throw new AuraHandledException('Forced test exception');
            }

            Communication_Links__mdt supportConfig = Communication_Links__mdt.getInstance('CCF_SupportCase');

            if (supportConfig == null) {
                return new ResponseWrapper(null, false, 'Support case configuration not found');
            }

            SupportCaseWrapper supportData = new SupportCaseWrapper(
                supportConfig.Support_Email__c,
                supportConfig.Phone_number__c
            );

            return new ResponseWrapper(supportData, true, '');
        } catch (Exception e) {
            IntegrationLogs.logIntegration(
                'ClimateFooterController.getSupportCaseSettings',
                e.getMessage() + e.getStackTraceString()
            );
            return new ResponseWrapper(null, false, 'Internal Server Error');
        }
    }
}