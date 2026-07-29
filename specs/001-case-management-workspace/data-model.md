# Data Model: Unified Case Management Workspace

All entities are **standard Salesforce objects**. No custom objects or fields are introduced. This document maps each Key Entity from the spec to the standard fields/relationships the workspace reads or writes, and the validation rules that apply.

## Case

**Role**: The record in context for the entire workspace.

| Field                                                         | Usage                                               |
| ------------------------------------------------------------- | --------------------------------------------------- |
| `Id`, `CaseNumber`, `Subject`, `Status`, `Priority`, `Origin` | Case summary section (FR-001)                       |
| `AccountId`, `ContactId`                                      | Joins to Account/Contact for customer info (FR-002) |
| `CreatedDate`, `LastModifiedDate`                             | Recent activity feed (FR-007)                       |
| `Description`                                                 | Input to Knowledge SOSL relevance search (FR-006)   |

**Writes**: `Status` (FR-016, Case status update). Any other agent-visible field edits are out of scope for Phase 1.

**Validation**: Standard Case validation rules, required fields, and automation (workflow/flow) run unchanged on update. Status transitions are constrained only by what standard Case automation already enforces — the workspace does not introduce a new status state machine.

## Account

**Role**: Customer/company context, read-only.

| Field                            | Usage                                 |
| -------------------------------- | ------------------------------------- |
| `Id`, `Name`, `Phone`, `Website` | Customer information section (FR-002) |

**Relationship**: `Case.AccountId` → `Account`. Optional (Case may have no Account — Edge Case).

## Contact

**Role**: Customer/individual context, read-only.

| Field                          | Usage                                 |
| ------------------------------ | ------------------------------------- |
| `Id`, `Name`, `Email`, `Phone` | Customer information section (FR-002) |

**Relationship**: `Case.ContactId` → `Contact`. Optional (Case may have no Contact — Edge Case).

## Entitlement

**Role**: Defines the service commitment applied to the Case.

| Field                                   | Usage                         |
| --------------------------------------- | ----------------------------- |
| `Id`, `Name`, `Type`, `BusinessHoursId` | SLA context/labeling (FR-003) |

**Relationship**: `Case.EntitlementId` → `Entitlement`. Optional (Edge Case: no SLA active).

## CaseMilestone

**Role**: Tracks individual SLA milestones (e.g., First Response, Resolution) against the Case.

| Field                                                                                                       | Usage                                                       |
| ----------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| `Id`, `MilestoneTypeId`, `TargetDate`, `CompletionDate`, `IsCompleted`, `IsViolated`, `TimeRemainingInMins` | SLA progress state — on-track / at-risk / breached (FR-003) |

**Relationship**: `CaseMilestone.CaseId` → `Case` (one Case has many CaseMilestone records, one per applicable milestone type).

**Field note**: `TimeRemainingInMins` is a standard **String** field ("Time Remaining (Min:Sec)"), not numeric — it is surfaced to the UI as-is for display, not parsed for state logic. `IsViolated` is a standard Boolean the entitlement process engine sets when a milestone's target is missed.

**Derived state** (computed in the Service layer, not stored): `SlaState` = `Completed` (if `IsCompleted = true`); else `Breached` (if `IsViolated = true` or `TargetDate` is in the past); else `AtRisk` (if `TargetDate` is within a near-term threshold, e.g. 60 minutes — a documented simplification, since precise business-hours-aware "at risk" math is the entitlement engine's job, not something this feature reimplements); else `OnTrack`.

## BusinessHours

**Role**: Backing reference for how Entitlement/Milestone time calculations are computed by the platform. Not directly rendered; consumed indirectly through `CaseMilestone.TimeRemainingInMins`, which the platform already computes against the assigned `BusinessHours`.

## Task

**Role**: Follow-up work items related to the Case.

| Field                                                                                 | Usage                       |
| ------------------------------------------------------------------------------------- | --------------------------- |
| `Id`, `Subject`, `Status`, `Priority`, `OwnerId`, `ActivityDate` (due date), `WhatId` | Related Tasks list (FR-004) |

**Relationship**: `Task.WhatId` = `Case.Id`.

**Writes**: `Status` (mark complete, FR-014), `OwnerId` (reassign, FR-014).

**Validation**: Standard Task validation rules/automation run unchanged. `OwnerId` reassignment is limited to active Users the running user has visibility into (standard sharing/owner-change rules apply).

## EmailMessage

**Role**: Email correspondence history tied to the Case.

| Field                                                                                         | Usage                          |
| --------------------------------------------------------------------------------------------- | ------------------------------ |
| `Id`, `Subject`, `TextBody`/`HtmlBody`, `FromAddress`, `ToAddress`, `MessageDate`, `Incoming` | Email history section (FR-005) |

**Relationship**: `EmailMessage.ParentId` = `Case.Id` (and/or `RelatedToId` depending on org email-to-case configuration).

**Writes**: New `EmailMessage` created as a side effect of sending a quick reply (FR-015) via `Messaging.SingleEmailMessage`, associated back to the Case.

## Knowledge Article (KnowledgeArticleVersion / `*__kav`)

**Role**: Reference content surfaced as relevant to the Case.

| Field                                              | Usage                              |
| -------------------------------------------------- | ---------------------------------- |
| `Id`, `Title`, `UrlName`, `Summary`, `ArticleType` | Knowledge section listing (FR-006) |

**Relationship**: No hard foreign key to Case — matched at query time via SOSL relevance search against `Case.Subject`/`Case.Description`, scoped to `PublishStatus = 'Online'` articles the running user's Knowledge visibility allows.

## User

**Role**: The support agent operating the workspace; also the target of Task reassignment (FR-014).

| Field                    | Usage                                               |
| ------------------------ | --------------------------------------------------- |
| `Id`, `Name`, `IsActive` | Task owner display and reassignment picklist/lookup |

**Access control**: Every read/write above is executed in the running user's context (`WITH SECURITY_ENFORCED` / `Security.stripInaccessible`), so object/field/row-level security determines what each `User` actually sees or can change (FR-009, FR-017).

## Aggregate view model (assembled by the Service layer, not persisted)

The Apex service layer assembles a `CaseWorkspaceContext`-shaped response per section (summary, customer, sla, tasks, emails, knowledge, activity) so each LWC child component receives only the fields it needs, keeping the Selector layer (SOQL/SOSL) fully decoupled from the LWC-facing shape.
