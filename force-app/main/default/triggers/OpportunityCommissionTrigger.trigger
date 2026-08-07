trigger OpportunityCommissionTrigger on Opportunity(
  before insert,
  before update
) {
  OpportunityCommissionTriggerHandler handler = new OpportunityCommissionTriggerHandler();

  if (Trigger.isBefore && Trigger.isInsert) {
    handler.beforeInsert(Trigger.new);
  }

  if (Trigger.isBefore && Trigger.isUpdate) {
    handler.beforeUpdate(Trigger.new, Trigger.oldMap);
  }
}
