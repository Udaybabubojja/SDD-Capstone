# Tasks: Tiered Commission Calculation Engine

**Input**: Design documents from `specs/001-commission-calculation-engine/`
**Prerequisites**: plan.md, spec.md, data-model.md, research.md, contracts/apex-controller-contract.md

**Tests**: Included — CLAUDE.md's Definition of Done requires unit tests, and spec.md's acceptance scenarios are the direct source of test cases.

## Phase 1: Setup

- [x] T001 Create `Commission_Tier__mdt` Custom Metadata Type with fields `Ceiling__c` (Number 18,2) and `Rate__c` (Percent 5,4) in `force-app/main/default/objects/Commission_Tier__mdt/`
- [x] T002 [P] Seed three `Commission_Tier__mdt` records (Tier 1: Ceiling 50000/Rate 5%, Tier 2: Ceiling 100000/Rate 7%, Tier 3: Ceiling blank/Rate 10%) in `force-app/main/default/customMetadata/`
- [x] T003 [P] Add `Commission__c` (Currency 16,2) field to Opportunity in `force-app/main/default/objects/Opportunity/fields/Commission__c.field-meta.xml`
- [x] T004 [P] Add `Commission_Tier_Breakdown__c` (Long Text Area 32768) field to Opportunity in `force-app/main/default/objects/Opportunity/fields/Commission_Tier_Breakdown__c.field-meta.xml`

## Phase 2: Foundational (blocking prerequisites)

- [x] T005 Create `CommissionRateSelector.cls` (documented `without sharing`) in `force-app/main/default/classes/` — reads and validates `Commission_Tier__mdt.getAll()`, sorted ascending by `Ceiling__c` with the blank-ceiling row last; throws a clear exception on a configuration gap/overlap (data-model.md validation rule)
- [x] T006 [P] Create `CommissionRateSelectorTest.cls` in `force-app/main/default/classes/` — covers a valid schedule, a gap, and an overlap
- [x] T007 Create `ClosedWonRevenueSelector.cls` (`with sharing`) in `force-app/main/default/classes/` — bulk method accepting `Set<Id> ownerIds` and a year, returning `Map<Id, Decimal>` of each owner's prior cumulative closed-won Amount for that calendar year, excluding a given set of "in-flight" Opportunity Ids (the records currently being processed)
- [x] T008 [P] Create `ClosedWonRevenueSelectorTest.cls` in `force-app/main/default/classes/` — covers zero prior revenue, existing prior revenue, and correct exclusion of in-flight Ids
- [x] T009 Create `OpportunityCommissionTrigger.trigger` (before insert, before update) in `force-app/main/default/triggers/`, delegating only to the handler
- [x] T010 Create `OpportunityCommissionTriggerHandler.cls` (`with sharing`) in `force-app/main/default/classes/` — identifies Opportunities newly transitioning into Closed Won (insert or update, per FR-006a) plus already-Closed-Won Opportunities with a changed `Amount` (FR-005), and delegates both sets to the service
- [x] T011 [P] Create `OpportunityCommissionTriggerHandlerTest.cls` in `force-app/main/default/classes/` — covers the transition-detection logic in isolation (new-Closed-Won, re-save unrelated field, re-save changed Amount)

**Checkpoint**: Foundational layer complete — no user-story logic yet, but the plumbing every story needs is in place and independently tested.

## Phase 3: User Story 1 - Correct Commission on a Single Deal (Priority: P1) 🎯 MVP

**Goal**: A single Opportunity closing Won gets a correct, persisted, graduated commission.

**Independent Test**: Close one Opportunity Won for a rep with a known prior cumulative total; verify `Commission__c` matches a hand-calculated tiered result.

- [x] T012 [US1] Create `CommissionCalculationService.cls` (`with sharing`) in `force-app/main/default/classes/` with a method that, given one Opportunity's Amount and a rep's prior cumulative total, returns the graduated tier breakdown (list of tier/amount/rate/commission slices) using `CommissionRateSelector`
- [x] T013 [US1] Extend `CommissionCalculationService` to serialize the breakdown to `Commission_Tier_Breakdown__c` JSON and sum it into `Commission__c`, and wire `OpportunityCommissionTriggerHandler` (T010) to call it for the single-record case
- [x] T014 [US1] Create `CommissionCalculationServiceTest.cls` in `force-app/main/default/classes/` covering spec.md Acceptance Scenarios 1.1 (within one tier), 1.2 (spans two tiers, graduated split), and 1.3 (re-save, no recalculation) — plus the null/negative Amount edge case (treated as $0)

**Checkpoint**: User Story 1 independently functional and tested — this alone is a demonstrable, valuable slice.

## Phase 4: User Story 2 - Correct Commission Across Same-Rep Deals Closing Together (Priority: P2)

**Goal**: Multiple same-rep Opportunities closing Won in one transaction are bracketed correctly against each other, not against a shared stale baseline.

**Independent Test**: Two same-rep Opportunities, combined revenue spanning a tier boundary, updated to Closed Won in one DML statement; verify the combined commission is correct and neither is calculated from $0.

