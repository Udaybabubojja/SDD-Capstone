# Phase 0 Research: Unified Case Management Workspace

## 1. Standalone app hosting for the workspace

**Decision**: Build the workspace as a Lightning App (Custom Application) with a dedicated App Page ("Support Operations Console") containing a case search/select component plus the workspace component, added to the App Launcher. No override of the standard Case record page.

**Rationale**: FR-012 requires a standalone app the agent navigates to, decoupled from the standard Case record page. A Lightning App + App Page is the standard, fully metadata-deployable way to achieve this (`CustomApplication`, `FlexiPage`, `CustomTab` metadata types) with no manual Setup steps beyond assigning the app via a Permission Set (also deployable).

**Alternatives considered**:

- _Record page override on Case_: rejected — explicitly ruled out by the FR-012 clarification; would also conflict with users who still want the standard Case page.
- _Utility Bar component_: rejected — too small a form factor for the amount of information required (summary, SLA, tasks, emails, knowledge, activity).

## 2. Near-real-time refresh mechanism (FR-013, SC-006)

**Decision**: Use Change Data Capture (CDC) on Case, Task, EmailMessage, and CaseMilestone, consumed in the top-level `caseWorkspace` LWC via `lightning/empApi`. On a matching event for the case in context, the component calls `refreshApex` on the affected child's wired/imperative data. CDC entity enablement is captured as deployable `ChangeDataCaptureEnabledEntity` metadata (no manual Setup UI step required).

**Rationale**: The workspace's Case-context fields (via `lightning/uiRecordApi` `getRecord`) already refresh automatically through Lightning Data Service, but Tasks, EmailMessage history, SLA/Milestone data, and the activity feed are Apex-backed aggregations that LDS does not auto-refresh. CDC gives near-real-time change notification without polling, and — unlike Platform Events requiring a custom Apex publish trigger — CDC requires no custom publishing code, keeping the implementation aligned with "use standard objects, minimize manual configuration."

**Alternatives considered**:

- _Polling (setInterval + refreshApex)_: rejected as primary mechanism — wastes API calls, introduces a lag ceiling, and the user has already asked for "automatic near-real-time" behavior. May still be used as a low-frequency fallback safety net (see below).
- _Custom Platform Events published from Apex triggers on each object_: rejected — requires trigger-per-object custom publish logic, more moving parts and a custom event definition, when CDC gives equivalent visibility on standard objects out of the box.
- _Lightning Message Service (LMS) alone_: not a substitute — LMS is for cross-component messaging within a page, not for detecting server-side data changes; it is still used internally for the child components to request their own refresh once CDC or LDS reports a change.

**Fallback**: A conservative periodic reconciliation refresh (e.g., every 60s) is retained as a safety net in case a CDC event is missed, so SC-006 ("within a few seconds") is not solely dependent on CDC delivery.

## 3. SLA / Entitlement progress calculation

**Decision**: Read milestone completion/violation state directly from standard `CaseMilestone` fields (`CompletionDate`, `IsCompleted`, `TargetDate`, `TimeRemainingInMins`) joined to the parent `Entitlement`, rather than recomputing business-hours math in Apex.

**Rationale**: `CaseMilestone.TimeRemainingInMins` and `IsViolated`-equivalent state are already computed by the Entitlement Process engine using the assigned `BusinessHours`. Recomputing this in custom Apex would duplicate platform logic and risk drifting from the actual SLA engine's behavior — directly violates the "don't recreate Salesforce features that already exist" constraint.

**Alternatives considered**: Custom Apex business-hours math against `BusinessHours.isWithin()` — rejected as unnecessary; standard `CaseMilestone` fields already expose the needed state.

## 4. Knowledge relevance matching

**Decision**: Use a SOSL search (`FIND ... IN ALL FIELDS RETURNING Knowledge__kav` or the standard `Knowledge__kav`/`KnowledgeArticleVersion` object depending on org Knowledge configuration) driven by the Case's Subject and Description, executed server-side in Apex and returning the top N ranked matches.

**Rationale**: SOSL relevance ranking is the standard, non-AI mechanism for "find articles matching these terms," consistent with the project's explicit exclusion of Einstein/AI recommendation features.

**Alternatives considered**: Einstein Article Recommendations — explicitly out of scope per CLAUDE.md constraints (no Einstein functionality).

## 5. Quick email reply (FR-015)

**Decision**: Send the reply using `Messaging.SingleEmailMessage` with `setTargetObjectId`/`setWhatId` set to the Case's Contact/Case, invoked through an Apex service method that mirrors the standard "Email" quick action's behavior, resulting in a standard `EmailMessage` record associated with the Case (`RelatedToId`).

**Rationale**: This reuses the platform's built-in case-email association behavior rather than hand-rolling `EmailMessage` insert logic, keeping the feature aligned with standard Salesforce email-on-case semantics.

**Alternatives considered**: Directly inserting an `EmailMessage` record without using `Messaging.SingleEmailMessage` — rejected because it would not actually send an email, only simulate one, which fails Acceptance Scenario 2 of User Story 3 ("a new EmailMessage record ... using standard email-on-case capability").

## 6. Task actions: complete / reassign (FR-014)

**Decision**: Implement as targeted Apex DML (`UPDATE Task SET Status, OwnerId`) through the Task service/selector layers, executed with `WITH USER_MODE` (or `Security.stripInaccessible`) so FLS/permission failures surface as catchable exceptions (supports FR-017). (Originally scoped as `WITH SECURITY_ENFORCED`; a Phase 1 deployment validation dry-run confirmed that clause is fully removed on this org's API version, so all selectors use `WITH USER_MODE` instead — see Phase 1 gate-review fixes.)

**Rationale**: Small, targeted updates keep the action fast (supports SC-007's 15-second target) and let existing Task validation rules/automation run normally (supports FR-018's requirement to surface validation errors rather than bypass them).

## 7. Pagination / bounded data (Edge Cases, SC-004)

**Decision**: Cap each Apex-backed list (Tasks, Emails, Activity feed, Knowledge matches) at a fixed page size (e.g., 10-20 records) ordered most-recent-first, with a "Load more" affordance per section rather than a single shared pager across the whole workspace.

**Rationale**: Matches the edge case requirement ("paginate or limit... rather than loading unbounded data") while keeping each section independently scrollable/loadable, consistent with the workspace being composed of independently-loadable child components.

## 8. Constitution status

The project's `.specify/memory/constitution.md` has not been ratified (template placeholders only). In its absence, `CLAUDE.md`'s "Project Architecture," "Project Constraints," and "Project Decisions" sections are treated as the binding architectural rules for this plan (layered LWC → Apex Controller → Service → Selector → Standard Objects; standard objects only; no Einstein/Omni-Channel/Voice/Agentforce/CRM Analytics; SF CLI deployability).
