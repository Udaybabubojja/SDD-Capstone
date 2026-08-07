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

## Project Structure

```text
force-app/main/default/
├── applications/
│   └── RevOps_Commission_Console.app-meta.xml       # NEW Lightning App
├── flexipages/
│   └── Opportunity_Record_Page.flexipage-meta.xml     # RETRIEVED real page (replaces the dropped placeholder from 001)
├── classes/
│   ├── MyCommissionSummaryController.cls              # NEW - with sharing, one aggregate SOQL
│   └── MyCommissionSummaryControllerTest.cls
└── lwc/
    ├── commissionBreakdown/                            # MODIFIED - adds refresh button + refreshApex
    └── myCommissionSummary/                            # NEW - summary tile
        ├── myCommissionSummary.js
        ├── myCommissionSummary.html
        └── myCommissionSummary.js-meta.xml
```

## Manual Validation

Beyond the Apex unit tests (aggregate controller logic), the following must be walked through by hand in `CapstoneProject` before this is considered done, since App/FlexiPage/Permission Set behavior is not exercised by Apex tests:

1. **App Launcher check**: open the App Launcher, search "RevOps Commission Console," open it, and confirm it lands on an Opportunities list view with the app's own branding/icon visible in the nav bar — not a generic/default app shell. This directly validates spec.md User Story 1's acceptance scenario.
2. Confirm the retrieved `Opportunity_Record_Page` renders correctly when opened from within the new app (not just from the standard Sales app), since FlexiPage assignment can be app-specific.
3. Confirm the refresh button and summary tile are both visible to a non-admin-equivalent user if one exists in the org (see Risks below on Permission Set assignment); if only a single admin user exists in this trial org, note that as a known validation limitation rather than skipping the check silently.

## Risks & Mitigations

| Risk                                                                                                                                                                                                                         | Why it matters                                                                                                                                                                                                                                                                                          | Mitigation                                                                                                                                                                                                                                                                                                                |
| ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Lightning App visibility**: a new Custom Application is not automatically visible to any profile/user until assigned.                                                                                                      | The app could deploy successfully but be invisible in the App Launcher, silently failing spec.md SC-001 despite a "successful" deploy.                                                                                                                                                                  | Explicitly verify App Launcher visibility as a Manual Validation step (above), not just a successful `sf project deploy start`. If not visible, assign app access via a Permission Set (same mechanism already used in specs/001 for field-level security) rather than editing the System Administrator profile directly. |
| **FlexiPage activation**: deploying a FlexiPage does not automatically make it the active page for the object, an app, or a profile - activation/assignment is separate from the metadata existing.                          | The record page could deploy cleanly but users could still see the _old_ default Opportunity page, making User Story 2/3 changes invisible even though the code is correct.                                                                                                                             | Manual Validation step 2 (above) explicitly opens the page from within the new app to confirm activation, not just deploy success. If not active, activate it via Setup - Lightning App Builder - Activation, same as the one-time manual step already documented for specs/001.                                          |
| **Permission Set assignment**: specs/001 already hit a real FLS gap where a newly deployed field wasn't queryable until a Permission Set was deployed _and assigned_. The new summary controller/fields carry the same risk. | If any new Apex class or field this feature touches isn't covered by an assigned Permission Set (or isn't otherwise accessible), users will see empty/error states that look like bugs but are actually access gaps - exactly the failure mode already diagnosed once in CLAUDE.md's Durable Fixes Log. | Reuse or extend the existing `Commission_Engine_Access` Permission Set for any new field-level access this feature needs, and explicitly re-verify with a query (as done in specs/001) rather than assuming a successful deploy implies visibility.                                                                       |

## Complexity Tracking

No Constitution Check violations - table intentionally omitted.
