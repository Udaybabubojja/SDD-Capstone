@isTest
private class MyDealsReportsControllerTest {
  private static Account testAccount() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;
    return acc;
  }

  @isTest
  static void getMyDealsReport_winRateAndMonthlyCommission() {
    Account acc = testAccount();
    Opportunity won1 = new Opportunity(
      Name = 'Won Deal 1',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.newInstance(Date.today().year(), 3, 10),
      Amount = 30000,
      OwnerId = UserInfo.getUserId()
    );
    Opportunity lost1 = new Opportunity(
      Name = 'Lost Deal 1',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.newInstance(Date.today().year(), 3, 15),
      Amount = 20000,
      OwnerId = UserInfo.getUserId()
    );
    insert new List<Opportunity>{ won1, lost1 };

    won1.StageName = 'Closed Won';
    lost1.StageName = 'Closed Lost';
    update new List<Opportunity>{ won1, lost1 };

    MyDealsReportsSelector.ReportData report = MyDealsReportsController.getMyDealsReport();

    System.assertEquals(1, report.wonCount, 'One Closed Won deal this year.');
    System.assertEquals(1, report.lostCount, 'One Closed Lost deal this year.');
    System.assertEquals(
      12,
      report.commissionByMonth.size(),
      'One bucket per month.'
    );
    // won1: 30000 @ Tier 1 5% = 1500, closed in March (index 2)
    System.assertEquals(
      1500.00,
      report.commissionByMonth[2],
      'March bucket should hold won1\'s commission.'
    );
    for (Integer i = 0; i < 12; i++) {
      if (i != 2) {
        System.assertEquals(
          0,
          report.commissionByMonth[i],
          'All other months should be zero.'
        );
      }
    }
  }

  @isTest
  static void getMyDealsReport_commissionByTier_sumsAcrossDeals() {
    Account acc = testAccount();
    // Rep with $0 prior, two deals of 30000 each, same transaction -> spans Tier 1/2 boundary,
    // matching specs/001's own bulk-ordering test scenario.
    Opportunity deal1 = new Opportunity(
      Name = 'Tier Test Deal 1',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 30000,
      OwnerId = UserInfo.getUserId()
    );
    Opportunity deal2 = new Opportunity(
      Name = 'Tier Test Deal 2',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 30000,
      OwnerId = UserInfo.getUserId()
    );
    insert new List<Opportunity>{ deal1, deal2 };

    deal1.StageName = 'Closed Won';
    deal2.StageName = 'Closed Won';
    update new List<Opportunity>{ deal1, deal2 };

    MyDealsReportsSelector.ReportData report = MyDealsReportsController.getMyDealsReport();

    // deal1: 30000 all Tier1 = 1500. deal2: 20000 Tier1 (1000) + 10000 Tier2 (700) = 1700.
    // Tier1 total = 1500 + 1000 = 2500. Tier2 total = 700.
    Map<Integer, Decimal> byTier = new Map<Integer, Decimal>();
    for (MyDealsReportsSelector.TierTotal tt : report.commissionByTier) {
      byTier.put(tt.tier, tt.total);
    }
    System.assertEquals(
      2500.00,
      byTier.get(1),
      'Tier 1 total should sum both deals\' Tier 1 slices.'
    );
    System.assertEquals(
      700.00,
      byTier.get(2),
      'Tier 2 total should reflect only deal2\'s overflow.'
    );
  }

  @isTest
  static void getMyDealsReport_zeroDeals_returnsZeroNotError() {
    MyDealsReportsSelector.ReportData report = MyDealsReportsController.getMyDealsReport();

    System.assertEquals(0, report.wonCount);
    System.assertEquals(0, report.lostCount);
    System.assertEquals(0, report.commissionByTier.size());
    for (Decimal monthTotal : report.commissionByMonth) {
      System.assertEquals(0, monthTotal);
    }
  }
}
