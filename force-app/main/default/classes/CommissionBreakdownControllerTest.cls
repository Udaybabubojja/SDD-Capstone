@isTest
private class CommissionBreakdownControllerTest {
  @isTest
  static void getCommissionBreakdown_returnsPersistedTotalAndSlices() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;

    Opportunity opp = new Opportunity(
      Name = 'Breakdown Test Deal',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 30000,
      OwnerId = UserInfo.getUserId()
    );
    insert opp;
    opp.StageName = 'Closed Won';
    update opp;

    CommissionBreakdownController.CommissionBreakdownDTO dto = CommissionBreakdownController.getCommissionBreakdown(
      opp.Id
    );

    System.assertEquals(1500.00, dto.commissionTotal);
    System.assertEquals(1, dto.tierSlices.size());
    System.assertEquals(1, dto.tierSlices[0].tier);
  }

  @isTest
  static void getCommissionBreakdown_neverClosedWon_returnsEmptySlices() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;

    Opportunity opp = new Opportunity(
      Name = 'Never Closed',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 30000,
      OwnerId = UserInfo.getUserId()
    );
    insert opp;

    CommissionBreakdownController.CommissionBreakdownDTO dto = CommissionBreakdownController.getCommissionBreakdown(
      opp.Id
    );

    System.assertEquals(0, dto.commissionTotal);
    System.assertEquals(0, dto.tierSlices.size());
  }

  @isTest
  static void getCommissionBreakdown_invalidId_throwsAuraHandledException() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;
    Opportunity opp = new Opportunity(
      Name = 'Will Delete',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 1000,
      OwnerId = UserInfo.getUserId()
    );
    insert opp;
    Id deletedId = opp.Id;
    delete opp;

    Boolean threw = false;
    try {
      CommissionBreakdownController.getCommissionBreakdown(deletedId);
    } catch (AuraHandledException e) {
      threw = true;
    }
    System.assert(
      threw,
      'A deleted/inaccessible Id should raise AuraHandledException.'
    );
  }
}
