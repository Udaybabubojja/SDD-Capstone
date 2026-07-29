@isTest
private class SlaServiceTest {
  @isTest
  static void getSlaProgress_returnsNoEntitlement_whenCaseHasNone() {
    Case c = TestDataFactory.createCase(null, null, true);

    Test.startTest();
    SlaProgressDto dto = new SlaService().getSlaProgress(c.Id);
    Test.stopTest();

    System.assertEquals(
      false,
      dto.hasEntitlement,
      'A Case with no Entitlement has no active SLA'
    );
    System.assertEquals(0, dto.milestones.size());
  }

  @isTest
  static void getSlaProgress_throwsAuraHandledException_whenCaseIdNull() {
    Exception caught;

    Test.startTest();
    try {
      CaseWorkspaceController.getSlaProgress(null);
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

  // --- deriveState: unit-tested directly with primitives via the
  // @TestVisible private static method. CaseMilestone cannot be constructed
  // or inserted via Apex DML at all (confirmed via a deployment validation
  // dry-run — "Field is not writeable" / "DML operation Insert not allowed
  // on CaseMilestone"), so these scenarios could never be exercised through
  // a real inserted milestone — deriveState is deliberately a pure function
  // of primitives for exactly this reason.

  @isTest
  static void deriveState_returnsCompleted_whenIsCompletedTrue() {
    Datetime now = Datetime.now();
    String state = SlaService.deriveState(true, false, now.addDays(2), now);
    System.assertEquals('Completed', state);
  }

  @isTest
  static void deriveState_returnsBreached_whenIsViolatedTrue() {
    Datetime now = Datetime.now();
    String state = SlaService.deriveState(false, true, now.addDays(2), now);
    System.assertEquals('Breached', state);
  }

  @isTest
  static void deriveState_returnsBreached_whenTargetDateInThePast() {
    Datetime now = Datetime.now();
    String state = SlaService.deriveState(
      false,
      false,
      now.addMinutes(-30),
      now
    );
    System.assertEquals('Breached', state);
  }

  @isTest
  static void deriveState_returnsAtRisk_whenTargetDateWithinThreshold() {
    Datetime now = Datetime.now();
    String state = SlaService.deriveState(
      false,
      false,
      now.addMinutes(30),
      now
    );
    System.assertEquals('AtRisk', state);
  }

  @isTest
  static void deriveState_returnsOnTrack_whenTargetDateFarInFuture() {
    Datetime now = Datetime.now();
    String state = SlaService.deriveState(false, false, now.addDays(2), now);
    System.assertEquals('OnTrack', state);
  }

  @isTest
  static void deriveState_returnsOnTrack_whenTargetDateIsNull() {
    // Documented edge case: no target date and no violation defaults to
    // OnTrack rather than a distinct "unknown" state.
    Datetime now = Datetime.now();
    String state = SlaService.deriveState(false, false, null, now);
    System.assertEquals('OnTrack', state);
  }

  @isTest
  static void entitlementMilestoneSelector_resolvesMilestoneTypeNames() {
    MilestoneType mt = TestDataFactory.createMilestoneType(
      'First Response',
      true
    );

    Test.startTest();
    Map<Id, MilestoneType> results = new EntitlementMilestoneSelector()
      .selectMilestoneTypesByIds(new Set<Id>{ mt.Id });
    Test.stopTest();

    System.assertEquals(1, results.size());
    System.assertEquals('First Response', results.get(mt.Id).Name);
  }
}
