# Implementation Plan: Commission Console App (UI Extension)

**Branch**: `002-commission-console-app` | **Date**: 2026-08-07 | **Spec**: [spec.md](./spec.md)

## Summary

A UI-only extension on top of specs/001-commission-calculation-engine: a dedicated Lightning App, the already-real (retrieved, not hand-authored) Opportunity record page, a `refreshApex`-driven refresh affordance on the existing `commissionBreakdown` LWC, and one new read-only "My Commission This Year" summary LWC backed by a new lightweight Apex aggregate method. No trigger, service, or selector logic from 001 is touched.

## Technical Context

**Language/Version**: Apex + LWC, Salesforce API v67.0.

**Primary Dependencies**: Existing `Opportunity.Commission__c` (from 001). No new objects or fields.

**Storage**: N/A — read-only aggregate, computed on demand.

**Testing**: Apex unit tests for the new aggregate controller method (own-user scoping, zero-deals case, calendar-year boundary). LWC behavior (refresh button disables while in flight, error state on failure) is covered by manual quickstart validation, consistent with 001's LWC testing scope (Apex is unit-tested; LWC interaction is validated manually per this project's established pattern).

**Target Platform**: Same `CapstoneProject` Developer Edition org.

**Project Type**: Same single SFDX package.

**Constraints**: Must not modify `OpportunityCommissionTrigger`, `OpportunityCommissionTriggerHandler`, `CommissionCalculationService`, `CommissionRateSelector`, or `ClosedWonRevenueSelector` — this is additive UI only.

## Constitution Check

Checked against `CLAUDE.md` (same governance as 001; still no ratified `.specify/memory/constitution.md`).

| Gate                                              | Status   | Notes                                                                                                                                                                                                             |
| ------------------------------------------------- | -------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Standard objects preferred; no new custom objects | **PASS** | Zero new schema of any kind.                                                                                                                                                                                      |
| Layered architecture                              | **PASS** | New summary tile follows LWC → Apex Controller → Selector (reuses `ClosedWonRevenueSelector`'s pattern for the aggregate query, doesn't duplicate SOQL).                                                          |
| `with sharing` by default                         | **PASS** | New `MyCommissionSummaryController` is `with sharing` — a rep must only ever see their own data (FR-006), which sharing enforcement reinforces at the query level, not just by hardcoding `UserInfo.getUserId()`. |
| Bulkification / no SOQL in loops                  | **N/A**  | Single aggregate SOQL per call; no loop.                                                                                                                                                                          |
| `NavigationMixin` for LWC navigation              | **N/A**  | Neither the refresh button nor the summary tile navigates anywhere.                                                                                                                                               |
| Don't recreate existing Salesforce features       | **PASS** | A branded Lightning App is standard App Builder usage, not a reimplementation of anything Salesforce already provides out of the box for this specific purpose.                                                   |

**Design decision — extend `CommissionBreakdownController` vs. new controller for the summary tile**:

