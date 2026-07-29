/**
 * Business logic for SLA/milestone progress (FR-003). Delegates all queries
 * to CaseSelector/EntitlementMilestoneSelector; contains no SOQL/DML.
 */
public inherited sharing class SlaService {
  @TestVisible
  private static final Integer AT_RISK_THRESHOLD_MINUTES = 60;

  private final CaseSelector caseSelector;
  private final EntitlementMilestoneSelector entitlementMilestoneSelector;

  public SlaService() {
    this(new CaseSelector(), new EntitlementMilestoneSelector());
  }

  @TestVisible
  private SlaService(
    CaseSelector caseSelector,
    EntitlementMilestoneSelector entitlementMilestoneSelector
  ) {
    this.caseSelector = caseSelector;
    this.entitlementMilestoneSelector = entitlementMilestoneSelector;
  }

  public SlaProgressDto getSlaProgress(Id caseId) {
    if (caseId == null) {
      throw new IllegalArgumentException('caseId is required.');
    }
    Case caseRecord = caseSelector.selectById(caseId);
    if (caseRecord == null) {
      throw new IllegalArgumentException('Case not found or not accessible.');
    }

    if (caseRecord.EntitlementId == null) {
      return new SlaProgressDto(false, null, new List<MilestoneDto>());
    }

    Entitlement entitlement = entitlementMilestoneSelector.selectEntitlementById(
      caseRecord.EntitlementId
    );
    List<CaseMilestone> milestones = entitlementMilestoneSelector.selectMilestonesByCaseIds(
      new Set<Id>{ caseId }
    );

    Set<Id> milestoneTypeIds = new Set<Id>();
    for (CaseMilestone m : milestones) {
      if (m.MilestoneTypeId != null) {
        milestoneTypeIds.add(m.MilestoneTypeId);
      }
    }
    Map<Id, MilestoneType> milestoneTypesById = entitlementMilestoneSelector.selectMilestoneTypesByIds(
      milestoneTypeIds
    );

    List<MilestoneDto> milestoneDtos = new List<MilestoneDto>();
    Datetime now = System.now();
    for (CaseMilestone m : milestones) {
      String typeName = (m.MilestoneTypeId != null &&
        milestoneTypesById.containsKey(m.MilestoneTypeId))
        ? milestoneTypesById.get(m.MilestoneTypeId).Name
        : null;
      String state = deriveState(
        m.IsCompleted,
        m.IsViolated,
        m.TargetDate,
        now
      );
      milestoneDtos.add(new MilestoneDto(m, typeName, state));
    }

    return new SlaProgressDto(
      entitlement != null,
      entitlement != null ? entitlement.Name : null,
      milestoneDtos
    );
  }

  /**
   * Coarse state bucketing of the platform-computed IsCompleted/IsViolated
   * flags plus a simple wall-clock proximity check for "at risk" — not a
   * reimplementation of the entitlement engine's business-hours math
   * (see research.md §3). Boolean fields are compared with `== true`
   * rather than used directly in a condition, since a null Boolean used
   * directly in an `if` throws a NullPointerException in Apex.
   *
   * Takes primitives rather than a CaseMilestone so this remains a pure,
   * directly unit-testable function: CaseMilestone cannot be constructed
   * or inserted via Apex DML at all (confirmed via a deployment validation
   * dry-run — "Field is not writeable" / "DML operation Insert not allowed
   * on CaseMilestone"), so tests can never build one in memory to exercise
   * this logic against. Reading these same fields off a SOQL-queried
   * CaseMilestone (see getSlaProgress above) is unaffected by that
   * restriction — only construction/DML is blocked.
   */
  @TestVisible
  private static String deriveState(
    Boolean isCompleted,
    Boolean isViolated,
    Datetime targetDate,
    Datetime now
  ) {
    if (isCompleted == true) {
      return 'Completed';
    }
    Boolean pastDue = targetDate != null && targetDate < now;
    if (isViolated == true || pastDue) {
      return 'Breached';
    }
    if (targetDate != null) {
      Long minutesRemaining =
        (targetDate.getTime() - now.getTime()) / (1000 * 60);
      if (minutesRemaining <= AT_RISK_THRESHOLD_MINUTES) {
        return 'AtRisk';
      }
    }
    return 'OnTrack';
  }
}