- [x] T015 [US2] Extend `OpportunityCommissionTriggerHandler` to group newly-Closed-Won Opportunities by `OwnerId` and process each rep's group in `Trigger.new` list order (FR-006), maintaining a running in-memory cumulative total per rep as each record in the group is processed
- [x] T016 [US2] Extend `CommissionCalculationServiceTest.cls` with spec.md Acceptance Scenarios 2.1 (two same-rep deals spanning a boundary), 2.2 (two different-rep deals, independent), and 2.3 (three same-rep deals, generalizes beyond two)
- [x] T017 [US2] Add a 200-record bulk test to `OpportunityCommissionTriggerHandlerTest.cls` — mixed reps, at least one rep with 3+ Opportunities in the same transaction, asserting exact per-record `Commission__c` values and zero SOQL/DML inside any loop (verify via governor-limit assertions)
- [x] T018 [US2] Add the direct-insert-as-Closed-Won test (single record and same-rep-bulk-insert, FR-006a) to `OpportunityCommissionTriggerHandlerTest.cls`

**Checkpoint**: The feature's hard edge case — the actual bug this capstone exists to prevent — is implemented and proven by test.

## Phase 5: User Story 3 - Admin-Editable Rate Table (Priority: P3)

**Goal**: An administrator can change tier rates/ceilings with no deployment, and a configuration gap fails loudly instead of silently.

**Independent Test**: Change a tier's rate in CMDT, close a new Opportunity Won, confirm the new rate applies; separately, introduce a gap and confirm the save is blocked with a clear error.

- [x] T019 [US3] Confirm (via test, not new production code — T005/T006 already implement the gap/overlap guard) that `CommissionRateSelector`'s exception surfaces through `CommissionCalculationService` as a caught `addError` on the Opportunity via the trigger handler, per spec FR-009
- [x] T020 [US3] Add spec.md Acceptance Scenario 3.1 (rate change applies to next close) and 3.2 (configuration gap blocks save with a clear error) to `CommissionCalculationServiceTest.cls`

**Checkpoint**: All three user stories independently functional and tested.

## Phase 6: Read-Only Commission Breakdown Display (cross-cutting, serves FR-010 / SC-003)

- [x] T021 [P] Create `CommissionBreakdownController.cls` (`with sharing`) in `force-app/main/default/classes/` implementing the `getCommissionBreakdown(Id opportunityId)` contract in `contracts/apex-controller-contract.md`
- [x] T022 [P] Create `CommissionBreakdownControllerTest.cls` in `force-app/main/default/classes/` — covers a Closed Won Opportunity with a breakdown, a never-closed Opportunity (empty list), and an inaccessible Id (AuraHandledException)
- [x] T023 Create the `commissionBreakdown` LWC (`commissionBreakdown.js`, `.html`, `.js-meta.xml`) in `force-app/main/default/lwc/commissionBreakdown/`, calling the controller and rendering the tier slices per quickstart.md's manual validation steps
- [x] T024 ~~Add a `FlexiPage` placing `commissionBreakdown` on the Opportunity record page~~ — dropped: a hand-authored `FlexiPage` referencing `flexipage:defaultRecordHomeTemplateDesktop` failed to deploy (template doesn't exist, and no existing Opportunity record page exists in this org to copy a valid template reference from). The LWC is deployed with `isExposed=true` / `lightning__RecordPage` targeting `Opportunity`, so it's placeable via Lightning App Builder — this is now this feature's one manual step, documented rather than silently dropped. See CLAUDE.md Durable Fixes Log.

## Phase 7: Polish & Deployment Validation

- [x] T025 Run `sf project deploy start -o CapstoneProject` and resolve any deploy-time errors
- [x] T026 Run `sf apex run test --test-level RunLocalTests -o CapstoneProject --result-format human --synchronous` and confirm the org's coverage bar is met, with particular attention to `CommissionCalculationService`
- [x] T027 Walk through quickstart.md's manual validation steps end-to-end in the org
- [x] T028 Write the half-page submission note mapping spec/plan/gate-discipline/implementation/agent-direction evidence to specific commits and files

## Dependencies & Execution Order

- Phase 1 (Setup) → Phase 2 (Foundational) → User Stories in priority order (Phase 3 → 4 → 5) → Phase 6 (display) → Phase 7 (polish)
- Phase 4 (US2) builds directly on Phase 3 (US1)'s `CommissionCalculationService`; it cannot start first
- Phase 5 (US3) depends only on Phase 2's `CommissionRateSelector` (T005) — it could technically run in parallel with Phase 3/4, but is sequenced last since it is P3
- Phase 6 depends on `Commission__c`/`Commission_Tier_Breakdown__c` being populated (Phase 3), but not on Phase 4/5
- Within Phase 1: T002, T003, T004 are parallel (different files, no shared dependency)
- Within Phase 2: T006 parallel with T007/T008; T008 parallel with T009/T010; T011 parallel with Phase 3 start

## Implementation Strategy

**MVP = Phase 1 + Phase 2 + Phase 3 (User Story 1)**. This alone delivers a correct single-deal commission calculation and is independently demonstrable. Phase 4 (User Story 2) is what actually proves the capstone's hard edge case and should not be skipped for the graded submission even though it is technically a P2 increment. Phase 5 and Phase 6 round out the spec's remaining acceptance criteria and the read-only display requirement.
