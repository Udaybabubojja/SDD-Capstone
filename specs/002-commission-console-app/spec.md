# Feature Specification: Commission Console App (UI Extension)

**Feature Branch**: `002-commission-console-app`

**Created**: 2026-08-07

**Status**: Implemented — all 6 user stories built, deployed, and manually validated against a live org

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

### User Story 4 - Home Dashboard (Priority: P2)

A user opening the app should immediately see a personal greeting and a working list of the Opportunities they're dealing with, without having to navigate to the Opportunities tab first.

**Why this priority**: This is the app's actual landing experience (FR-001's "Home" tab) — without it, the app opens to an empty default Home page, undermining the whole point of a dedicated app.

**Independent Test**: Open the app; the Home tab shows a greeting and a table of the running user's Opportunities (Name, Account, Amount, Commission, Stage); clicking an Opportunity Name navigates to and opens that record on the Opportunities tab.

**Acceptance Scenarios**:

1. **Given** a user opens the app, **When** the Home tab loads, **Then** it shows a personal greeting and a table of that user's own Opportunities — never another user's.
2. **Given** the table is displayed, **When** the user clicks an Opportunity's Name, **Then** the Opportunities tab opens showing that specific record.
3. **Given** the table is displayed, **Then** Stage is shown as a read-only, color-coded status indicator (not an editable control) — status changes happen only from the record page (User Story 5), never from this table.

---

### User Story 5 - Themed Stage Progression (Priority: P2)

A user viewing an Opportunity wants to see and advance its sales stage using a visual, at-a-glance path — styled consistently with the rest of this app rather than the platform-default Path component.

**Why this priority**: Directly requested UI, and a natural pairing with the existing Commission Breakdown card on the same record page — but it's a visual/interaction layer over data that already exists (`Opportunity.StageName`), so it ranks alongside the other P2 stories rather than above the app container.

**Independent Test**: On an open Opportunity, the path shows every open (non-closed) stage up to and including the current one as connected arrow segments, plus a trailing "Closed" segment representing the close action; clicking the primary action advances to the next open stage, except from the last open stage, where it opens a choice popup instead of silently picking a closed stage; on a Closed Won/Lost Opportunity, the path shows that end state with a "Reopen" action instead.

**Acceptance Scenarios**:

1. **Given** an open Opportunity at a non-final open stage, **When** the record page loads, **Then** the path shows all open stages up to the object's current one as arrow segments, with prior stages checked and the current stage visually distinct, plus a trailing "Closed" segment.
2. **Given** an open Opportunity NOT at the last open stage, **When** the user clicks "Mark Stage as Complete," **Then** `StageName` advances to the next open stage in the picklist's defined order — never directly to a closed stage.
3. **Given** an open Opportunity AT the last open stage, **When** the user clicks the primary action (labeled "Close Opportunity"), **Then** a popup appears offering exactly two choices — the org's Closed Won and Closed Lost stage labels — and `StageName` is set to whichever the user picks; canceling the popup leaves `StageName` unchanged.
4. **Given** an open Opportunity NOT yet at the last open stage, **When** the user clicks the secondary "Close Early" action, **Then** the same choice popup appears, allowing the deal to close before reaching the final open stage.
5. **Given** a Closed Won or Closed Lost Opportunity, **When** the record page loads, **Then** the path shows that closed state (a single full-width segment, not a mid-pipeline view) with a single "Reopen Opportunity" action, and no "Mark Stage as Complete" control.
6. **Given** a Closed Opportunity, **When** the user clicks "Reopen Opportunity," **Then** `StageName` is set back to the org's first (default) open stage.

---

### User Story 6 - My Deals Reports (Priority: P3)

A user wants to see how their own pipeline is converting and how their commission has built up over the year, without leaving the app or building a report themselves.

**Why this priority**: Valuable but the narrowest-scoped and most "nice to have" of the six stories — informational only, no write behavior, additive to everything else.

