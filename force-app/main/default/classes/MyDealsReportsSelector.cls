/**
 * Selector for the Reports tab (specs/002-commission-console-app, User
 * Story 6): win-rate, commission by month, commission by tier - all
 * scoped to the running user's own Opportunities for a given calendar
 * year. `with sharing` (CLAUDE.md default), explicit OwnerId filter
 * (same reasoning as MyCommissionSummarySelector).
 *
 * Reuses CommissionCalculationService.TierSlice purely as a
 * deserialization shape for Commission_Tier_Breakdown__c (already
 * produced by specs/001) - this reads that data, it does not
 * recalculate or modify it (spec FR-007 / plan.md Assumptions).
 */
public with sharing class MyDealsReportsSelector {
  public class TierTotal {
    @AuraEnabled
    public Integer tier;
    @AuraEnabled
    public Decimal total;
  }

  public class ReportData {
    @AuraEnabled
    public Integer wonCount;
    @AuraEnabled
    public Integer lostCount;
    @AuraEnabled
    public List<Decimal> commissionByMonth; // index 0 = January
    @AuraEnabled
    public List<TierTotal> commissionByTier;
  }

  public ReportData getMyDealsReport(Integer calendarYear) {
    Date yearStart = Date.newInstance(calendarYear, 1, 1);
    Date yearEnd = Date.newInstance(calendarYear, 12, 31);

    ReportData data = new ReportData();
    data.wonCount = 0;
    data.lostCount = 0;
    data.commissionByMonth = new List<Decimal>();
    for (Integer i = 0; i < 12; i++) {
      data.commissionByMonth.add(0);
    }

    Map<Integer, Decimal> tierTotals = new Map<Integer, Decimal>();

    for (Opportunity opp : [
      SELECT
        Amount,
        Commission__c,
        Commission_Tier_Breakdown__c,
        CloseDate,
        IsWon,
        IsClosed
      FROM Opportunity
      WHERE
        OwnerId = :UserInfo.getUserId()
        AND IsClosed = TRUE
        AND CloseDate >= :yearStart
        AND CloseDate <= :yearEnd
    ]) {
      if (opp.IsWon) {
        data.wonCount++;

        Decimal commission = opp.Commission__c == null ? 0 : opp.Commission__c;
        Integer monthIndex = opp.CloseDate.month() - 1;
        data.commissionByMonth[monthIndex] =
          data.commissionByMonth[monthIndex] + commission;

        if (String.isNotBlank(opp.Commission_Tier_Breakdown__c)) {
          List<CommissionCalculationService.TierSlice> slices = (List<CommissionCalculationService.TierSlice>) JSON.deserialize(
            opp.Commission_Tier_Breakdown__c,
            List<CommissionCalculationService.TierSlice>.class
          );
          for (CommissionCalculationService.TierSlice slice : slices) {
            Decimal existing = tierTotals.containsKey(slice.tier)
              ? tierTotals.get(slice.tier)
              : 0;
            tierTotals.put(slice.tier, existing + slice.commission);
          }
        }
      } else {
        // IsClosed = true and not IsWon = Closed Lost, regardless of the org's
        // exact Closed Lost stage label.
        data.lostCount++;
      }
    }

    List<Integer> tierNumbers = new List<Integer>(tierTotals.keySet());
    tierNumbers.sort();
    data.commissionByTier = new List<TierTotal>();
    for (Integer tierNumber : tierNumbers) {
      TierTotal tt = new TierTotal();
      tt.tier = tierNumber;
      tt.total = tierTotals.get(tierNumber);
      data.commissionByTier.add(tt);
    }

    return data;
  }
}
