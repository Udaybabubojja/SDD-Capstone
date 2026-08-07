/**
 * Service: graduated tiered commission calculation (spec FR-001-FR-010).
 * `with sharing` (CLAUDE.md default) - reads only through selectors, no
 * direct SOQL/DML here except none at all (pure calculation plus field
 * writes on records already provided by the caller).
 */
public with sharing class CommissionCalculationService {
  public class TierSlice {
    @AuraEnabled
    public Integer tier;
    @AuraEnabled
    public Decimal amount;
    @AuraEnabled
    public Decimal rate;
    @AuraEnabled
    public Decimal commission;
  }

  @TestVisible
  private class CalculationResult {
    // @TestVisible on the class does not cascade to its fields - each one
    // needs its own annotation, or a test class fails to deploy with
    // "Variable is not visible" on every field access.
    @TestVisible
    Decimal commissionTotal;
    @TestVisible
    List<TierSlice> slices;
    @TestVisible
    String breakdownJson;
  }

  private final CommissionRateSelector rateSelector = new CommissionRateSelector();
  private final ClosedWonRevenueSelector revenueSelector = new ClosedWonRevenueSelector();

  /**
   * Calculates and writes Commission__c / Commission_Tier_Breakdown__c
   * directly on each Opportunity in the given list, in list order (spec
   * FR-006: the list's order IS the deterministic same-transaction
   * ordering - see OpportunityCommissionTriggerHandler for how that list
   * is built). Each record's commission is calculated against a running
   * per-owner cumulative total that starts at that owner's prior (this
   * transaction's own records excluded) closed-won total for the year
   * and accumulates as each of that owner's records in this list is
   * processed - so two same-owner records in the same call never both
   * calculate from the same stale baseline.
   *
   * Throws CommissionConfigException (propagated, not caught here) if
   * the tier schedule itself is misconfigured - the caller is
   * responsible for turning that into a per-record addError (spec
   * FR-009).
   */
  public void calculate(List<Opportunity> opportunitiesToCalculate) {
    if (opportunitiesToCalculate.isEmpty()) {
      return;
    }

    List<CommissionRateSelector.Tier> tiers = rateSelector.getTiers();

    Set<Id> ownerIds = new Set<Id>();
    Set<Id> excludeIds = new Set<Id>();
    for (Opportunity opp : opportunitiesToCalculate) {
      ownerIds.add(opp.OwnerId);
      if (opp.Id != null) {
        excludeIds.add(opp.Id);
      }
    }

    Map<Id, Decimal> runningTotalByOwner = revenueSelector.getCumulativeClosedWonByOwner(
      ownerIds,
      Date.today().year(),
      excludeIds
    );

    for (Opportunity opp : opportunitiesToCalculate) {
      Decimal dealAmount = normalizeAmount(opp.Amount);
      Decimal priorForThisDeal = runningTotalByOwner.get(opp.OwnerId);

      CalculationResult result = calculateGraduated(
        priorForThisDeal,
        dealAmount,
        tiers
      );

      opp.Commission__c = result.commissionTotal;
      opp.Commission_Tier_Breakdown__c = result.breakdownJson;

      runningTotalByOwner.put(opp.OwnerId, priorForThisDeal + dealAmount);
    }
  }

  private Decimal normalizeAmount(Decimal amount) {
    // spec FR-008: null/negative Amount contributes $0.
    return (amount == null || amount < 0) ? 0 : amount;
  }

  @TestVisible
  private CalculationResult calculateGraduated(
    Decimal priorCumulative,
    Decimal dealAmount,
    List<CommissionRateSelector.Tier> tiers
  ) {
    Decimal newCumulative = priorCumulative + dealAmount;
    Decimal lowerBound = 0;
    Decimal totalCommission = 0;

    List<TierSlice> slices = new List<TierSlice>();
    Integer tierNumber = 0;

    for (CommissionRateSelector.Tier tier : tiers) {
      tierNumber++;
      Decimal upperBound = tier.isUnbounded() ? null : tier.ceiling;

      Decimal sliceStart = priorCumulative > lowerBound
        ? priorCumulative
        : lowerBound;
      Decimal sliceEnd = (upperBound == null)
        ? newCumulative
        : (newCumulative < upperBound ? newCumulative : upperBound);

      Decimal sliceAmount = sliceEnd - sliceStart;
      if (sliceAmount > 0) {
        Decimal sliceCommission = (sliceAmount * tier.rate)
          .setScale(2, RoundingMode.HALF_UP);

        TierSlice slice = new TierSlice();
        slice.tier = tierNumber;
        slice.amount = sliceAmount.setScale(2);
        slice.rate = tier.rate;
        slice.commission = sliceCommission;
        slices.add(slice);

        totalCommission += sliceCommission;
      }

      if (upperBound != null) {
        lowerBound = upperBound;
      }
    }

    CalculationResult result = new CalculationResult();
    result.slices = slices;
    result.commissionTotal = totalCommission.setScale(2);
    result.breakdownJson = JSON.serialize(slices);
    return result;
  }
}
