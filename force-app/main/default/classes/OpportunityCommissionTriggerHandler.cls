/**
 * Handler for OpportunityCommissionTrigger. Identifies which Opportunities
 * in the current trigger batch need a commission calculation, in
 * Trigger.new order (spec FR-006), and delegates the actual calculation to
 * CommissionCalculationService. `with sharing` (CLAUDE.md default).
 */
public with sharing class OpportunityCommissionTriggerHandler {
  private final CommissionCalculationService calculationService = new CommissionCalculationService();

  public void beforeInsert(List<Opportunity> newOpportunities) {
    List<Opportunity> toCalculate = new List<Opportunity>();
    for (Opportunity opp : newOpportunities) {
      if (opp.IsWon) {
        // spec FR-006a: direct insert-as-Closed-Won is in scope, not an exception.
        toCalculate.add(opp);
      }
    }
    calculateSafely(toCalculate);
  }

  public void beforeUpdate(
    List<Opportunity> newOpportunities,
    Map<Id, Opportunity> oldOpportunitiesById
  ) {
    List<Opportunity> toCalculate = new List<Opportunity>();
    for (Opportunity opp : newOpportunities) {
      Opportunity oldOpp = oldOpportunitiesById.get(opp.Id);

      Boolean isNewTransitionToClosedWon = opp.IsWon && !oldOpp.IsWon;
      Boolean isAlreadyClosedWonAmountChanged =
        opp.IsWon &&
        oldOpp.IsWon &&
        opp.Amount != oldOpp.Amount;

      if (isNewTransitionToClosedWon || isAlreadyClosedWonAmountChanged) {
        // spec FR-007: anything else (unrelated field on an already-Closed-Won
        // record, or a record that isn't Closed Won at all) is left untouched.
        toCalculate.add(opp);
      }
    }
    calculateSafely(toCalculate);
  }

  private void calculateSafely(List<Opportunity> toCalculate) {
    if (toCalculate.isEmpty()) {
      return;
    }

    try {
      calculationService.calculate(toCalculate);
    } catch (CommissionConfigException e) {
      // spec FR-009: a misconfigured tier schedule is a global condition, not
      // specific to any one record's cumulative total, so every record that
      // needed a calculation in this batch is blocked with the same clear error.
      for (Opportunity opp : toCalculate) {
        opp.addError('Commission cannot be calculated: ' + e.getMessage());
      }
    }
  }
}
