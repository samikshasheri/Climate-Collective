public without sharing class ActivePartnersController {
    

    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getActivePartners(Id userId, Integer limitSize, Integer offsetSize) {
        
        try {
            if (userId == null) {
                return new ResponseWrapper(null, false, 'Invalid Organization');
            }
            
            List<Account> accounts = [
                SELECT Id
                FROM Account
                WHERE User__c = :userId
                LIMIT 1
            ];
            
            if (accounts.isEmpty()) {
                return new ResponseWrapper(null, false, 'Organization not found');
            }
            
            Boolean isSelf = MosambiUtility.isSelf(userId);
            
            List<Active_Partners__c> partners = [
                SELECT Id, Name, Logo__c
                FROM Active_Partners__c
                WHERE Account__c = :accounts[0].Id
                ORDER BY CreatedDate DESC
                LIMIT :limitSize
                OFFSET :offsetSize
                ];
            
            List<GetActivePartnerWrapper> activePartners = new List<GetActivePartnerWrapper>();
            
            for (Active_Partners__c partner : partners) {
                activePartners.add(new GetActivePartnerWrapper(partner, isSelf));
            }
            
            return new ResponseWrapper(activePartners, true, '');
            
        }catch (Exception e) {
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
    
    

    @AuraEnabled
    public static ResponseWrapper createPartner(
        Id userId,
    String name,
    FileWrapper logo
    ) {
        
        try {
            if (userId == null || String.isBlank(name)) {
                return new ResponseWrapper(null, false, 'Required fields missing');
            }
            
            Boolean isSelf = MosambiUtility.isSelf(userId);
            if (!isSelf) {
                return new ResponseWrapper(null, false, 'Your are not authorized to perfomr these operation');
            }
            
            List<Account> accounts = [
                SELECT Id
                FROM Account
                WHERE User__c = :userId
                LIMIT 1
            ];
            
            if (accounts.isEmpty()) {
                return new ResponseWrapper(null, false, 'Organization not found');
            }
            
            Active_Partners__c partner = new Active_Partners__c(
                Name = name,
            Account__c = accounts[0].Id
                );
            
            partner.Logo__c = uploadFinancialsFiles(logo);
            
            insert partner;
            
            return new ResponseWrapper(new GetActivePartnerWrapper(partner, isSelf), true, '');
            
        }catch (Exception e) {
            IntegrationLogs.logIntegration('ActivePartnersController.createPartner', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
    
    
    
    @AuraEnabled
    public static ResponseWrapper updatePartner(
        Id userId,
    Id partnerId,
    String name,
    FileWrapper logo
    ) {
        
        try {
            if (partnerId == null) {
                return new ResponseWrapper(null, false, 'Partner Id required');
            }
            
            Boolean isSelf = MosambiUtility.isSelf(userId);
            if (!isSelf) {
                return new ResponseWrapper(null, false, 'Your are not authorized to perfomr these operation');
            }
            
            Active_Partners__c partner = [
                SELECT Id, Name, Logo__c
                FROM Active_Partners__c
                WHERE Id = :partnerId
                LIMIT 1
            ];
            
            if (!String.isBlank(name)) {
                partner.Name = name;
            }
            
            if (logo != null && !String.isBlank(logo.fileName) && !String.isBlank(logo.contentVersionId)) {
                partner.Logo__c = uploadFinancialsFiles(logo);
            }
            
            update partner;
            
            return new ResponseWrapper(new GetActivePartnerWrapper(partner, isSelf), true, '');
            
        }catch (Exception e) {
            IntegrationLogs.logIntegration('ActivePartnersController.updatePartner', e.getMessage());
            return new ResponseWrapper(null, false, 'Internal Server error');
        }
    }
    
    private static String uploadFinancialsFiles(FileWrapper file) {
        if(file.contentVersionId == null && String.isBlank(file.contentVersionId) && String.isBlank(file.fileName)) {
            return null;
        }
        FileUploadController.UploadResult result = FileUploadController.generatePublicURL(file.contentVersionId);
        return result.contentDownloadUrl;
    }
    
    
   
    public class GetActivePartnerWrapper {
        
        @AuraEnabled public Id id {get; set;}
        @AuraEnabled public String name {get; set;}
        @AuraEnabled public String logo {get; set;}
        @AuraEnabled public Boolean isSelf {get; set;}
        
        public GetActivePartnerWrapper(
            Active_Partners__c partner,
        Boolean isSelf
        ) {
            this.id = partner.Id;
            this.name = partner.Name;
            this.logo = partner.Logo__c;
            this.isSelf = isSelf;
        }
    }
    public class FileWrapper {
        @AuraEnabled public String fileName { get; set; }
        @AuraEnabled public String contentVersionId { get; set; }
        
        public FileWrapper() {}
        
        public FileWrapper(String fileName, String contentVersionId) {
            this.fileName = fileName;
            this.contentVersionId = String.isNotBlank(contentVersionId) ? contentVersionId : null;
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