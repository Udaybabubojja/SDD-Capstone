/**
 * Selector for EmailMessage records related to a Case (FR-005). Scaffolded in
 * the Foundational phase; consumed starting in User Story 2.
 */
public inherited sharing class EmailMessageSelector {
  public List<EmailMessage> selectByCaseId(
    Id caseId,
    Integer pageSize,
    Integer pageOffset
  ) {
    if (caseId == null) {
      return new List<EmailMessage>();
    }
    Integer effectiveLimit = pageSize == null || pageSize <= 0 ? 20 : pageSize;
    Integer effectiveOffset = pageOffset == null ||
      pageOffset < 0
      ? 0
      : pageOffset;

    return [
      SELECT
        Id,
        Subject,
        FromAddress,
        ToAddress,
        MessageDate,
        Incoming,
        TextBody
      FROM EmailMessage
      WHERE ParentId = :caseId
      WITH USER_MODE
      ORDER BY MessageDate DESC
      LIMIT :effectiveLimit
      OFFSET :effectiveOffset
    ];
  }
}