**Independent Test**: Open the Reports tab; see a win-rate indicator (Won vs. Lost count, this user's Opportunities only), a Commission by Month bar chart, and a Commission by Tier bar chart, each reflecting only the running user's own data for the current calendar year.

**Acceptance Scenarios**:

1. **Given** a user has both Closed Won and Closed Lost Opportunities this year, **When** they open Reports, **Then** the win-rate indicator shows the correct Won/Lost counts and percentage, scoped to their own records only.
2. **Given** a user has zero Closed Won/Lost Opportunities this year, **When** they open Reports, **Then** the win-rate indicator shows 0/0 without erroring (consistent with User Story 3's zero-deals handling).
3. **Given** a user has commission earned across several months this year, **When** they view Commission by Month, **Then** each month's bar reflects the sum of `Commission__c` for that user's Opportunities Closed Won in that month.
4. **Given** a user has commission earned across multiple tiers this year, **When** they view Commission by Tier, **Then** each tier's bar reflects the sum of that tier's slice (from `Commission_Tier_Breakdown__c`) across all of that user's Opportunities Closed Won this year.

### Edge Cases (Home Dashboard, Stage Progression, Reports)

- Home table with zero Opportunities: shows an empty state, not an error.
- A user with no picklist value after the current Stage (i.e., already at the last non-closed stage): "Mark Stage as Complete" advances to that final open stage's natural next value per the org's picklist order; if the picklist itself has no further value defined, the control is disabled rather than erroring.
- "Reopen Opportunity" always targets the org's default (first) Stage picklist value, regardless of which stage the Opportunity was in before it closed — this is a deliberate simplification (see Assumptions), not an attempt to reconstruct prior history.
- Reports charts when the user has Opportunities but none Closed Won/Lost this year: win-rate shows 0/0; both bar charts show all-zero/empty series — none of this errors.
- Commission by Tier when a Closed Won Opportunity's `Commission_Tier_Breakdown__c` is null or blank (e.g., pre-existing data from before specs/001 existed): contributes nothing to any tier's total, not an error, consistent with specs/001's own null-handling precedent.
- A user with `prefers-reduced-motion` enabled at the OS/browser level: the close celebration/acknowledgment animation (FR-016) MUST NOT play at all, not merely play a reduced version.
- The record header (highlights) MUST reflect the same theme as the rest of this app rather than the platform-default highlights panel styling (FR-017).

## Requirements _(mandatory)_

### Functional Requirements

- **FR-001**: System MUST provide a dedicated Lightning App ("RevOps Commission Console") distinct from the standard Sales app, containing at least an Opportunities tab.
- **FR-002**: The existing `commissionBreakdown` component MUST gain a manual refresh affordance (an icon-only control, not a labeled button) that re-invokes its wired data source without a full page reload, and MUST auto-update whenever any component on the page changes the underlying record (revised: implemented via a direct `lightning/uiRecordApi` `getRecord` wire on the record's own fields, not the original Apex-wire design — see plan.md's revised design decision).
- **FR-003**: The refresh affordance MUST disable itself while a refresh is in flight.
- **FR-004**: A new read-only summary view MUST show the running user's total `Commission__c` and count of Closed Won Opportunities for the current calendar year.
- **FR-005**: The summary view's calendar-year window MUST match specs/001's definition (Jan 1–Dec 31) exactly.
- **FR-006**: The summary view MUST always reflect the running user's own data; it is not parameterized to view another user's totals.
- **FR-007**: No new Salesforce object, standard or custom, is introduced. The existing commission calculation trigger (`OpportunityCommissionTrigger`), its handler (`OpportunityCommissionTriggerHandler`), the service (`CommissionCalculationService`), both selectors (`CommissionRateSelector`, `ClosedWonRevenueSelector`), and every existing test class for these (specs/001) remain functionally unchanged — this feature adds new files; it does not edit any of them.
- **FR-008**: The Home tab MUST display a personal greeting and a table of the running user's own Opportunities (Name, Account, Amount, Commission, Stage), scoped the same way as FR-006 (own data only).
- **FR-009**: The Home table's Stage column MUST be read-only; no control in that table may change `StageName`. Clicking an Opportunity's Name MUST navigate to and open that record on the Opportunities tab.
- **FR-010**: The Opportunity record page MUST show a themed, arrow/chevron-style stage-progression control (not the standard Path component) displaying every open stage (revised: not only those up to current — an early-pipeline deal with only 1-2 stages shown rendered as a small number of oversized segments, unlike the standard Path's consistently-sized segments; a real defect caught by using the component against the org's actual multi-stage picklist), with prior open stages marked complete and the current stage visually distinct.
- **FR-011**: The stage-progression control MUST support advancing to the next open stage ("Mark Stage as Complete"), reopening a closed Opportunity back to the org's default open stage ("Reopen Opportunity"), and closing the Opportunity — each via a real `StageName` update, not a display-only mock.
- **FR-011a**: Closing an Opportunity (whether triggered from the last open stage's primary action or an earlier stage's "Close Early" action) MUST present a choice between the org's Closed Won and Closed Lost stage values via a popup, rather than silently advancing into a closed stage — canceling the popup MUST leave `StageName` unchanged.
- **FR-012**: On a Closed Won or Closed Lost Opportunity, the stage-progression control MUST show that closed end state and only the "Reopen Opportunity" action — never "Mark Stage as Complete" alongside a closed state.
- **FR-013**: The Reports tab MUST show, scoped to the running user's own Opportunities for the current calendar year: a Won-vs-Lost win-rate indicator, a Commission by Month bar chart, and a Commission by Tier bar chart.
- **FR-014**: Every Reports tab visualization MUST handle a zero-data state (no matching Opportunities) by rendering as empty/zero, never as an error.
- **FR-015**: The Opportunity record page MUST show a themed Details section for viewing and editing standard Opportunity fields (Account, Owner, Amount, Close Date, Stage, Type), visually consistent with the rest of this app rather than left as unthemed default styling.
- **FR-016**: Immediately after a user closes an Opportunity from the stage-progression control, System MUST play a brief, full-viewport visual acknowledgment distinct for each outcome (a celebratory effect for Closed Won, a calmer/muted effect for Closed Lost) — but only as a direct result of that save action, never merely from loading a page for an Opportunity that was already closed earlier.
- **FR-017**: The Opportunity record page's header (highlights) MUST be a themed component consistent with the rest of this app, not the platform-default highlights panel.

### Key Entities

- **Opportunity**: read-only source of `Commission__c` for the per-record breakdown, the summary aggregate, the Home table, and the Reports charts; read-write source of `StageName` for the stage-progression control (User Story 5) — the only field this feature writes to, and only via the same update path a user could otherwise perform through the standard UI.
- No new entities; no new fields.

## Success Criteria _(mandatory)_

### Measurable Outcomes

- **SC-001**: A user can navigate to commission-related work through a dedicated app without passing through the standard Sales app first.
- **SC-002**: A user can get current commission data on an Opportunity after an external change, without a page reload, in one click.
- **SC-003**: A user can answer "how much commission have I earned this year, and from how many deals" without opening a report or any individual Opportunity record.
- **SC-004**: A user can see their own open pipeline and jump into any record from the app's Home tab in two clicks or fewer (open app → click Opportunity Name).
- **SC-005**: A user can advance, lose, or reopen a deal's stage from the themed path without navigating to the Details section at all.
- **SC-006**: A user can answer "what's my win rate, and where does my commission actually come from (which months, which tiers)" without leaving the app.

## Out of Scope

- Any change to how commission is calculated (specs/001 is untouched).
- Any new object, field beyond what's needed for display (no new persisted fields — the summary tile is computed on read, not stored).
- Manager/team rollups (the summary tile and the Reports tab are strictly "my own" data).
- Editing tier configuration from within this app (that remains Setup → Custom Metadata Types, per specs/001).
- Reconstructing an Opportunity's actual prior stage history for "Reopen" — it always returns to the default open stage (see Assumptions), not wherever it was before closing.
- Real Salesforce Report/Dashboard objects — the Reports tab is a custom LWC view backed by Apex aggregates, not native Salesforce Reports (a deliberate choice; see plan.md).
- Any inline-edit capability on the Home table itself (explicitly removed per review feedback) — all edits happen on the record page.

## Assumptions

- "Calendar year" matches specs/001's definition exactly, for consistency.
- The summary aggregate is computed on-demand via Apex (a `SUM`/`COUNT` SOQL aggregate), not cached or pre-computed, since Closed-Won volume for a single rep in a year is small enough that this has no realistic performance concern.
- The existing `CommissionBreakdownController` and its DTO are left completely untouched (per the strengthened FR-007) — the summary aggregate is served by a new, separate `MyCommissionSummaryController` rather than by adding a second method to the existing controller, so 001's LWC contract, its Apex controller, and its tests remain valid and unmodified with zero risk of an unrelated change affecting them.
- "Reopen Opportunity" targets the org's default (first) Stage picklist value rather than any form of history reconstruction — Opportunity field history isn't guaranteed to be enabled or retained, so this is the only reliable, always-available target.
- "Mark Stage as Complete" advances through the Stage picklist's admin-defined order (the same order the standard Path component itself uses), not a hardcoded list of stage names, so the control keeps working if an admin edits the picklist.
- Win-rate, Commission by Month, and Commission by Tier are all computed on-demand via Apex aggregate queries (no caching, no scheduled pre-computation) — same performance reasoning as the summary tile above.
- Commission by Tier is computed by parsing each qualifying Opportunity's `Commission_Tier_Breakdown__c` JSON in Apex and summing by tier number — it reads the same data specs/001 already persists; it does not re-run or duplicate the graduated calculation itself.
