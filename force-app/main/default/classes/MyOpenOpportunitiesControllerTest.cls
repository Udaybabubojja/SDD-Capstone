@isTest
private class MyOpenOpportunitiesControllerTest {
  @isTest
  static void getMyOpportunities_returnsOwnRecordsOnly() {
    Account acc = new Account(Name = 'Meridian Test Account');
    insert acc;
    Opportunity opp = new Opportunity(
      Name = 'Home Table Deal',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 15000,
      OwnerId = UserInfo.getUserId()
    );
    insert opp;

    List<MyOpenOpportunitiesSelector.Row> rows = MyOpenOpportunitiesController.getMyOpportunities();

    Boolean found = false;
    for (MyOpenOpportunitiesSelector.Row row : rows) {
      if (row.id == opp.Id) {
        found = true;
        System.assertEquals('Home Table Deal', row.name);
        System.assertEquals('Meridian Test Account', row.accountName);
        System.assertEquals(15000, row.amount);
        System.assertEquals('Prospecting', row.stageName);
        System.assertEquals(false, row.isClosed);
      }
    }
    System.assert(
      found,
      'The running user\'s own Opportunity should appear in the results.'
    );
  }

  @isTest
  static void getMyOpportunities_emptyState_returnsEmptyListNotError() {
    List<MyOpenOpportunitiesSelector.Row> rows = MyOpenOpportunitiesController.getMyOpportunities();
    System.assertEquals(
      0,
      rows.size(),
      'No Opportunities should return an empty list, not an error.'
    );
  }
}
