@isTest
private class ClosedWonRevenueSelectorTest {
  @isTest
  static void getCumulativeClosedWonByOwner_returnsZero_whenNoPriorRevenue() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;

    Map<Id, Decimal> totals = new ClosedWonRevenueSelector()
      .getCumulativeClosedWonByOwner(
        new Set<Id>{ UserInfo.getUserId() },
        Date.today().year(),
        new Set<Id>()
      );

    System.assertEquals(
      0,
      totals.get(UserInfo.getUserId()),
      'A rep with no prior closed-won Opportunities should total $0.'
    );
  }

  @isTest
  static void getCumulativeClosedWonByOwner_sumsPriorClosedWonAmounts() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;

    Opportunity priorDeal = new Opportunity(
      Name = 'Prior Deal',
      AccountId = acc.Id,
      StageName = 'Closed Won',
      CloseDate = Date.today(),
      Amount = 45000,
      OwnerId = UserInfo.getUserId()
    );
    insert priorDeal;

    Map<Id, Decimal> totals = new ClosedWonRevenueSelector()
      .getCumulativeClosedWonByOwner(
        new Set<Id>{ UserInfo.getUserId() },
        Date.today().year(),
        new Set<Id>()
      );

    System.assertEquals(
      45000,
      totals.get(UserInfo.getUserId()),
      'Should sum the prior Closed Won Opportunity Amount.'
    );
  }

  @isTest
  static void getCumulativeClosedWonByOwner_excludesGivenIds() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;

    Opportunity priorDeal = new Opportunity(
      Name = 'Prior Deal Being Amended',
      AccountId = acc.Id,
      StageName = 'Closed Won',
      CloseDate = Date.today(),
      Amount = 45000,
      OwnerId = UserInfo.getUserId()
    );
    insert priorDeal;

    Map<Id, Decimal> totals = new ClosedWonRevenueSelector()
      .getCumulativeClosedWonByOwner(
        new Set<Id>{ UserInfo.getUserId() },
        Date.today().year(),
        new Set<Id>{ priorDeal.Id }
      );

    System.assertEquals(
      0,
      totals.get(UserInfo.getUserId()),
      'Excluding the Opportunity\'s own Id should remove its Amount from the cumulative total (spec FR-005 self-exclusion).'
    );
  }
}
