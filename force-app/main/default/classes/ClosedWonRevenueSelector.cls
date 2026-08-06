/**
 * Selector for each rep's cumulative calendar-year closed-won revenue.
 * `with sharing` (the CLAUDE.md default) - this reads Opportunity data,
 * which should respect the running user's record-level access, unlike
 * CommissionRateSelector's org-wide configuration read.
 */
public with sharing class ClosedWonRevenueSelector {
  /**
   * Returns each owner's prior cumulative closed-won Amount for the given
   * calendar year, as of the current database state - i.e. NOT including
   * any uncommitted changes from the triggering transaction. excludeIds
   * removes specific Opportunities (e.g. ones already Closed Won whose
   * Amount is being changed in this same transaction - spec FR-005) from
   * their owner's total, so a record is never counted against itself.
   */
  public Map<Id, Decimal> getCumulativeClosedWonByOwner(
    Set<Id> ownerIds,
    Integer calendarYear,
    Set<Id> excludeIds
  ) {
    Map<Id, Decimal> totalsByOwner = new Map<Id, Decimal>();
    for (Id ownerId : ownerIds) {
      totalsByOwner.put(ownerId, 0);
    }

    if (ownerIds.isEmpty()) {
      return totalsByOwner;
    }

    Date yearStart = Date.newInstance(calendarYear, 1, 1);
    Date yearEnd = Date.newInstance(calendarYear, 12, 31);

    for (Opportunity opp : [
      SELECT OwnerId, Amount
      FROM Opportunity
      WHERE
        OwnerId IN :ownerIds
        AND IsWon = TRUE
        AND CloseDate >= :yearStart
        AND CloseDate <= :yearEnd
        AND Id NOT IN :excludeIds
    ]) {
      Decimal amount = opp.Amount == null || opp.Amount < 0 ? 0 : opp.Amount;
      totalsByOwner.put(opp.OwnerId, totalsByOwner.get(opp.OwnerId) + amount);
    }

    return totalsByOwner;
  }
}