The per-record breakdown (`getCommissionBreakdown(Id opportunityId)`) and the summary aggregate (`getMyCommissionSummary()`) have different callers, different cardinalities (one record vs. all of the running user's records), and different cacheability characteristics. Rather than overload one controller with two unrelated shapes, the summary lives in its own class (`MyCommissionSummaryController`), keeping 001's controller and its existing test class completely untouched — satisfying the "don't touch 001's logic" constraint literally, not just in spirit.

**Design decision — `refreshApex`, not a re-`@wire` or manual imperative re-fetch**:

`refreshApex(this.wiredResult)` is the standard, documented LWC mechanism for invalidating a `@wire` cache on demand — it's the smallest, most idiomatic change to the existing component (store the wire result reference, add a button, call `refreshApex`), versus converting the component to imperative Apex calls (larger diff, loses the automatic reactivity `@wire` gives for free on `recordId` changes).

**Design decision (revised) — `commissionBreakdown` wires `lightning/uiRecordApi getRecord` directly, not the specs/001 Apex controller**:

The original FR-002/003 plan (above) added a manual refresh button on top of the existing `CommissionBreakdownController` Apex wire. Real usage surfaced a gap the initial design missed: a custom Apex wire has no way to know the record changed when a _different_ component on the same page (e.g. `stagePath`) updates it via `updateRecord` — so the breakdown only ever updated on a manual click, even right after advancing the stage on the very same page. Lightning Data Service's `getRecord` wire does not have this gap: any `updateRecord` call against a given record Id invalidates _every_ wired `getRecord` consumer of that Id on the page, regardless of which fields each consumer requested individually. Re-wiring `commissionBreakdown` directly to `Opportunity.Commission__c` and `Commission_Tier_Breakdown__c` (parsing the breakdown JSON client-side, which is safe since both fields are already readable per the FLS grant in `Commission_Engine_Access`) gets automatic reactivity to any on-page change for free, while `refreshApex` on that same wired result still covers the one case LDS can't see - the record changing in a different browser session. `CommissionBreakdownController` (specs/001) is left deployed and its own tests untouched (not in FR-007's explicitly-protected list, but not deleted either - it remains valid, tested, unused-by-this-component infrastructure rather than something torn out).

**Design decision (revised) — muted navy/gold palette, not vibrant cobalt/tangerine**:

The initially-approved "vibrant modern SaaS" direction (bright cobalt blue, orange, gradient-filled cards) read as visually loud in actual sustained use — real feedback was that it strained the eyes and that the gradient-filled Commission Breakdown card looked like a floating pop-up rather than part of the page. Replaced with a calmer "royal" palette (deep navy `#1F2A56`/`#141B3D`, muted gold `#A9812E` as the sole accent, softer warm-gray surfaces) applied consistently across all six components via each component's existing `:host` CSS custom properties — no structural changes were needed to apply the new palette, only the token values. Card backgrounds moved from full gradient fills to flat white/bordered cards with a single 3px gold accent bar, removing the "popup" appearance.

**Design decision — arrow/chevron path with a close-choice popup, not two always-visible buttons**:

The original "Mark Stage as Complete" / "Mark as Closed Lost" pairing (two always-present buttons) risked silently advancing an Opportunity from its last open stage into whichever closed value happened to be "next" in picklist order, without the user consciously choosing Won vs. Lost. Redesigned so the primary action only ever advances between _open_ stages; reaching the last open stage (or explicitly choosing "Close Early" from any earlier stage) opens a dedicated popup (`closeOpportunityModal`, built on the platform's `lightning/modal` base module) presenting exactly two choices. `lightning/modal` was used over a hand-built fixed-position overlay specifically because a custom overlay risks being clipped by a parent container's `overflow` styling inside a Lightning page region — the platform's modal API renders in a portal specifically to avoid that class of bug.

**Design decision — a real `opportunityDetails` component wraps `lightning-record-form`, not a hand-built edit form**:

An earlier UI mockup showed a fully custom hover-to-edit card with per-field pencil icons and a manual Save/Cancel footer. Building that as real, working Apex-backed CRUD would duplicate validation, required-field enforcement, and error handling the platform's own `lightning-record-form` already provides correctly out of the box. `lightning-record-form` (in its default view mode) already renders exactly the described interaction — read-only fields with a pencil affordance on hover, and clicking any one switches the whole form to edit mode with real Save/Cancel — so `opportunityDetails` wraps it in this app's themed card chrome (header, gold accent bar) rather than reimplementing what the platform already does correctly. This trades a small amount of pixel-level control (the native form's internal field layout isn't fully restylable) for guaranteed-correct save/validation behavior with no new Apex.

**Design decision — plain text glyphs (not `lightning-icon`) for the path's check/X marks**:

`lightning-icon`'s fixed color variants (`inverse`, `success`, etc.) can't be tuned to match this app's exact custom palette, and a white (`inverse`) checkmark on the "done" stage segments' light-green background read as low-contrast in real use — a genuine, reported readability defect, not a taste preference. Replaced with plain `✓`/`✕` text glyphs that inherit `currentColor` from their parent segment automatically, so the mark is always exactly the same color as its segment's own text in every context (dark green on light-green "done" segments, white on the solid Closed Won/Lost banner) with zero per-context special-casing.

**Design decision — show every open stage always, and drop the arrow tip on the single closed-state segment**:

Two related, both real-usage-caught defects: (1) showing only stages up to current meant an early-pipeline deal rendered as one or two oversized segments splitting the whole width, unlike the standard Path's consistently-sized segments (fixed by always rendering every open stage plus the trailing "Closed" affordance, regardless of current position); (2) the single full-width Closed Won/Lost state kept the chevron's arrow-tip shape, which reads as "pointing toward something further" even though nothing follows a closed deal — fixed with a plain rounded-corner segment (`rcc-chevron-final`) used only for that one state.

**Design decision — a self-contained Canvas animation for the close celebration, not an external library**:

A brief, distinct visual acknowledgment on closing an Opportunity (confetti for Won, a muted radial pulse for Lost) was built as vanilla Canvas 2D drawing inside `stagePath` itself, triggered only from the success path of the `saveStage()` call that actually performed the close — not from the `getRecord` wire noticing an already-closed record, which would replay the animation on every page load of a closed deal. No external confetti library was considered: LWC's CSP blocks third-party script/CDN loading, and a ~40-line self-contained Canvas routine is simpler than working around that restriction. `prefers-reduced-motion` is checked before starting the animation at all (skipped entirely, not merely toned down), per FR-016's edge case.

**Design decision — a themed `opportunityHighlights` component replacing the standard highlights panel**:

The platform-default highlights panel (the gray header bar with action buttons) was the one remaining unthemed element on the record page after `stagePath`, `commissionBreakdown`, and `opportunityDetails` were all re-themed — leaving it as-is would have made the page read as an inconsistent patchwork. `opportunityHighlights` reads the same core fields (Name, Account, Amount, Close Date, Owner, Stage) via a single `getRecord` wire (including the related `Account.Name`/`Owner.Name` fields, which the UI API supports directly via dot-notation schema imports) and renders them in the app's own gradient-header style, with `NavigationMixin` for the Account link per CLAUDE.md's LWC navigation convention.

**Design decision — real SLDS icons (`lightning-icon`/`lightning-button` icons) instead of Unicode glyph characters**:

The first pass of every themed component (`commissionBreakdown`, `myOpportunitiesHome`, `myDealsReports`, `stagePath`) used Unicode symbol characters (e.g. `&#9682;`, `&#10003;`) inside plain `<span>` icon badges to match the UI mockup's static HTML quickly. In the real deployed org this rendered inconsistently and looked like a floating, off-system element rather than a native Salesforce control. Replaced with `lightning-icon` (for static icons) and `lightning-button`'s built-in `icon-name` (for the refresh/mark-stage/reopen actions), which guarantees correct, theme-consistent SVG rendering via the platform's own icon set, and dropped the custom drop-shadow "floating pill" button styling in favor of flatter, standard button variants (`brand`, `inverse`, `destructive-text`).

**Design decision — Home table via a dedicated Apex selector/controller, not `getListUi`**:

The UI API's `getListUi`/`lightning-datatable` combination can render an Opportunity list without any custom Apex, but its view-scoping (which list view, which fields) is org-configuration-dependent and harder to guarantee matches spec.md's exact "my own Opportunities, these five columns, read-only Stage" requirement across any org state. A small dedicated selector (`MyOpenOpportunitiesSelector`) keeps this feature's data access consistent with the rest of the app's Controller → Selector layering and makes the exact shape unit-testable in Apex, rather than relying on runtime list-view configuration.

**Design decision — Stage progression via `lightning/uiRecordApi` + `lightning/uiObjectInfoApi`, not custom Apex**:

Advancing/losing/reopening a stage is a single-field `StageName` update and a picklist-order lookup — both are already first-class Lightning Data Service capabilities (`updateRecord`, `getPicklistValues`, `getObjectInfo`). Using them directly from the `stagePath` LWC means zero new Apex for this story, automatic cache consistency with any other component viewing the same record (including the existing `commissionBreakdown` card on the same page), and no risk of duplicating validation logic the platform already enforces on `StageName` writes. A custom Apex path was considered and rejected specifically because it would have to reimplement picklist-order lookup that `getPicklistValues` already provides correctly, including respecting record-type-specific picklist values if the org ever adds them.

**Design decision — Reports tab as a custom LWC + Apex aggregates, not native Salesforce Reports**:

A real Salesforce Report/Dashboard was considered (and was the original assumption in earlier discussion) but rejected for this implementation: Report metadata is data-dependent (a Report references a Report Type and folder that must already exist correctly in the target org) and, per specs/001's Durable Fixes Log entry on FlexiPage template guessing, this project has already hit real cost from hand-authoring complex metadata that turned out to reference something that didn't exist in the org. A custom LWC backed by Apex aggregate queries (`MyDealsReportsSelector`) is fully self-contained, deploys with zero dependency on pre-existing Report/folder state, and is unit-testable the same way every other piece of business logic in this project is.

## Project Structure

```text
force-app/main/default/
├── applications/
│   └── RevOps_Commission_Console.app-meta.xml       # MODIFIED - adds Home and Reports tabs
├── tabs/
│   └── My_Deals_Report.tab-meta.xml                   # NEW custom tab hosting the Reports LWC page
├── flexipages/
│   ├── Opportunity_Record_Page.flexipage-meta.xml     # RETRIEVED real page (from specs/001 gap fix)
│   ├── RevOps_Console_Home.flexipage-meta.xml         # RETRIEVED after App Builder creation (Home page)
│   └── My_Deals_Report_Page.flexipage-meta.xml        # RETRIEVED after App Builder creation (App page)
├── classes/
│   ├── MyCommissionSummaryController.cls              # NEW - with sharing, one aggregate SOQL
│   ├── MyCommissionSummaryControllerTest.cls
│   ├── MyOpenOpportunitiesSelector.cls                 # NEW - with sharing, Home table data
│   ├── MyOpenOpportunitiesController.cls
│   ├── MyOpenOpportunitiesControllerTest.cls
│   ├── MyDealsReportsSelector.cls                      # NEW - with sharing, win-rate + 2 aggregates
│   ├── MyDealsReportsController.cls
│   └── MyDealsReportsControllerTest.cls
└── lwc/
    ├── commissionBreakdown/                            # MODIFIED - adds refresh button + refreshApex, restyled
    ├── myCommissionSummary/                            # NEW - summary tile
    ├── myOpportunitiesHome/                             # NEW - greeting + read-only Opportunities table
    ├── stagePath/                                       # NEW - themed arrow-path stage progression (UI API, no Apex)
    ├── closeOpportunityModal/                            # NEW - lightning/modal Closed Won/Lost choice popup
    ├── opportunityDetails/                               # NEW - themed wrapper around lightning-record-form
    ├── opportunityHighlights/                             # NEW - themed record header (replaces standard highlights panel)
    └── myDealsReports/                                  # NEW - win-rate meter + 2 bar charts
```

## Manual Validation

Beyond the Apex unit tests (aggregate controller logic), the following must be walked through by hand in `CapstoneProject` before this is considered done, since App/FlexiPage/Permission Set behavior is not exercised by Apex tests:

1. **App Launcher check**: open the App Launcher, search "RevOps Commission Console," open it, and confirm it lands on the Home tab with the app's own branding/icon visible in the nav bar — not a generic/default app shell. This directly validates spec.md User Story 1's acceptance scenario.
2. Confirm the retrieved `Opportunity_Record_Page` renders correctly when opened from within the new app (not just from the standard Sales app), since FlexiPage assignment can be app-specific.
3. Confirm the refresh button and summary tile are both visible to a non-admin-equivalent user if one exists in the org (see Risks below on Permission Set assignment); if only a single admin user exists in this trial org, note that as a known validation limitation rather than skipping the check silently.
4. **Home dashboard**: confirm the greeting renders, the Opportunities table shows only the running user's own records, Stage renders as a read-only chip (no editable control anywhere in that table), and clicking a Name navigates to and opens that record on the Opportunities tab.
5. **Stage progression**: on an open Opportunity, click "Mark Stage as Complete" and confirm `StageName` actually advances (not just a visual change) by refreshing and re-checking; on a Closed Won/Lost Opportunity, confirm only "Reopen Opportunity" is shown, and confirm clicking it actually sets `StageName` back to the default open stage.
6. **Reports tab**: with at least one Closed Won and one Closed Lost Opportunity for the running user, confirm the win-rate indicator's counts match a manual count; confirm the two bar charts' values match a manual sum of `Commission__c` (by month) and the tier breakdown JSON (by tier) for that user's Closed Won Opportunities this year.

## Risks & Mitigations

| Risk                                                                                                                                                                                                                         | Why it matters                                                                                                                                                                                                                                                                                          | Mitigation                                                                                                                                                                                                                                                                                                                |
| ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Lightning App visibility**: a new Custom Application is not automatically visible to any profile/user until assigned.                                                                                                      | The app could deploy successfully but be invisible in the App Launcher, silently failing spec.md SC-001 despite a "successful" deploy.                                                                                                                                                                  | Explicitly verify App Launcher visibility as a Manual Validation step (above), not just a successful `sf project deploy start`. If not visible, assign app access via a Permission Set (same mechanism already used in specs/001 for field-level security) rather than editing the System Administrator profile directly. |
| **FlexiPage activation**: deploying a FlexiPage does not automatically make it the active page for the object, an app, or a profile - activation/assignment is separate from the metadata existing.                          | The record page could deploy cleanly but users could still see the _old_ default Opportunity page, making User Story 2/3 changes invisible even though the code is correct.                                                                                                                             | Manual Validation step 2 (above) explicitly opens the page from within the new app to confirm activation, not just deploy success. If not active, activate it via Setup - Lightning App Builder - Activation, same as the one-time manual step already documented for specs/001.                                          |
| **Permission Set assignment**: specs/001 already hit a real FLS gap where a newly deployed field wasn't queryable until a Permission Set was deployed _and assigned_. The new summary controller/fields carry the same risk. | If any new Apex class or field this feature touches isn't covered by an assigned Permission Set (or isn't otherwise accessible), users will see empty/error states that look like bugs but are actually access gaps - exactly the failure mode already diagnosed once in CLAUDE.md's Durable Fixes Log. | Reuse or extend the existing `Commission_Engine_Access` Permission Set for any new field-level access this feature needs, and explicitly re-verify with a query (as done in specs/001) rather than assuming a successful deploy implies visibility.                                                                       |
| **Hand-authored App/Home Page metadata**: specs/001 already lost time once to a hand-authored `FlexiPage` referencing a template that didn't exist. The new Home Page and Reports App Page carry the identical risk.         | Guessing a Lightning Page template name again risks repeating the exact diagnosed mistake in CLAUDE.md's Durable Fixes Log instead of learning from it.                                                                                                                                                 | Never hand-author these pages' XML. Create each one via Lightning App Builder in the org first (a short, explicit manual step, same pattern already proven for the Opportunity record page), then retrieve it with `sf project retrieve start` to get a verified, real template reference before committing it to source. |
| **`StageName` picklist order isn't guaranteed to match "logical" pipeline order** if an admin has reordered picklist values in Setup.                                                                                        | "Mark Stage as Complete" could advance to an org-admin-reordered "next" value that doesn't match the pipeline order this app's design assumed, surprising a user.                                                                                                                                       | Read the order directly from `getObjectInfo`/`getPicklistValues` (the same source of truth the standard Path component itself uses) rather than hardcoding a stage list, so the control is always correct for whatever order is actually configured - documented as an explicit Assumption in spec.md.                    |

## Complexity Tracking

No Constitution Check violations - table intentionally omitted.
