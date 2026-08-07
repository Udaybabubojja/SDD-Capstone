/**
 * Selector for the running user's own Closed Won commission summary
 * (specs/002-commission-console-app). `with sharing` (CLAUDE.md default).
 * Filters explicitly by OwnerId = the running user, rather than relying on
 * sharing visibility alone - sharing controls what a user CAN see (which
 * may include others' records via role hierarchy or teams), not what
 * counts as "my own" commission (spec FR-006).
 */
public with sharing class MyCommissionSummarySelector {
  public class Summary {
    @AuraEnabled
    public Decimal totalCommission;
    @AuraEnabled
    public Integer dealCount;
  }

  public Summary getSummaryForRunningUser(Integer calendarYear) {
    Date yearStart = Date.newInstance(calendarYear, 1, 1);
    Date yearEnd = Date.newInstance(calendarYear, 12, 31);

    AggregateResult[] results = [
      SELECT SUM(Commission__c) totalCommission, COUNT(Id) dealCount
      FROM Opportunity
      WHERE
        OwnerId = :UserInfo.getUserId()
        AND IsWon = TRUE
        AND CloseDate >= :yearStart
        AND CloseDate <= :yearEnd
    ];

    Summary summary = new Summary();
    // spec edge case: a Closed Won Opportunity with a null Commission__c
    // (e.g. closed before this feature existed) contributes $0, not an
    // error - SUM() over a column that is sometimes null simply skips
    // those rows and returns null overall only if EVERY row is null,
    // which the null-coalesce below handles.
    Object rawTotal = results[0].get('totalCommission');
    summary.totalCommission = rawTotal == null ? 0 : (Decimal) rawTotal;
    summary.dealCount = (Integer) results[0].get('dealCount');
    return summary;
  }
}
