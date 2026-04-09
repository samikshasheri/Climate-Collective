trigger LeadTrigger on Lead (after insert) {
    // ── PREVENT DOUBLE FIRING ─────────────────────────────
    // Uses hasAlreadyRun from CCFLeadNotificationHandler
    // which already has this variable defined
    if (CCFLeadNotificationHandler.hasAlreadyRun) {         //TRIGGER SKIPPED — already ran in this transaction
        return;
    }
    CCFLeadNotificationHandler.hasAlreadyRun = true;
    // ─────────────────────────────────────────────────────
    List<Id> eligibleLeadIds = new List<Id>();
    for (Lead ld : Trigger.new) {
        if (ld.LeadSource == 'Service Provider') {
            eligibleLeadIds.add(ld.Id);
        }
    }
    if (!eligibleLeadIds.isEmpty()) {
        CCFLeadNotificationHandler.sendInterestNotifications(eligibleLeadIds);
    }
}