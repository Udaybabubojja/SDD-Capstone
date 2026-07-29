/**
 * Selector for Entitlement, CaseMilestone, and MilestoneType records backing the
 * SLA/milestone progress section (FR-003). MilestoneType names are fetched via a
 * dedicated query by Id rather than a relationship traversal off CaseMilestone,
 * to avoid depending on an unverified standard relationship name.
 */
public inherited sharing class EntitlementMilestoneSelector {
  public Entitlement selectEntitlementById(Id entitlementId) {
    if (entitlementId == null) {
      return null;
    }
    List<Entitlement> results = [
      SELECT Id, Name, Type, BusinessHoursId
      FROM Entitlement
      WHERE Id = :entitlementId
      WITH USER_MODE
    ];
    return results.isEmpty() ? null : results[0];
  }

  public List<CaseMilestone> selectMilestonesByCaseIds(Set<Id> caseIds) {
    if (caseIds == null || caseIds.isEmpty()) {
      return new List<CaseMilestone>();
    }
    return [
      SELECT
        Id,
        CaseId,
        MilestoneTypeId,
        TargetDate,
        CompletionDate,
        IsCompleted,
        IsViolated,
        TimeRemainingInMins
      FROM CaseMilestone
      WHERE CaseId IN :caseIds
      WITH USER_MODE
      ORDER BY TargetDate ASC
    ];
  }

  public Map<Id, MilestoneType> selectMilestoneTypesByIds(
    Set<Id> milestoneTypeIds
  ) {
    Map<Id, MilestoneType> results = new Map<Id, MilestoneType>();
    if (milestoneTypeIds == null || milestoneTypeIds.isEmpty()) {
      return results;
    }
    for (MilestoneType mt : [
      SELECT Id, Name
      FROM MilestoneType
      WHERE Id IN :milestoneTypeIds
      WITH USER_MODE
    ]) {
      results.put(mt.Id, mt);
    }
    return results;
  }
}
