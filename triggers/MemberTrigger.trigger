trigger MemberTrigger on Member__c (after update) {
    
    if(Trigger.isAfter && Trigger.isUpdate) {
     MemberTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);   
    }
}