# Feature Specification: Commission Console App (UI Extension)

**Feature Branch**: `002-commission-console-app`

**Created**: 2026-08-07

**Status**: Draft — awaiting review before implementation

**Input**: User request: extend the Tiered Commission Calculation Engine (specs/001-commission-calculation-engine) with a dedicated, branded app: a customized Opportunity layout, a smoother/refreshable version of the existing commission breakdown display, and a "My Commission This Year" summary tile — reusing existing data, no new objects.

## Relationship to specs/001-commission-calculation-engine

This is a **UI-only extension**, not a new business rule. It introduces zero new business logic: the graduated tiered calculation, the same-transaction bulk ordering, and the configuration-gap guard already built in 001 are untouched. This spec only covers presentation — a branded app container, a corrected/committed record page, a smoother version of the existing read-only component, and one new read-only aggregate view.

## User Scenarios & Testing _(mandatory)_

### User Story 1 - Dedicated App Container (Priority: P1)

A rep or RevOps admin wants to work with commission data inside a purpose-built app rather than the generic Sales app, so the commission tooling reads as a first-class capability, not an afterthought bolted onto Opportunities.

**Why this priority**: Everything else in this spec (the record page, the summary tile) needs somewhere to live. Without the app container, User Stories 2 and 3 are just loose components with no coherent entry point.

**Independent Test**: Open the App Launcher, find "RevOps Commission Console," open it, and land on an Opportunities list view without navigating through the standard Sales app first.

**Acceptance Scenarios**:

1. **Given** the app is deployed and assigned, **When** a user opens the App Launcher and selects "RevOps Commission Console," **Then** they land in a dedicated app with its own icon/branding, containing at minimum an Opportunities tab.

---

### User Story 2 - Live-Refreshable Commission Breakdown (Priority: P2)

