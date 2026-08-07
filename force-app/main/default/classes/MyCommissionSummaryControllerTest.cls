@isTest
private class MyCommissionSummaryControllerTest {
  private static Account testAccount() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;
    return acc;
  }

  @isTest
  static void getMyCommissionSummary_sumsCommissionAndCountsDeals() {
    Account acc = testAccount();
    List<Opportunity> deals = new List<Opportunity>{
      new Opportunity(
        Name = 'Deal 1',
        AccountId = acc.Id,
        StageName = 'Closed Won',
        CloseDate = Date.today(),
        Amount = 30000,
        OwnerId = UserInfo.getUserId()
      ),
      new Opportunity(
        Name = 'Deal 2',
        AccountId = acc.Id,
        StageName = 'Closed Won',
        CloseDate = Date.today(),
        Amount = 30000,
        OwnerId = UserInfo.getUserId()
      )
    };
    insert deals;
    // deal 1 gets 1500 (30000 @ Tier 1), deal 2 gets 1700 (20000@5% + 10000@7%)
    // per specs/001's seeded tiers - asserting the SUM/COUNT here, not the
    // per-record calculation (that's specs/001's own test coverage).

    MyCommissionSummarySelector.Summary summary = MyCommissionSummaryController.getMyCommissionSummary();

    System.assertEquals(
      2,
      summary.dealCount,
      'Both Closed Won deals this year should be counted.'
    );
    System.assertEquals(
      3200.00,
      summary.totalCommission,
      '1500 + 1700 = 3200.'
    );
  }

  @isTest
  static void getMyCommissionSummary_zeroDeals_returnsZeroNotError() {
    MyCommissionSummarySelector.Summary summary = MyCommissionSummaryController.getMyCommissionSummary();

    System.assertEquals(
      0,
      summary.dealCount,
      'No Closed Won deals this year should count as zero, not an error.'
    );
    System.assertEquals(0.00, summary.totalCommission);
  }

  @isTest
  static void getMyCommissionSummary_nullCommission_treatedAsZero() {
    // Simulates an Opportunity closed before specs/001 existed: Closed Won
    // but Commission__c was never calculated (null). Inserted directly as
    // Closed Won would normally trigger a calculation (specs/001 FR-006a),
    // so this is set up via a direct field-level scenario the aggregate
    // must still handle gracefully regardless of how a null arose.
    Account acc = testAccount();
    Opportunity opp = new Opportunity(
      Name = 'Pre-Existing Deal, No Commission',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 10000,
      OwnerId = UserInfo.getUserId()
    );
    insert opp;
    // Move it to Closed Won via the trigger, then explicitly null out
    // Commission__c to simulate the "pre-existing data" edge case without
    // bypassing the trigger for the insert itself.
    opp.StageName = 'Closed Won';
    update opp;
    opp.Commission__c = null;
    update opp;

    MyCommissionSummarySelector.Summary summary = MyCommissionSummaryController.getMyCommissionSummary();

    System.assertEquals(
      1,
      summary.dealCount,
      'The deal still counts toward Deal Count even with a null commission.'
    );
    System.assertEquals(
      0.00,
      summary.totalCommission,
      'A null Commission__c contributes $0, not an error and not a skipped record.'
    );
  }

  @isTest
  static void getMyCommissionSummary_excludesDealsClosedInDifferentYear() {
    Account acc = testAccount();
    Opportunity lastYearDeal = new Opportunity(
      Name = 'Last Year Deal',
      AccountId = acc.Id,
      StageName = 'Closed Won',
      CloseDate = Date.newInstance(Date.today().year() - 1, 6, 15),
      Amount = 30000,
      OwnerId = UserInfo.getUserId()
    );
    insert lastYearDeal;

    MyCommissionSummarySelector.Summary summary = MyCommissionSummaryController.getMyCommissionSummary();

    System.assertEquals(
      0,
      summary.dealCount,
      'A deal closed in a prior calendar year must not count toward this year\'s summary.'
    );
    System.assertEquals(0.00, summary.totalCommission);
  }
}
