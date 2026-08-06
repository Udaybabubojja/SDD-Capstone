@isTest
private class CommissionRateSelectorTest {
  @isTest
  static void getTiers_returnsConfiguredSchedule_whenValid() {
    // Relies on the deployed seed data (Tier 1/2/3): 50000@5%, 100000@7%, unbounded@10%.
    List<CommissionRateSelector.Tier> tiers = new CommissionRateSelector()
      .getTiers();

    System.assertEquals(
      3,
      tiers.size(),
      'Expected exactly the three seeded tiers.'
    );
    System.assertEquals(
      50000,
      tiers[0].ceiling,
      'First tier ceiling should be 50000.'
    );
    System.assertEquals(0.05, tiers[0].rate, 'First tier rate should be 5%.');
    System.assertEquals(
      null,
      tiers[2].ceiling,
      'Last tier should be unbounded.'
    );
    System.assertEquals(
      true,
      tiers[2].isUnbounded(),
      'isUnbounded() should reflect a null ceiling.'
    );
  }

  @isTest
  static void getTiers_throws_whenNoUnboundedTierConfigured() {
    // This test exercises the validation logic directly rather than mutating
    // org CMDT (Custom Metadata records cannot be inserted via DML in a test).
    List<CommissionRateSelector.Tier> tiersMissingUnbounded = new List<CommissionRateSelector.Tier>{
      new CommissionRateSelector.Tier(50000, 0.05)
    };

    Boolean threw = false;
    try {
      new CommissionRateSelector().validateContiguous(tiersMissingUnbounded);
    } catch (CommissionConfigException e) {
      threw = true;
      System.assert(
        e.getMessage().contains('exactly one tier'),
        'Error should call out the missing unbounded tier.'
      );
    }
    System.assert(
      threw,
      'Expected a CommissionConfigException when no tier is unbounded.'
    );
  }

  @isTest
  static void getTiers_throws_whenGapBetweenTiers() {
    List<CommissionRateSelector.Tier> tiersWithGap = new List<CommissionRateSelector.Tier>{
      new CommissionRateSelector.Tier(50000, 0.05),
      new CommissionRateSelector.Tier(40000, 0.07),
      new CommissionRateSelector.Tier(null, 0.10)
    };

    Boolean threw = false;
    try {
      new CommissionRateSelector().validateContiguous(tiersWithGap);
    } catch (CommissionConfigException e) {
      threw = true;
      System.assert(
        e.getMessage().contains('strictly increasing'),
        'Error should call out non-increasing ceilings.'
      );
    }
    System.assert(
      threw,
      'Expected a CommissionConfigException when ceilings are not strictly increasing.'
    );
  }
}