A user viewing an Opportunity has just changed something relevant elsewhere (e.g. an admin updated a tier rate, or the Opportunity's commission was recalculated by a bulk operation) and wants to see the up-to-date breakdown without a full page reload.

**Why this priority**: This is the "smooth UI" requirement made concrete — it's a real, valuable interaction improvement over the existing 001 component's wire-only (page-load-only) refresh behavior, but it enhances an existing capability rather than introducing a new one, so it's P2 relative to the app container existing at all.

**Independent Test**: On an Opportunity with a calculated commission, click a "Refresh" button on the component; while the underlying `@wire` cache is being re-fetched, a loading indicator is visible; the displayed numbers update to match the current persisted value without a full page reload.

**Acceptance Scenarios**:

1. **Given** the commission breakdown component is displayed on an Opportunity, **When** the user clicks "Refresh," **Then** the component calls `refreshApex` on its wired Apex result and shows a loading state until the fresh data returns.
2. **Given** the Apex controller's underlying data hasn't changed since the last fetch, **When** the user clicks "Refresh," **Then** the displayed values remain identical and no error is shown (a no-op refresh is not an error state).
3. **Given** the Apex call fails (e.g. network issue), **When** refresh is triggered, **Then** the component shows a clear error state and does not silently show stale data as if it were fresh.

---

### User Story 3 - "My Commission This Year" Summary Tile (Priority: P3)

A rep wants a quick, at-a-glance answer to "how much have I earned in commission so far this year, and from how many deals" without opening every Opportunity individually or running a report.

**Why this priority**: Genuinely useful but the narrowest-scoped of the three stories — it's a single read-only aggregate view, additive to (not required by) the other two.

**Independent Test**: As a user with at least one Closed Won Opportunity with a calculated commission this calendar year, open the summary tile (on an App Page or the app's Home tab) and see a total commission amount and a deal count that match a manual sum of that user's Closed Won Opportunities this year.

**Acceptance Scenarios**:

1. **Given** a user has 3 Closed Won Opportunities this calendar year with commissions of $1,500, $1,700, and $2,100, **When** they view the summary tile, **Then** it shows Total Commission $5,300 and Deal Count 3.
2. **Given** a user has zero Closed Won Opportunities this calendar year, **When** they view the summary tile, **Then** it shows Total Commission $0 and Deal Count 0, not an error or a blank state.
3. **Given** the running user is not the record owner of any relevant Opportunities (a manager, say), **When** they view the summary tile, **Then** it shows their _own_ totals as the running user, not another user's — this tile is always "my" commission, not a parameterized "whose" commission.

### Edge Cases

- Refresh button clicked multiple times in rapid succession: must not stack duplicate Apex calls indefinitely or produce a flickering/inconsistent UI — the button is disabled while a refresh is already in flight.
- Summary tile's aggregate must use the same "calendar year" definition as specs/001 (Jan 1–Dec 31), for consistency between the per-record breakdown and the aggregate total.
- The summary tile's total must reflect `Commission__c` as currently persisted (i.e., it reads the same field 001's trigger writes) — it does not re-run the graduated calculation independently, avoiding any risk of the aggregate and the per-record values disagreeing.
- An Opportunity counted in the summary aggregate (Closed Won, this calendar year, owned by the running user) but with a null `Commission__c` — e.g. it closed before specs/001 was deployed, so the trigger never ran for it — is treated as $0 toward the total, not an error and not excluded from the Deal Count.

## Requirements _(mandatory)_

### Functional Requirements

- **FR-001**: System MUST provide a dedicated Lightning App ("RevOps Commission Console") distinct from the standard Sales app, containing at least an Opportunities tab.
- **FR-002**: The existing `commissionBreakdown` component MUST gain a manual refresh affordance that re-invokes its wired Apex data via `refreshApex`, without a full page reload.
- **FR-003**: The refresh affordance MUST show a visible loading state while in flight and MUST disable itself to prevent concurrent duplicate calls.
- **FR-004**: A new read-only summary view MUST show the running user's total `Commission__c` and count of Closed Won Opportunities for the current calendar year.
- **FR-005**: The summary view's calendar-year window MUST match specs/001's definition (Jan 1–Dec 31) exactly.
- **FR-006**: The summary view MUST always reflect the running user's own data; it is not parameterized to view another user's totals.
- **FR-007**: No new Salesforce object, standard or custom, is introduced. The existing commission calculation trigger (`OpportunityCommissionTrigger`), its handler (`OpportunityCommissionTriggerHandler`), the service (`CommissionCalculationService`), both selectors (`CommissionRateSelector`, `ClosedWonRevenueSelector`), and every existing test class for these (specs/001) remain functionally unchanged — this feature adds new files; it does not edit any of them.

### Key Entities

- **Opportunity**: read-only source of `Commission__c` for both the per-record breakdown (existing) and the new summary aggregate.
- No new entities.

## Success Criteria _(mandatory)_

### Measurable Outcomes

- **SC-001**: A user can navigate to commission-related work through a dedicated app without passing through the standard Sales app first.
- **SC-002**: A user can get current commission data on an Opportunity after an external change, without a page reload, in one click.
- **SC-003**: A user can answer "how much commission have I earned this year, and from how many deals" without opening a report or any individual Opportunity record.

## Out of Scope

- Any change to how commission is calculated (specs/001 is untouched).
- Any new object, field beyond what's needed for display (no new persisted fields — the summary tile is computed on read, not stored).
- Manager/team rollups (the summary tile is strictly "my own" data).
- Editing tier configuration from within this app (that remains Setup → Custom Metadata Types, per specs/001).

## Assumptions

- "Calendar year" matches specs/001's definition exactly, for consistency.
- The summary aggregate is computed on-demand via Apex (a `SUM`/`COUNT` SOQL aggregate), not cached or pre-computed, since Closed-Won volume for a single rep in a year is small enough that this has no realistic performance concern.
- The existing `CommissionBreakdownController` and its DTO are left completely untouched (per the strengthened FR-007) — the summary aggregate is served by a new, separate `MyCommissionSummaryController` rather than by adding a second method to the existing controller, so 001's LWC contract, its Apex controller, and its tests remain valid and unmodified with zero risk of an unrelated change affecting them.
