public class CCFLeadNotificationHandler {

    private static final String LEAD_TEMPLATE_DEVNAME  = 'Service_Provider_Notification_for_Lead';
    private static final String SP_TEMPLATE_DEVNAME    = 'Lead_Creation_Notification_to_Service_Provider';
    private static final String QUEUE_TEMPLATE_DEVNAME = 'Service_Provider_Interest';
    private static final String QUEUE_NAME             = 'Mosambi Lead Queue';
    public static Boolean hasAlreadyRun = false;

    public static void sendInterestNotifications(List<Id> leadIds) {
        try {
            // ── Step 1: Query Leads ───────────────────────────────────────
            List<Lead> leads = [
                SELECT  Id,
                        Name,
                        Email,
                        Phone,
                        Company,
                        Description,
                        LeadSource,
                        Account_Email__c,
                        Account__r.Id,
                        Account__r.Name,
                        Account__r.Company_Email_ID__c
                FROM    Lead
                WHERE   Id IN :leadIds
                AND     LeadSource = 'Service Provider'
            ];

            if (leads.isEmpty()) {
                System.debug('No eligible leads found.');
                return;
            }

            // ── Step 2: Fetch all 3 templates ─────────────────────────────
            Map<String, Id> templateMap = getTemplateIds(
                new List<String>{
                    LEAD_TEMPLATE_DEVNAME,
                    SP_TEMPLATE_DEVNAME,
                    QUEUE_TEMPLATE_DEVNAME
                }
            );

            Id leadTemplateId  = templateMap.get(LEAD_TEMPLATE_DEVNAME);
            Id spTemplateId    = templateMap.get(SP_TEMPLATE_DEVNAME);
            Id queueTemplateId = templateMap.get(QUEUE_TEMPLATE_DEVNAME);

            if (leadTemplateId == null || spTemplateId == null || queueTemplateId == null) {
                System.debug('ERROR: One or more templates missing!');
                System.debug('Lead: '  + leadTemplateId);
                System.debug('SP: '    + spTemplateId);
                System.debug('Queue: ' + queueTemplateId);
                return;
            }

            // ── Step 3: Get Queue members ──────────────────────────────────
            Map<Id, String> queueMemberMap = getQueueMemberEmails(QUEUE_NAME);
            System.debug('Queue members found: ' + queueMemberMap.size());

            // ── Step 4: Get OWA ────────────────────────────────────────────
            OrgWideEmailAddress owa = getOrgWideEmailAddress();

            if (owa == null) {
                System.debug('WARNING: No Org-Wide Email Address found. Emails will be sent from running user address.');
            } else {
                System.debug('Using OWA: ' + owa.Address + ' (' + owa.DisplayName + ')');
            }

            // ── Step 5: Build emails ───────────────────────────────────────
            List<Messaging.SingleEmailMessage> allEmails =
                new List<Messaging.SingleEmailMessage>();

            for (Lead ld : leads) {

                Set<String> sentEmails = new Set<String>();

                // ─────────────────────────────────────────────────────────
                // EMAIL 1 — End User (Lead)
                // ─────────────────────────────────────────────────────────
                if (String.isNotBlank(ld.Email) && isValidEmail(ld.Email)) {

                    Messaging.SingleEmailMessage leadEmail =
                        new Messaging.SingleEmailMessage();

                    leadEmail.setTemplateId(leadTemplateId);
                    leadEmail.setTargetObjectId(ld.Id);
                    leadEmail.setTreatTargetObjectAsRecipient(true);
                    leadEmail.setSaveAsActivity(false);
                    if (owa != null) leadEmail.setOrgWideEmailAddressId(owa.Id);

                    allEmails.add(leadEmail);
                    sentEmails.add(ld.Email.toLowerCase());
                    System.debug('EMAIL 1 queued — End User: ' + ld.Email);

                } else {
                    System.debug('SKIPPED EMAIL 1 — invalid/blank: ' + ld.Email);
                }

                // ─────────────────────────────────────────────────────────
                // EMAIL 2 — Service Provider
                // Falls back to Account Company Email if Account_Email__c is blank
                // ─────────────────────────────────────────────────────────
                String spEmailAddr = String.isNotBlank(ld.Account_Email__c)
                    ? ld.Account_Email__c
                    : (ld.Account__r != null ? ld.Account__r.Company_Email_ID__c : null);

                System.debug('SP Email resolved: [' + spEmailAddr + ']');

                if (String.isNotBlank(spEmailAddr)
                    && isValidEmail(spEmailAddr)
                    && !sentEmails.contains(spEmailAddr.toLowerCase())) {

                    Messaging.SingleEmailMessage spEmail =
                        new Messaging.SingleEmailMessage();

                    spEmail.setTemplateId(spTemplateId);
                    spEmail.setTargetObjectId(ld.Id);
                    // FIX: null guard on Account__r before calling setWhatId
                    if (ld.Account__r != null && ld.Account__r.Id != null) {
                        spEmail.setWhatId(ld.Account__r.Id);
                    }
                    spEmail.setToAddresses(new List<String>{ spEmailAddr });
                    spEmail.setTreatTargetObjectAsRecipient(false);
                    spEmail.setSaveAsActivity(false);
                    if (owa != null) spEmail.setOrgWideEmailAddressId(owa.Id);

                    allEmails.add(spEmail);
                    sentEmails.add(spEmailAddr.toLowerCase());
                    System.debug('EMAIL 2 queued — SP: ' + spEmailAddr);

                } else {
                    System.debug('SKIPPED EMAIL 2 — blank/invalid/duplicate: ' + spEmailAddr);
                }

                // ─────────────────────────────────────────────────────────
                // EMAIL 3 — Queue Members
                // FIX: Added isValidEmail check for each queue member email
                // ─────────────────────────────────────────────────────────
                if (queueMemberMap.isEmpty()) {
                    System.debug('WARNING: No queue members found!');
                }

                List<String> queueEmailAddresses = new List<String>();

                for (Id userId : queueMemberMap.keySet()) {
                    String memberEmail = queueMemberMap.get(userId);

                    if (String.isBlank(memberEmail)) {
                        System.debug('SKIPPED queue member — blank email for userId: ' + userId);
                        continue;
                    }
                    // FIX: validate queue member email (was missing before)
                    if (!isValidEmail(memberEmail)) {
                        System.debug('SKIPPED queue member — invalid email: ' + memberEmail);
                        continue;
                    }
                    if (sentEmails.contains(memberEmail.toLowerCase())) {
                        System.debug('SKIPPED duplicate — ' + memberEmail);
                        continue;
                    }

                    queueEmailAddresses.add(memberEmail);
                    sentEmails.add(memberEmail.toLowerCase());
                    System.debug('Queue member added: ' + memberEmail);
                }

                if (!queueEmailAddresses.isEmpty()) {

                    Messaging.SingleEmailMessage queueEmail =
                        new Messaging.SingleEmailMessage();

                    queueEmail.setTemplateId(queueTemplateId);
                    queueEmail.setTargetObjectId(ld.Id);
                    queueEmail.setToAddresses(queueEmailAddresses);
                    queueEmail.setTreatTargetObjectAsRecipient(false);
                    queueEmail.setSaveAsActivity(false);
                    if (owa != null) queueEmail.setOrgWideEmailAddressId(owa.Id);

                    allEmails.add(queueEmail);
                    System.debug('EMAIL 3 queued — ' + queueEmailAddresses.size() + ' queue members');

                } else {
                    System.debug('SKIPPED EMAIL 3 — no valid queue member emails');
                }

                System.debug('Total emails queued for Lead ' + ld.Id + ': ' + allEmails.size());
            }

            // ── Step 6: Send all emails ────────────────────────────────────
            if (!allEmails.isEmpty()) {

                List<Messaging.SendEmailResult> results =
                    Messaging.sendEmail(allEmails, false);

                Integer successCount = 0;
                Integer failCount    = 0;

                for (Messaging.SendEmailResult result : results) {
                    if (result.isSuccess()) {
                        successCount++;
                    } else {
                        failCount++;
                        for (Messaging.SendEmailError err : result.getErrors()) {
                            System.debug('FAILED: ' + err.getMessage()
                                       + ' | Code: ' + err.getStatusCode());
                        }
                    }
                }
                System.debug('SUCCESS: ' + successCount + ' | FAILED: ' + failCount);

            } else {
                System.debug('No emails to send.');
            }

        } catch (Exception ex) {
            System.debug('EXCEPTION: ' + ex.getMessage()
                       + ' | Line: '  + ex.getLineNumber()
                       + ' | Stack: ' + ex.getStackTraceString());
        }
    }


