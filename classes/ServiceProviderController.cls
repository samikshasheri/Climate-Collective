public without sharing class ServiceProviderController {

    @AuraEnabled(cacheable=true)
	public static List<ServiceProviderWrapper> getAllProviders() {

    Id currentUserAccountId = null;
    if (UserInfo.getUserType() != 'Guest') {
        User currentUser = [
            SELECT AccountId
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
        currentUserAccountId = currentUser.AccountId;
    }

    List<Account> providers = [
        SELECT Id,
               Name,
               Service_Offering__c,
               Average_Project_fee__c,
               Description,
               Customer_Rating__c,
               CurrencyIsoCode,
               Average_Project_Period__c,
               BillingAddress,
               Fee_Structure__c,
               RecordType.Name,
               Organization_Cover_Pic__c,
               Industry_Focus__c,
               IsMosambiOrg__c
        FROM Account
        WHERE RecordType.Name = 'Service Providers'
          AND IsMosambiOrg__c = true
          AND Id != :currentUserAccountId   
        ORDER BY Name
    ];


        if (providers.isEmpty()) {
            return new List<ServiceProviderWrapper>();
        }

        Set<Id> providerIds = new Set<Id>();
        for (Account sp : providers) {
            providerIds.add(sp.Id);
        }

        Map<Id, String> serviceToImageUrl = new Map<Id, String>();
        for (ContentDocumentLink cdl : [
            SELECT LinkedEntityId, ContentDocument.Id
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :providerIds
            ORDER BY ContentDocument.CreatedDate DESC
        ]) {
            if (!serviceToImageUrl.containsKey(cdl.LinkedEntityId)) {
                serviceToImageUrl.put(
                    cdl.LinkedEntityId,
                    '/sfsites/c/file-asset/' + cdl.ContentDocument.Id + '?v=1'
                );
            }
        }

        List<ServiceProviderWrapper> result = new List<ServiceProviderWrapper>();

        for (Account sp : providers) {
            String location = buildLocation(sp.BillingAddress);

            result.add(
                new ServiceProviderWrapper(
                    sp.Id,
                    sp.Name,
                    sp.Service_Offering__c,
                    serviceToImageUrl.get(sp.Id),
                    sp.Description,
                    sp.IsMosambiOrg__c,
                    sp.RecordType.Name,
                    sp.Customer_Rating__c,
                    sp.Average_Project_fee__c,
                    sp.Average_Project_Period__c,
                    location,
                    sp.Industry_Focus__c,
                    sp.Organization_Cover_Pic__c,
                    sp.Fee_Structure__c,
                    sp.CurrencyIsoCode
                )
            );
        }

        return result;
    }
	@AuraEnabled(cacheable=true)
	public static List<String> getAllFeeStructures() {
    List<String> feeValues = new List<String>();

    Schema.DescribeFieldResult fieldDescribe = Account.Fee_Structure__c.getDescribe();
    List<Schema.PicklistEntry> picklistValues = fieldDescribe.getPicklistValues();

    for (Schema.PicklistEntry entry : picklistValues) {
        if (entry.isActive()) {
            feeValues.add(entry.getValue()); // or entry.getLabel() if UI needs label
        }
    }

    return feeValues;
}

    @AuraEnabled(cacheable=true)
    public static String getRedirectUrl(Id serviceProviderId) {
        String SITE_NAME = 'Mosambi';

        Account sp = [
            SELECT Name, User__c
            FROM Account
            WHERE Id = :serviceProviderId
            LIMIT 1
        ];

        if (sp.User__c == null) {
            throw new AuraHandledException('This service provider does not have a profile yet.');
        }

        Site site = [
            SELECT Id
            FROM Site
            WHERE Name = :SITE_NAME
            LIMIT 1
        ];

        SiteDetail siteDetail = [
            SELECT SecureUrl
            FROM SiteDetail
            WHERE DurableId = :site.Id
            LIMIT 1
        ];

        return siteDetail.SecureUrl + '/s/profile/' + sp.User__c;
    }

    private static String buildLocation(Address addr) {
        if (addr == null) return '';

        List<String> parts = new List<String>();
        if (!String.isBlank(addr.getCity()))    parts.add(addr.getCity());
        if (!String.isBlank(addr.getCountry())) parts.add(addr.getCountry());
        return String.join(parts, ', ');
    }

    private static String buildLocation(String city, String country) {
        List<String> parts = new List<String>();
        if (!String.isBlank(city))    parts.add(city);
        if (!String.isBlank(country)) parts.add(country);
        return String.join(parts, ', ');
    }

    public class ServiceProviderWrapper {
        @AuraEnabled public Id      id;
        @AuraEnabled public String  name;
        @AuraEnabled public String  serviceOffering;
        @AuraEnabled public String  imageUrl;
        @AuraEnabled public Boolean isMosambiOrg;
        @AuraEnabled public String  coverphoto;
        @AuraEnabled public String  description;
        @AuraEnabled public String  recordTypeName;
        @AuraEnabled public Decimal customerRating;
        @AuraEnabled public String fee;
        @AuraEnabled public String  averageProjectPeriod;
        @AuraEnabled public String  operatingRegion;
        @AuraEnabled public String  currencyIsoCode;
        @AuraEnabled public String  industryFocus;
        @AuraEnabled public String  feeStructure;

        public ServiceProviderWrapper(
            Id      id,
            String  name,
            String  serviceOffering,
            String  imageUrl,
            String  description,
            Boolean isMosambiOrg,
            String  recordTypeName,
            Decimal customerRating,
            String fee,
            String  averageProjectPeriod,
            String  operatingRegion,
            String  industryFocus,
            String  coverphoto,
            String  feeStructure,
            String  currencyIsoCode
        ) {
            this.id                  = id;
            this.name                = name;
            this.serviceOffering     = serviceOffering;
            this.imageUrl            = imageUrl;
            this.coverphoto          = coverphoto;
            this.description         = description;
            this.isMosambiOrg        = isMosambiOrg;
            this.recordTypeName      = recordTypeName;
            this.customerRating      = customerRating;
            this.fee                 = fee;
            this.averageProjectPeriod = averageProjectPeriod;
            this.operatingRegion     = operatingRegion;
            this.industryFocus       = industryFocus;
            this.feeStructure        = feeStructure;
            this.currencyIsoCode     = currencyIsoCode;
        }
    }

    @AuraEnabled
    public static Id submitInterest(
        Id     accountId,
        String message,
        String firstName,
        String lastName,
        String email,
        String phone,
        String company
    ) {
        try {
            String fn = firstName;
            String ln = lastName;
            String em = email;
            String ph = phone;
            String co = company;

            if (UserInfo.getUserType() != 'Guest') {
                User u = [
                    SELECT ContactId, AccountId, Email
                    FROM User
                    WHERE Id = :UserInfo.getUserId()
                    LIMIT 1
                ];

                if (String.isBlank(em)) em = u.Email;

                if (u.ContactId != null) {
                    Contact c = [
                        SELECT FirstName, LastName, Phone
                        FROM Contact
                        WHERE Id = :u.ContactId
                        LIMIT 1
                    ];
                    if (String.isBlank(fn)) fn = c.FirstName;
                    if (String.isBlank(ln)) ln = c.LastName;
                    if (String.isBlank(ph)) ph = c.Phone;
                }

                if (u.AccountId != null && String.isBlank(co)) {
                    Account a = [
                        SELECT Name
                        FROM Account
                        WHERE Id = :u.AccountId
                        LIMIT 1
                    ];
                    co = a.Name;
                }
            }

            if (String.isBlank(fn)) fn = '';
            if (String.isBlank(em)) em = 'unknown@example.com';
            if (String.isBlank(ln)) ln = 'Unknown';
            if (String.isBlank(co)) co = 'Individual';
            
            Group leadAssignQueue = [SELECT Id FROM Group WHERE Type ='Queue' AND Name ='Mosambi Lead Queue' LIMIT 1];
            Lead l = new Lead(
                FirstName   = fn,
                LastName    = ln,
                Company     = co,
                Email       = em,
                Phone       = ph,
                LeadSource  = 'Service Provider',
                Status      = 'New',
                Description = message,
                OwnerId = leadAssignQueue.Id,
                Account__c  = accountId   
            );

            insert l;

            return l.Id;

        } catch (DmlException e) {
            throw new AuraHandledException('Submission failed: ' + e.getDmlMessage(0));
        } catch (Exception e) {
            throw new AuraHandledException('Submission failed: ' + e.getMessage() + ' | ' + e.getStackTraceString());
        }
    }
}