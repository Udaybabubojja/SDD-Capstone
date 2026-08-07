@isTest
private class CommissionCalculationServiceTest {
  // --- Pure graduated-math unit tests (bypass CMDT/DB entirely via @TestVisible) ---

  private static List<CommissionRateSelector.Tier> standardTiers() {
    return new List<CommissionRateSelector.Tier>{
      new CommissionRateSelector.Tier(50000, 0.05),
      new CommissionRateSelector.Tier(100000, 0.07),
      new CommissionRateSelector.Tier(null, 0.10)
    };
  }

  @isTest
  static void calculateGraduated_dealEntirelyWithinFirstTier() {
    // US1 AS1: $0 prior, $30,000 deal, entirely within Tier 1 (ceiling 50000).
    CommissionCalculationService.CalculationResult result = new CommissionCalculationService()
      .calculateGraduated(0, 30000, standardTiers());

    System.assertEquals(
      1,
      result.slices.size(),
      'Deal within one tier should produce exactly one slice.'
    );
    System.assertEquals(1500.00, result.commissionTotal, '30000 * 5% = 1500.');
  }

  @isTest
  static void calculateGraduated_dealSpansTwoTiers_graduatedSplit() {
    // US1 AS2: $45,000 prior, $20,000 deal -> first $5,000 at Tier 1 (5%), remaining $15,000 at Tier 2 (7%).
    CommissionCalculationService.CalculationResult result = new CommissionCalculationService()
      .calculateGraduated(45000, 20000, standardTiers());

    System.assertEquals(
      2,
      result.slices.size(),
      'A deal spanning a tier boundary should produce two slices.'
    );
    System.assertEquals(
      5000.00,
      result.slices[0].amount,
      'First slice should be the remaining Tier 1 capacity.'
    );
    System.assertEquals(
      250.00,
      result.slices[0].commission,
      '5000 * 5% = 250.'
    );
    System.assertEquals(
      15000.00,
      result.slices[1].amount,
      'Second slice should be the overflow into Tier 2.'
    );
    System.assertEquals(
      1050.00,
      result.slices[1].commission,
      '15000 * 7% = 1050.'
    );
    System.assertEquals(1300.00, result.commissionTotal, '250 + 1050 = 1300.');
  }

  @isTest
  static void calculateGraduated_dealSpansAllThreeTiers() {
    // Deal large enough to touch every tier: 0 prior, 120,000 deal.
    CommissionCalculationService.CalculationResult result = new CommissionCalculationService()
      .calculateGraduated(0, 120000, standardTiers());

    System.assertEquals(
      3,
      result.slices.size(),
      'A large enough deal should touch all three tiers.'
    );
    System.assertEquals(50000.00, result.slices[0].amount);
    System.assertEquals(50000.00, result.slices[1].amount);
    System.assertEquals(20000.00, result.slices[2].amount);
    // 50000*5% + 50000*7% + 20000*10% = 2500 + 3500 + 2000 = 8000
    System.assertEquals(8000.00, result.commissionTotal);
  }

  @isTest
  static void calculateGraduated_zeroAmountDeal_producesZeroCommission() {
    CommissionCalculationService.CalculationResult result = new CommissionCalculationService()
      .calculateGraduated(10000, 0, standardTiers());

    System.assertEquals(
      0,
      result.slices.size(),
      'A $0 deal should produce no slices.'
    );
    System.assertEquals(0.00, result.commissionTotal);
  }

  // --- Integration tests through calculate(), relying on deployed seed CMDT tiers ---

  @isTest
  static void calculate_singleOpportunity_persistsCommissionAndBreakdown() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;

    Opportunity opp = new Opportunity(
      Name = 'Single Deal',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 30000,
      OwnerId = UserInfo.getUserId()
    );
    insert opp;

    opp.StageName = 'Closed Won';
    update opp;

    Opportunity result = [
      SELECT Commission__c, Commission_Tier_Breakdown__c
      FROM Opportunity
      WHERE Id = :opp.Id
    ];
    System.assertEquals(
      1500.00,
      result.Commission__c,
      'Should match seeded Tier 1 rate (5%) on a $30,000 deal.'
    );
    System.assert(
      String.isNotBlank(result.Commission_Tier_Breakdown__c),
      'Breakdown JSON should be populated (spec FR-010).'
    );
  }
}
