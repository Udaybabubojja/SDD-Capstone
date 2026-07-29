@isTest
private class CaseWorkspaceControllerTest {
  @isTest
  static void getCaseSummary_returnsAccountAndContact_whenPresent() {
    Account acc = TestDataFactory.createAccount('Acme Corp', true);
    Contact con = TestDataFactory.createContact('Jane Doe', acc.Id, true);
    Case c = TestDataFactory.createCase(acc.Id, con.Id, true);

    Test.startTest();
    CaseSummaryDto dto = CaseWorkspaceController.getCaseSummary(c.Id);
    Test.stopTest();

    System.assertEquals(
      c.Id,
      dto.caseId,
      'caseId should match the queried Case'
    );
    System.assertEquals(c.CaseNumber, dto.caseNumber);
    System.assertNotEquals(
      null,
      dto.account,
      'Account should be populated when present'
    );
    System.assertEquals('Acme Corp', dto.account.name);
    System.assertNotEquals(
      null,
      dto.contact,
      'Contact should be populated when present'
    );
    System.assertEquals(con.Email, dto.contact.email);
  }

  @isTest
  static void getCaseSummary_omitsAccountAndContact_whenAbsent() {
    Case c = TestDataFactory.createCase(null, null, true);

    Test.startTest();
    CaseSummaryDto dto = CaseWorkspaceController.getCaseSummary(c.Id);
    Test.stopTest();

    System.assertEquals(
      null,
      dto.account,
      'Account should be null on an orphaned Case rather than erroring'
    );
    System.assertEquals(
      null,
      dto.contact,
      'Contact should be null on an orphaned Case rather than erroring'
    );
  }

  @isTest
  static void getCaseSummary_throwsAuraHandledException_whenCaseIdNull() {
    Exception caught;

    Test.startTest();
    try {
      CaseWorkspaceController.getCaseSummary(null);
    } catch (AuraHandledException e) {
      caught = e;
    }
    Test.stopTest();

    System.assertNotEquals(
      null,
      caught,
      'Expected an AuraHandledException for a null caseId'
    );
    System.assertEquals('caseId is required.', caught.getMessage());
  }

  @isTest
  static void searchCases_returnsMatchingResultsWithAccountName() {
    Account acc = TestDataFactory.createAccount('Global Media', true);
    Case c = TestDataFactory.createCase(acc.Id, null, true);

    // SOSL doesn't index synchronously within a test's own transaction;
    // Test.setFixedSearchResults makes the FIND query deterministic.
    Test.setFixedSearchResults(new List<Id>{ c.Id });

    Test.startTest();
    List<CaseSearchResultDto> results = CaseWorkspaceController.searchCases(
      'Global'
    );
    Test.stopTest();

    System.assertEquals(1, results.size());
    System.assertEquals(c.Id, results[0].caseId);
    System.assertEquals('Global Media', results[0].accountName);
  }

  @isTest
  static void searchCases_returnsEmptyList_forBlankTerm() {
    Test.startTest();
    List<CaseSearchResultDto> results = CaseWorkspaceController.searchCases(
      '   '
    );
    Test.stopTest();

    System.assertEquals(
      0,
      results.size(),
      'A blank search term should short-circuit to no results'
    );
  }
}