    private static Map<String, Id> getTemplateIds(List<String> developerNames) {
        Map<String, Id> result = new Map<String, Id>();
        for (EmailTemplate t : [
            SELECT Id, DeveloperName
            FROM   EmailTemplate
            WHERE  DeveloperName IN :developerNames
        ]) {
            result.put(t.DeveloperName, t.Id);
        }
        return result;
    }


    private static Map<Id, String> getQueueMemberEmails(String queueName) {
        Map<Id, String> userEmailMap = new Map<Id, String>();
        try {
            List<Group> queues = [
                SELECT Id FROM Group
                WHERE  Type = 'Queue'
                AND    Name = :queueName
                LIMIT  1
            ];
            if (queues.isEmpty()) {
                System.debug('Queue not found: ' + queueName);
                return userEmailMap;
            }

            Set<Id> userIds     = new Set<Id>();
            Set<Id> subGroupIds = new Set<Id>();

            for (GroupMember gm : [
                SELECT UserOrGroupId FROM GroupMember
                WHERE  GroupId = :queues[0].Id
            ]) {
                String prefix = String.valueOf(gm.UserOrGroupId).substring(0, 3);
                if (prefix == '005') {
                    userIds.add(gm.UserOrGroupId);
                } else {
                    subGroupIds.add(gm.UserOrGroupId);
                }
            }

            if (!subGroupIds.isEmpty()) {
                for (GroupMember ngm : [
                    SELECT UserOrGroupId FROM GroupMember
                    WHERE  GroupId IN :subGroupIds
                ]) {
                    if (String.valueOf(ngm.UserOrGroupId).substring(0, 3) == '005') {
                        userIds.add(ngm.UserOrGroupId);
                    }
                }
            }

            if (!userIds.isEmpty()) {
                for (User u : [
                    SELECT Id, Email, Name FROM User
                    WHERE  Id IN :userIds
                    AND    IsActive = true
                    AND    Email != null
                ]) {
                    userEmailMap.put(u.Id, u.Email);
                    System.debug('Queue member: ' + u.Name + ' | ' + u.Email);
                }
            }
        } catch (Exception ex) {
            System.debug('getQueueMemberEmails ERROR: ' + ex.getMessage());
        }
        return userEmailMap;
    }


    private static OrgWideEmailAddress getOrgWideEmailAddress() {
        List<OrgWideEmailAddress> owas = [
            SELECT Id, Address, DisplayName FROM OrgWideEmailAddress LIMIT 1
        ];
        return owas.isEmpty() ? null : owas[0];
    }


    // FIX: Simplified and more reliable email regex
    // Old regex was too restrictive — failed on subdomains > 4 chars
    // and had double-backslash issues
    private static Boolean isValidEmail(String email) {
        if (String.isBlank(email)) return false;
        String regex = '^[a-zA-Z0-9._%+\\-]+@[a-zA-Z0-9.\\-]+\\.[a-zA-Z]{2,}$';
        return Pattern.compile(regex).matcher(email.trim()).matches();
    }
}