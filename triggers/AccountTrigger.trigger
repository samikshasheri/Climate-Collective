trigger AccountTrigger on Account (before insert, before update) {
    List<Account> recordsToProcess = new List<Account>();

    if (Trigger.isInsert && Trigger.isBefore) {
        for (Account a : Trigger.new) {
            if (!String.isBlank(a.Domain_3__c)) {
                recordsToProcess.add(a);
            }
        }
    }

    if (Trigger.isUpdate && Trigger.isBefore) {
        for (Integer i = 0; i < Trigger.new.size(); i++) {
            Account newRec = Trigger.new[i];
            Account oldRec = Trigger.old[i];

            if (newRec.Domain_3__c != oldRec.Domain_3__c) {
                if (!String.isBlank(newRec.Domain_3__c)) {
                    recordsToProcess.add(newRec);
                } else {
                    // Domain_3 cleared, clear Domain_1 & Domain_2 too
                    newRec.Domain_2__c = null;
                    newRec.Domain_1__c = null;
                }
            }
        }
    }

    if (!recordsToProcess.isEmpty()) {
        AccountDomainAutoFillHandler.populateDomains(recordsToProcess);
    }
}