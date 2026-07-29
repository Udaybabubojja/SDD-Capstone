# Implementation Plan: Unified Case Management Workspace

**Branch**: `001-case-management-workspace` | **Date**: 2026-07-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-case-management-workspace/spec.md`

## Summary

Build a standalone Lightning application ("Support Operations Console") that gives support agents a single-screen workspace for a Case in context: case summary, customer info, SLA/milestone progress, related Tasks, email history, relevant Knowledge articles, and a recent activity feed — plus in-place actions (complete/reassign Task, send quick email reply, update Case status). The workspace is composed of a parent LWC orchestrating focused child LWCs, all backed by a single `CaseWorkspaceController` facade that delegates to a Service layer (split by concern: Case, SLA, Task, Email, Knowledge, Activity) over a Selector layer, over standard objects only (Case, Account, Contact, Task, EmailMessage, Knowledge, Entitlement, CaseMilestone, User, BusinessHours). Near-real-time refresh (FR-013) is driven by Change Data Capture rather than custom polling or Platform Events, keeping the implementation metadata-only and free of custom publish logic.

## Technical Context

**Language/Version**: Apex (Salesforce API v67.0, per `sfdx-project.json`), Lightning Web Components (LWC, ECMAScript per LWC compiler), SOQL/SOSL

**Primary Dependencies**: Salesforce Lightning Platform standard libraries — `lightning/uiRecordApi` (LDS), `lightning/empApi` (Change Data Capture subscription), `lightning-datatable`/`lightning-record-edit-form`/base Lightning components, standard Entitlement Management engine, standard Knowledge (SOSL), `Messaging.SingleEmailMessage`

**Storage**: Standard Salesforce objects only (Case, Account, Contact, Task, EmailMessage, Knowledge/KnowledgeArticleVersion, Entitlement, CaseMilestone, BusinessHours, User) — no custom objects/fields

**Testing**: `sfdx-lwc-jest` for LWC unit tests (existing `jest.config.js`), Apex unit tests (`Test.startTest`/`System.assert*`, ≥75% org-required coverage) for Controllers/Services/Selectors, manual validation via `quickstart.md` scenarios

**Target Platform**: Salesforce Lightning Experience (desktop web), delivered as a Custom Application + App Page

**Project Type**: Salesforce DX single-package project (`force-app` as the sole package directory per `sfdx-project.json`)

**Performance Goals**: Full workspace context visible within 5s of Case selection (SC-001); underlying-data changes reflected within a few seconds without manual refresh (SC-006); in-place actions completable in under 15s (SC-007)

**Constraints**: Standard objects only, no custom objects without explicit approval (FR-008); no manual post-deploy configuration beyond enabling Entitlement Management (FR-011); all sections must respect running-user FLS/sharing and degrade gracefully rather than error (FR-009, FR-010); no Einstein/AI, Omni-Channel, Service Cloud Voice, Agentforce, or CRM Analytics features (CLAUDE.md constraints)

**Scale/Scope**: Single Case in context per workspace session; related lists (Tasks, Emails, Activity, Knowledge) paginated at a bounded page size rather than loaded in full

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

`.specify/memory/constitution.md` is an unratified template (placeholders only) — there are no project-specific gates defined there yet. In its absence, this plan is checked against `CLAUDE.md`'s "Project Architecture," "Project Constraints," and "Project Decisions" sections, which function as the project's binding architectural rules:

| Rule (from CLAUDE.md) | Status | How this plan satisfies it |
|---|---|---|
| Layered architecture: LWC → Apex Controllers → Service Layer → Selector Layer → Standard Objects | PASS | The single `CaseWorkspaceController` facade (`contracts/apex-controllers.md`) contains no query/DML logic itself — every method delegates to a Service class, which delegates to a Selector class; no LWC issues SOQL/DML directly |
| Standard Salesforce objects preferred; no custom objects without approval | PASS | `data-model.md` uses only Case, Account, Contact, Task, EmailMessage, Knowledge, Entitlement, CaseMilestone, BusinessHours, User |
| Entitlement Management used for SLA tracking | PASS | SLA section reads `Entitlement`/`CaseMilestone` directly (research.md §3) rather than reimplementing SLA math |
| LWC for UI, Apex for business logic | PASS | See Project Structure below |
| Modular, reusable, loosely coupled components | PASS | Workspace decomposed into independently-loadable child LWCs, each calling its own subset of `CaseWorkspaceController` methods (backed by its own Service/Selector pair), coordinated via LMS + CDC rather than tight parent-child prop drilling for cross-updates |
| Deployable via Salesforce CLI | PASS | `quickstart.md` deploys entirely via `sf project deploy start` + one `sf org assign permset`; only Entitlement Management enablement remains manual (a documented, unavoidable platform exception) |
| No AI Recommendations / Omni-Channel / Service Cloud Voice / Agentforce / Einstein / CRM Analytics / unneeded external integrations | PASS | Knowledge matching uses SOSL (research.md §4), not Einstein; no other excluded capability is introduced |

No violations — Complexity Tracking table is not needed.

## Project Structure

### Documentation (this feature)

```text
specs/001-case-management-workspace/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md         # Phase 1 output (/speckit-plan command)
├── contracts/
│   └── apex-controllers.md  # Phase 1 output (/speckit-plan command)
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
force-app/main/default/
├── applications/
│   └── Support_Operations_Console.app-meta.xml
├── tabs/
│   └── Support_Operations_Console.tab-meta.xml
├── flexipages/
│   └── Support_Operations_Console.flexipage-meta.xml
├── permissionsets/
│   └── Support_Ops_Console_User.permissionset-meta.xml
├── objects/
│   └── (ChangeDataCaptureEnabledEntity entries for Case, Task, EmailMessage, CaseMilestone —
│        deployed as metadata rather than enabled manually in Setup, per research.md §2)
├── classes/
│   ├── controllers/
│   │   └── CaseWorkspaceController.cls        # single facade for all @AuraEnabled methods
│   │                                           # (search/select, summary, status update, SLA,
│   │                                           #  tasks, emails, knowledge, activity — each a
│   │                                           #  one-line delegation to the Service layer below)
│   ├── services/
│   │   ├── CaseService.cls
│   │   ├── SlaService.cls
│   │   ├── TaskService.cls
│   │   ├── EmailService.cls
│   │   ├── KnowledgeService.cls
│   │   └── ActivityService.cls
│   ├── selectors/
│   │   ├── CaseSelector.cls
│   │   ├── AccountContactSelector.cls
│   │   ├── TaskSelector.cls
│   │   ├── EmailMessageSelector.cls
│   │   ├── EntitlementMilestoneSelector.cls
│   │   └── KnowledgeArticleSelector.cls
│   └── dto/
│       └── (DTO/wrapper classes matching contracts/apex-controllers.md shapes)
└── lwc/
    ├── caseWorkspaceApp/         # app page root: case search/select + hosts caseWorkspace
    ├── caseWorkspace/            # parent: case context, CDC subscription, LMS coordination
    ├── caseSummaryPanel/         # FR-001, FR-002, FR-016 (status update)
    ├── slaProgressPanel/         # FR-003
    ├── relatedTasksList/         # FR-004, FR-014
    ├── emailHistoryPanel/        # FR-005, FR-015
    ├── knowledgeArticlesPanel/   # FR-006
    └── recentActivityFeed/       # FR-007

force-app/main/default/ (tests, colocated per SFDX convention)
├── classes/**/*Test.cls          # Apex unit tests per controller/service/selector
└── lwc/**/__tests__/*.test.js    # Jest unit tests per component
```

**Structure Decision**: Single SFDX package (`force-app`, the project's only `packageDirectory`). No frontend/backend split is applicable — Apex and LWC both live under the same package per standard Salesforce DX layout. Apex is organized into `controllers/services/selectors/dto` subfolders to make the mandated layered architecture explicit and enforceable in code review; LWC components are one-per-workspace-section to keep each independently loadable/testable per the spec's independently-testable user stories.

## Complexity Tracking

*No Constitution Check violations — table intentionally left empty.*
