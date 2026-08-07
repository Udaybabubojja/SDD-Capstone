/**
 * Selector for Commission_Tier__mdt. Declared `without sharing` (CLAUDE.md
 * Apex Engineering Conventions exception, documented): this reads
 * org-wide commission rate configuration, not user-owned data, so it must
 * be visible identically regardless of the running user's record-level
 * access - there is no standard Salesforce feature (e.g. a report,
 * a formula field) that can validate a tiered schedule's contiguity, so
 * this validation logic has to live here.
 */
public without sharing class CommissionRateSelector {
  public class Tier {
    public final Decimal ceiling;
    public final Decimal rate;

    public Tier(Decimal ceiling, Decimal rate) {
      this.ceiling = ceiling;
      this.rate = rate;
    }

    public Boolean isUnbounded() {
      return ceiling == null;
    }
  }

  /**
   * Returns the configured tiers sorted ascending by Ceiling__c, with the
   * single unbounded (blank-ceiling) tier last. Validates the schedule is
   * contiguous and non-overlapping with exactly one unbounded top tier
   * (spec FR-009 / data-model.md), throwing CommissionConfigException on
   * any violation.
   */
  public List<Tier> getTiers() {
    List<Commission_Tier__mdt> rows = [
      SELECT Ceiling__c, Rate__c
      FROM Commission_Tier__mdt
      ORDER BY Ceiling__c ASC NULLS LAST
    ];

    if (rows.isEmpty()) {
      throw new CommissionConfigException(
        'No Commission_Tier__mdt records are configured. At least one unbounded tier is required.'
      );
    }

    List<Tier> tiers = new List<Tier>();
    for (Commission_Tier__mdt row : rows) {
      tiers.add(new Tier(row.Ceiling__c, row.Rate__c));
    }

    validateContiguous(tiers);
    return tiers;
  }

  @TestVisible
  private void validateContiguous(List<Tier> tiers) {
    Integer unboundedCount = 0;
    Decimal expectedLowerBound = 0;

    for (Integer i = 0; i < tiers.size(); i++) {
      Tier tier = tiers[i];
      Boolean isLast = (i == tiers.size() - 1);

      if (tier.isUnbounded()) {
        unboundedCount++;
        if (!isLast) {
          throw new CommissionConfigException(
            'Commission_Tier__mdt configuration error: the unbounded tier (blank Ceiling__c) must be the highest tier.'
          );
        }
        continue;
      }

      if (tier.ceiling <= expectedLowerBound) {
        throw new CommissionConfigException(
          'Commission_Tier__mdt configuration error: tier ceilings must be strictly increasing.'
        );
      }

      expectedLowerBound = tier.ceiling;
    }

    if (unboundedCount != 1) {
      throw new CommissionConfigException(
        'Commission_Tier__mdt configuration error: exactly one tier must have a blank Ceiling__c (the unbounded top tier), found ' +
          unboundedCount +
          '.'
      );
    }
  }
}
