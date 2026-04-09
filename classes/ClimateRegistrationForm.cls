public without sharing class ClimateRegistrationForm {
    
    private static String sanitize(String input) {
        if (String.isBlank(input)) return input;
        return input.replaceAll('[<>\"\'%;()]', '');
    }
    
    private static void validateName(String name, String fieldLabel) {
        if (!Pattern.matches('^[A-Za-z ]+$', name)) {
            throw new AuraHandledException(
                fieldLabel + ' can contain only alphabets and spaces'
            );
        }
    }
    
    private static void validateStreet(String street) {
        if (!Pattern.matches('^[A-Za-z0-9 ,./-]+$', street)) {
            throw new AuraHandledException('Street contains invalid characters');
        }
    }
    
    private static void validateCity(String city) {
        if (!Pattern.matches('^[A-Za-z .-]+$', city)) {
            throw new AuraHandledException('City contains invalid characters');
        }
    }
    
    private static void validatePostalCode(String code) {
        if (String.isBlank(code)) return;
        if (!Pattern.matches('^[A-Za-z0-9 -]{3,12}$', code)) {
            throw new AuraHandledException('Invalid postal code format');
        }
    }
    
    private static Id getAccountRecordTypeId(String communityIdentity) {
        if (String.isBlank(communityIdentity)) return null;
        
        Map<String, Schema.RecordTypeInfo> rtMap =
            Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName();
        
        Map<String, String> identityToRT = new Map<String, String>{
            'Startup'           => 'Startup',
                'Foundation'        => 'Foundation',
                'Investor'          => 'Investor',
                'Government Agency' => 'Government_Agency',
                'Corporate'         => 'Corporate',
                'Service Providers' => 'Service_Providers',
                'ESO'               => 'ESO'
                };
                    
                    String devName = identityToRT.get(communityIdentity);
        return devName != null && rtMap.containsKey(devName)
            ? rtMap.get(devName).getRecordTypeId()
            : null;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAllTimeZones() {
        List<Map<String, String>> timeZones = new List<Map<String, String>>();
        
        for (Schema.PicklistEntry ple :
             User.TimeZoneSidKey.getDescribe().getPicklistValues()
            ) {
                timeZones.add(new Map<String, String>{
                    'label' => ple.getLabel(),
                        'value' => ple.getValue()
                        });
            }
        return timeZones;
    }
    
    @AuraEnabled
    public static String createAccountAndContact(
        String accountName,
        String firstName,
        String lastName,
        String email,
        String communityIdentity,
        String associatedContact,
        String phone,
        List<String> domain3Values,
        String otherDomainValue,
        String mailingCountry,
        String mailingState,
        String mailingStreet,
        String mailingCity,
        String mailingPostalCode,
        String timeZoneSidKey
    ) {
        try {
            
            Boolean isIndividual = (accountName == 'Individual Account');
            
            
            
            
            if (isIndividual) {
                firstName = sanitize(firstName);
                validateName(firstName, 'First Name');
            }
            
            lastName = sanitize(lastName);
            validateName(lastName, 'Last Name');
            
            mailingStreet     = sanitize(mailingStreet);
            mailingCity       = sanitize(mailingCity);
            mailingPostalCode = sanitize(mailingPostalCode);
            phone             = sanitize(phone);
            
            validateStreet(mailingStreet);
            validateCity(mailingCity);
            validatePostalCode(mailingPostalCode);
            
            if (String.isNotBlank(otherDomainValue)) {
                otherDomainValue = sanitize(otherDomainValue);
            }
            
            String domain3Joined = null;
            String domain3ForAccount = null;   // ← ADD THIS
            String sanitizedOtherDomain = null;

if (domain3Values != null && !domain3Values.isEmpty()) {
domain3Joined = String.join(domain3Values, ';');

// ← ADD THIS BLOCK: filter "Other" out for Account's restricted picklist
List<String> filteredForAccount = new List<String>();
for (String d : domain3Values) {
if (d != null && d != 'Other') {
filteredForAccount.add(d);
}
}
if (!filteredForAccount.isEmpty()) {
domain3ForAccount = String.join(filteredForAccount, ';');
}
}
            
            /*if (domain3Values != null && !domain3Values.isEmpty()) {
                domain3Joined = String.join(domain3Values, ';');
            }*/

            
            
            if (domain3Values != null &&
                domain3Values.contains('Other') &&
                String.isNotBlank(otherDomainValue)
               ) {
                   sanitizedOtherDomain = otherDomainValue.trim();
               }
            
            
            if (![SELECT Id FROM User WHERE Email = :email LIMIT 1].isEmpty()) {
                return 'ALREADY_REGISTERED';
            }
            
            if (!isIndividual) {
                if (![SELECT Id FROM Account WHERE Name = :accountName LIMIT 1].isEmpty()) {
                    return 'ORG_ALREADY_EXISTS';
                }
            }
            
            String ciNormalized =
                String.isBlank(communityIdentity)
                ? ''
                : communityIdentity.trim().toLowerCase();
            
            Boolean categoryIsInvestor = (ciNormalized == 'investor');
            
            User ownerUser = [
                SELECT Id,Name FROM User
                WHERE Profile.Name = 'System Administrator'
                AND UserRoleId != null AND isActive = true
                LIMIT 1
            ];
            
            Account acc;
            if (isIndividual) {
                acc = [Select id,name from Account Where Name = 'Individual Account' limit 1];
            } else {
                acc = new Account(
                    Name = accountName,
                    RecordTypeId = getAccountRecordTypeId(communityIdentity),
                    OwnerId = ownerUser.Id,
                    IsMosambiOrg__c = true,
                    BillingCity = mailingCity,
                    BillingCountryCode = mailingCountry,
                    BillingStreet = mailingStreet,
                    BillingPostalCode= mailingPostalCode,
                    BillingStateCode = mailingState,
                    Company_Email_ID__c = email,
                    Domain_3__c = domain3ForAccount,
                    //Domain_3__c = domain3Joined,
                    Other_Domain__c = sanitizedOtherDomain
                );
                insert acc;
            }
            
            
            Contact contact = new Contact(
                FirstName = firstName,
                LastName  = lastName,
                Email     = email,
                Phone     = phone,
                AccountId = acc.Id,
                Community_Identity__c = communityIdentity,
                Associated_Contact__c = associatedContact,
                MailingCountryCode = mailingCountry,
                MailingStateCode   = mailingState,
                MailingStreet      = mailingStreet,
                MailingCity        = mailingCity,
                MailingPostalCode  = mailingPostalCode,
                Approval_Status__c =
                communityIdentity != null &&
                communityIdentity.toLowerCase() == 'investor'
                ? 'Requested'
                : 'Approved'
            );
            insert contact;
            
            Profile profile = [
                SELECT Id FROM Profile
                WHERE Name = 'Customer User Login Plus'
                LIMIT 1
            ];
            
            User newUser = new User(
                FirstName = firstName,
                LastName  = lastName,
                Email     = email,
                Username  = email,
                Alias     = lastName.left(2),
                Phone     = phone,
                Street    = mailingStreet,
                City      = mailingCity,
                PostalCode = mailingPostalCode,
                StateCode  = mailingState,
                CountryCode = mailingCountry,
                TimeZoneSidKey = timeZoneSidKey,
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = profile.Id,
                ContactId = contact.Id,

                IsActive = true
            );
            if(!isIndividual){
                newUser.isOrganization__c = true;
            }
            insert newUser;
            acc.User__c = newUser.Id;
            update acc;
            String domainForDomainC = null;
            
            if (domain3Values != null && !domain3Values.isEmpty()) {
                List<String> cleaned = new List<String>();
                for (String d : domain3Values) {
                    if (d != null && d != 'Other') {
                        cleaned.add(d);
                    }
                }
                if (!cleaned.isEmpty()) {
                    domainForDomainC = String.join(cleaned, ';');
                }
            }
            
            
            Role__c role;
            if (domain3Joined != null) {
                role = new Role__c(
                    Contact__c              = contact.Id,
                    Domain_3__c             = domain3Joined,
                    Specify_Other_Domain__c = sanitizedOtherDomain,
                    User__c                 = newUser.Id,
                    Community_Identity__c   = communityIdentity,
                    Associated_Contact__c   = associatedContact,
                    IsPrimary__c            = true
                );
                insert role;
            }
            
            if (isIndividual) {
                User_Basic__c ub = new User_Basic__c(
                    Name       = newUser.FirstName + ' ' + newUser.LastName,
                    Account__c = acc.Id,
                    User__c    = newUser.Id,
                    Domain__c  = domainForDomainC,
                    Contact__c = contact.Id
                );
                insert ub;
            }
            
            if(!isIndividual) {
                Account Acc1 = [SELECT Id, RecordType.Name FROM Account WHERE Id = :acc.Id];
                Teams__c team = LinkOrganizationController.createTeamsRecord(acc, Acc1.RecordType.Name);
                insert team;
                LinkOrganizationController.ResponseWrapper wrap = LinkOrganizationController.createRoleJunctionRecord(acc, role.Id, Acc1.RecordType.Name, team.Id);
                Id recordId = (Id) wrap.data;
            }
            
            if (!categoryIsInvestor) {
                UserPermissionService.assignPermissionSetAsync(newUser.Id);
            }else {
                UserPermissionService.assignPermissionSetAsyncInvestor(newUser.Id);
            }
            
            return communityIdentity != null &&
                communityIdentity.toLowerCase() == 'investor'
                ? 'NEED_TO_BE_APPROVED'
                : 'USER_ENABLED';
            
        } catch (DmlException dmle) {
            
            String msg = dmle.getMessage();
            
            if(msg != null && msg.contains('DUPLICATES_DETECTED')){
                throw new AuraHandledException(
                    'Organization already registered. Please log in.'
                );
            }
            

            
            throw new AuraHandledException('Registration failed.'+ msg);
        }
        catch (Exception ex) {
            throw new AuraHandledException('Registration failed.'+ ex.getMessage());
        }
        
    }
}