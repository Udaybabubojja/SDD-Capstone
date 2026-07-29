/**
 * Selector for the Case object. Owns all SOQL/SOSL against Case; no other
 * class in the Support Operations Console queries Case directly.
 */
public inherited sharing class CaseSelector {
  public List<Case> selectById(Set<Id> caseIds) {
    return [
      SELECT
        Id,
        CaseNumber,
        Subject,
        Status,
        Priority,
        Origin,
        Description,
        AccountId,
        ContactId,
        EntitlementId,
        OwnerId,
        CreatedDate,
        LastModifiedDate
      FROM Case
      WHERE Id IN :caseIds
      WITH USER_MODE
    ];
  }

  public Case selectById(Id caseId) {
    List<Case> results = selectById(new Set<Id>{ caseId });
    return results.isEmpty() ? null : results[0];
  }

  /**
   * SOSL relevance search backing the workspace's case search/select screen (FR-012).
   * Results are passed through Security.stripInaccessible because SOSL FIND does not
   * honor WITH USER_MODE the way SOQL does.
   */
  public List<Case> searchCases(String searchTerm, Integer maxResults) {
    String term = searchTerm == null ? '' : searchTerm.trim();
    if (String.isBlank(term)) {
      return new List<Case>();
    }
    Integer effectiveLimit = maxResults == null ||
      maxResults <= 0
      ? 25
      : maxResults;

    List<List<SObject>> searchResults = [
      FIND :term
      IN ALL FIELDS
      RETURNING
        Case(
          Id,
          CaseNumber,
          Subject,
          Status,
          Priority,
          AccountId
          ORDER BY LastModifiedDate DESC
          LIMIT :effectiveLimit
        )
    ];

    if (searchResults.isEmpty() || searchResults[0].isEmpty()) {
      return new List<Case>();
    }

    SObjectAccessDecision decision = Security.stripInaccessible(
      AccessType.READABLE,
      searchResults[0]
    );
    return (List<Case>) decision.getRecords();
  }
}
