/**
 * Business logic for Case summary/search operations. Delegates all queries to
 * CaseSelector/AccountContactSelector; contains no SOQL/DML of its own beyond
 * what selectors return.
 */
public inherited sharing class CaseService {
  private final CaseSelector caseSelector;
  private final AccountContactSelector accountContactSelector;

  public CaseService() {
    this(new CaseSelector(), new AccountContactSelector());
  }

  @TestVisible
  private CaseService(
    CaseSelector caseSelector,
    AccountContactSelector accountContactSelector
  ) {
    this.caseSelector = caseSelector;
    this.accountContactSelector = accountContactSelector;
  }

  /**
   * Backs the workspace's standalone case search/select screen (FR-012).
   */
  public List<CaseSearchResultDto> searchCases(String searchTerm) {
    List<Case> cases = caseSelector.searchCases(searchTerm, 25);

    Set<Id> accountIds = new Set<Id>();
    for (Case c : cases) {
      if (c.AccountId != null) {
        accountIds.add(c.AccountId);
      }
    }
    Map<Id, Account> accountsById = accountContactSelector.selectAccountsByIds(
      accountIds
    );

    List<CaseSearchResultDto> results = new List<CaseSearchResultDto>();
    for (Case c : cases) {
      String accountName = (c.AccountId != null &&
        accountsById.containsKey(c.AccountId))
        ? accountsById.get(c.AccountId).Name
        : null;
      results.add(new CaseSearchResultDto(c, accountName));
    }
    return results;
  }

  /**
   * Backs the case summary + customer information section (FR-001, FR-002).
   * Account/Contact are omitted gracefully when the Case has none (Edge Case).
   */
  public CaseSummaryDto getCaseSummary(Id caseId) {
    if (caseId == null) {
      throw new IllegalArgumentException('caseId is required.');
    }
    Case caseRecord = caseSelector.selectById(caseId);
    if (caseRecord == null) {
      throw new IllegalArgumentException('Case not found or not accessible.');
    }

    Set<Id> accountIds = new Set<Id>();
    if (caseRecord.AccountId != null) {
      accountIds.add(caseRecord.AccountId);
    }
    Set<Id> contactIds = new Set<Id>();
    if (caseRecord.ContactId != null) {
      contactIds.add(caseRecord.ContactId);
    }

    Map<Id, Account> accountsById = accountContactSelector.selectAccountsByIds(
      accountIds
    );
    Map<Id, Contact> contactsById = accountContactSelector.selectContactsByIds(
      contactIds
    );

    Account acc = caseRecord.AccountId != null
      ? accountsById.get(caseRecord.AccountId)
      : null;
    Contact con = caseRecord.ContactId != null
      ? contactsById.get(caseRecord.ContactId)
      : null;

    return new CaseSummaryDto(caseRecord, acc, con);
  }
}
