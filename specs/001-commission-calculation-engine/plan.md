# Implementation Plan: Tiered Commission Calculation Engine

**Branch**: `001-commission-calculation-engine` | **Date**: 2026-08-05 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-commission-calculation-engine/spec.md`

## Summary

On Opportunity Closed Won, compute and persist `Commission__c` using a graduated tiered rate schedule (`Commission_Tier__mdt`, admin-editable) applied against the Opportunity Owner's cumulative calendar-year closed-won revenue. All logic is trigger-driven Apex: a single Opportunity trigger delegates to a handler, which delegates to a service that computes the graduated calculation and resolves same-rep, same-transaction ordering (spec FR-006/FR-006a), reading data exclusively through selector classes — consistent with this project's `LWC → Apex Controllers → Service Layer → Selector Layer → Standard Objects` layering, with the trigger handler standing in for the "Controller" entry point since there is no LWC-initiated write in this feature. A read-only LWC (Apex-controller-backed) displays the persisted tier breakdown on the Opportunity record page.

## Technical Context

**Language/Version**: Apex, Salesforce API v62.0 (per `sfdx-project.json`)

**Primary Dependencies**: Standard objects only — `Opportunity`, `User` (read-only, via `OwnerId`); one new Custom Metadata Type (`Commission_Tier__mdt`); one new field (`Opportunity.Commission__c`, plus a structured tier-breakdown field per FR-010 — see data-model.md). No external libraries, no Flow.

**Storage**: Salesforce Platform native storage (sObjects + Custom Metadata Type records, deployed as source).

**Testing**: Apex unit tests (`@isTest`, `Test.startTest()`/`Test.stopTest()`), run via `sf apex run test`. Bulk-context tests (200 Opportunities per invocation, including a same-rep-many-deals scenario) are mandatory given spec FR-006's cross-record, same-transaction ordering requirement.

**Target Platform**: Salesforce Lightning Platform, Developer Edition trial org (per `docs/Project_Overview` — no OmniStudio, no multi-currency, no custom Fiscal Year dependency by design).

**Project Type**: Single Salesforce DX package (`force-app/main/default`) — Apex automation plus one read-only LWC.

**Performance Goals**: Must complete within standard Apex trigger governor limits for a single Closed-Won save, including bulk saves up to 200 Opportunities in one operation (e.g., mass "Close Won" via a list-view bulk action or API batch).

**Constraints**: No custom objects beyond `Commission_Tier__mdt` (a Custom Metadata Type, not a custom object). Zero SOQL/DML inside per-record loops (CLAUDE.md Apex Engineering Conventions). No asynchronous processing — commission must be visible on the same record in the same transaction that closes it. Single currency only (spec Out of Scope).

**Scale/Scope**: One Opportunity trigger, one trigger handler class, one service class (calculation + ordering), two selector classes (same-rep same-year closed-won Opportunities; tier configuration), one Custom Metadata Type with 3 fields, two new Opportunity fields, one read-only LWC + one Apex controller class. No new custom objects, no ownership changes.

## Constitution Check

_GATE: Must pass before Phase 0 research. Re-check after Phase 1 design._

`.specify/memory/constitution.md` is still the unfilled template — this repo has not ratified a project-specific constitution. In its place, `CLAUDE.md`'s "Project Objectives," "Project Architecture," "Apex Engineering Conventions," and "Project Constraints" sections are the operative governance for this repo, so the gates below are checked against those instead.

| Gate (from CLAUDE.md)                                                                                          | Status             | Notes                                                                                                                                                                                                                                                                           |
| -------------------------------------------------------------------------------------------------------------- | ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Standard Salesforce objects preferred; no new custom objects without approval                                  | **PASS**           | Only new schema is `Commission_Tier__mdt` (Custom Metadata Type, not a custom object) plus two fields on Opportunity — pre-approved in `docs/Project_Overview`.                                                                                                                 |
| Layered architecture: LWC → Apex Controllers → Service Layer → Selector Layer → Standard Objects               | **PASS with note** | The write path (calculation) has no LWC/Controller caller — the Opportunity trigger handler is the entry point in its place. The read path (tier-breakdown display) does have a real Controller → Service → Selector chain. Both paths share the same Service/Selector classes. |
| Apex contains business logic (declarative config only via Custom Metadata Type)                                | **PASS**           | See "Architecture Decision" below — the graduated calculation and same-transaction ordering are implemented in Apex; only the rate table itself is declarative config.                                                                                                          |
| One trigger per object; handler dispatches to Service; Service reads only via Selector; zero SOQL/DML in loops | **PASS**           | See Project Structure below — enforced by class responsibilities, verified in code review at implementation gate.                                                                                                                                                               |
| `with sharing` by default; documented exception required otherwise                                             | **PASS with note** | `CommissionRateSelector` is declared `without sharing` with an inline comment, because it must read the org-wide tier configuration regardless of the running user's record-level access — configuration data, not user data. All other classes are `with sharing`.             |
| Any LWC navigation uses `NavigationMixin`                                                                      | **PASS**           | The tier-breakdown LWC does not navigate away from the record it's placed on in this feature's scope, so this gate has no applicable behavior to check — noted rather than silently omitted.                                                                                    |
| Do not recreate existing Salesforce features (Omni-Channel, CPQ/OmniStudio, Einstein, etc.)                    | **PASS**           | No CPQ, no OmniStudio, no forecasting/AI features introduced.                                                                                                                                                                                                                   |
| No unnecessary complexity / no invented business rules                                                         | **PASS**           | Every rule traces to an FR in spec.md; no additional fields, objects, or automation beyond FR-001–FR-010.                                                                                                                                                                       |

**Architecture decision — Flow vs. Apex (explicitly justified)**:

Apex was chosen over Record-Triggered Flow for this feature, for reasons specific to what this feature actually requires:

1. **Cross-record, same-transaction state is the crux of the feature, not an edge detail.** Spec FR-006 requires that when multiple same-rep Opportunities close Won in one transaction, each one's tier bracket must account for the others _within that same transaction_ — a genuinely stateful, ordered, in-memory calculation across the whole trigger batch (single query for each rep's prior cumulative total, then a running total maintained across the batch in a defined order). This is straightforward to write and unit-test precisely in Apex; Flow's per-record-with-collection-variables execution model has no clean equivalent to "maintain one running total across N records processed in a defined order within one bulk operation," and reproducing it would mean simulating a for-loop with Flow elements — a worse version of the same logic, not a simpler one.
2. **The calculation itself is graduated/marginal, not a single lookup.** FR-003 requires splitting one Opportunity's Amount across however many tiers it spans and summing the rate-weighted slices. This is a small, easily-unit-tested loop over a cached tier list in Apex; expressing "loop over N configuration rows, accumulate a weighted sum, stop early past the last matched tier" declaratively in Flow requires either a fixed unrolled set of Decision elements per tier (fragile if the tier count changes) or a Flow-in-a-loop-over-a-collection pattern that is materially harder to get right than the equivalent Apex `for` loop.
3. **Bulk correctness is load-bearing, not incidental.** This capstone's whole reason for existing is a bulk-transaction bug (two same-rep deals overpaid because each was calculated against a stale baseline). CLAUDE.md's Apex Engineering Conventions mandate bulk-safe, loop-free-SOQL selectors; Apex unit tests can directly assert exact commission amounts for a 200-record bulk scenario, which is the actual thing this feature must prove works.
4. **Fail-loud configuration gaps (FR-009) are simpler to express as an explicit `addError` in Apex** than as a Flow fault path that must be wired through every element that could hit the gap.
5. **CLAUDE.md's standing decision** ("Apex will contain business logic") already applies — this feature's logic (graduated calculation, cross-record ordering, configuration-gap guard) is business logic, not simple field-level automation, so no deviation from that standing decision is being proposed.

The calculation is implemented as a **before-update** (and before-insert, per FR-006a) check/calculation on the Opportunity trigger — before-save so `Commission__c` is set in the same DML as the Closed Won transition itself, with no second update statement and no risk of a partial/inconsistent save.

**Test approach**:

- Apex unit tests only (`sf apex run test`), organized one `*Test` class per production class (Handler, Service, both Selectors).
- Coverage target: org's standard 75% minimum, with the explicit goal of materially exceeding it on the Service class specifically, since that class carries all the business-rule risk.
- Required test scenarios, directly traceable to spec.md acceptance scenarios and edge cases:
  - Single deal within one tier (US1 AS1).
  - Single deal spanning two tiers, graduated split (US1 AS2).
  - Re-save of an already-Closed-Won Opportunity with no Amount/Stage change → no recalculation (US1 AS3).
  - Two same-rep Opportunities, same transaction, spanning a tier boundary between them → correct combined bracketing (US2 AS1).
  - Two different-rep Opportunities, same transaction → independent calculation (US2 AS2).
  - Three same-rep Opportunities, same transaction → generalizes beyond two (US2 AS3).
  - Tier rate change via CMDT → next Closed Won uses new rate (US3 AS1).
  - Configuration gap (no tier covers the rep's cumulative total) → save blocked with a clear error (US3 AS2).
  - Null/negative Amount treated as $0 (Edge Cases).
  - Direct insert-as-Closed-Won, single record and same-rep-bulk (Edge Cases, FR-006a).
  - Bulk test: 200 Opportunities, mixed reps, in one DML, asserting exact per-record commission.

## Project Structure

### Documentation (this feature)

```text
specs/001-commission-calculation-engine/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md        # Phase 1 output (/speckit-plan command)
├── checklists/
│   └── requirements.md  # Spec quality gate (already run and corrected)
└── tasks.md             # Phase 2 output (/speckit-tasks command — NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
force-app/main/default/
├── objects/
│   └── Opportunity/
│       └── fields/
│           ├── Commission__c.field-meta.xml            # NEW currency field — persisted commission
│           └── Commission_Tier_Breakdown__c.field-meta.xml  # NEW long text/JSON field — per-tier slice detail (FR-010)
├── objects/
│   └── Commission_Tier__mdt/
│       ├── Commission_Tier__mdt.object-meta.xml         # NEW Custom Metadata Type
│       └── fields/
│           ├── Ceiling__c.field-meta.xml                # Number; blank = unbounded top tier
│           └── Rate__c.field-meta.xml                   # Percent
├── customMetadata/
│   └── Commission_Tier.*.md-meta.xml                    # NEW tier rows (e.g. Tier_1, Tier_2, Tier_3)
├── triggers/
│   └── OpportunityCommissionTrigger.trigger              # NEW (before insert, before update)
├── classes/
│   ├── OpportunityCommissionTriggerHandler.cls           # NEW — dispatches to the service
│   ├── OpportunityCommissionTriggerHandlerTest.cls
│   ├── CommissionCalculationService.cls                  # NEW — Service: FR-001–FR-009 graduated calc + ordering
│   ├── CommissionCalculationServiceTest.cls
│   ├── ClosedWonRevenueSelector.cls                       # NEW — Selector: same-rep cumulative closed-won total
│   ├── CommissionRateSelector.cls                         # NEW — Selector: Commission_Tier__mdt lookup (without sharing, documented)
│   ├── CommissionBreakdownController.cls                  # NEW — Controller for the read-only LWC
│   └── CommissionBreakdownControllerTest.cls
└── lwc/
    └── commissionBreakdown/                               # NEW — read-only tier-breakdown display on the Opportunity page
        ├── commissionBreakdown.js
        ├── commissionBreakdown.html
        └── commissionBreakdown.js-meta.xml
```

**Structure Decision**: Single Salesforce DX package under `force-app/main/default` (per `sfdx-project.json`'s one `packageDirectories` entry). Apex-only write path (trigger → handler → service → selectors); one read-only LWC backed by its own thin Apex controller, reusing the same Service/Selector classes so calculation logic is never duplicated between the write and read paths.

## Complexity Tracking

_No Constitution Check violations — table intentionally omitted._
