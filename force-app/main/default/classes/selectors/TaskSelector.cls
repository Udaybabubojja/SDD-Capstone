/**
 * Selector for Task records related to a Case (FR-004). Scaffolded in the
 * Foundational phase; consumed starting in User Story 2.
 */
public inherited sharing class TaskSelector {
  public List<Task> selectByCaseId(
    Id caseId,
    Integer pageSize,
    Integer pageOffset
  ) {
    if (caseId == null) {
      return new List<Task>();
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
        Status,
        Priority,
        OwnerId,
        Owner.Name,
        ActivityDate,
        WhatId
      FROM Task
      WHERE WhatId = :caseId
      WITH USER_MODE
      ORDER BY ActivityDate DESC NULLS LAST, CreatedDate DESC
      LIMIT :effectiveLimit
      OFFSET :effectiveOffset
    ];
  }
}
