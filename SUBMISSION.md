# Submission Note: Tiered Commission Calculation Engine

**Branch**: `001-commission-calculation-engine` (base: `master`)

**Story**: Meridian Cloud Works (fictional B2B SaaS company) — on Opportunity Closed Won, calculate and persist a graduated tiered commission against the rep's cumulative calendar-year closed-won revenue, correctly handling the case where two of the same rep's deals close in the same bulk transaction (the real business bug this feature exists to prevent: two same-rep deals calculated against the same stale baseline, overpaying the rep).

## Where each of the five required items lives

**1. Spec** — `specs/001-commission-calculation-engine/spec.md`, committed at `16bd89c`. Objective, four prioritized user stories with Given/When/Then acceptance scenarios, an explicit Edge Cases section (same-rep bulk close, tier-boundary-spanning deals, direct-insert-as-Closed-Won, configuration gaps), a dedicated **Out of Scope** section, and an Assumptions section.

**2. Plan** — `specs/001-commission-calculation-engine/plan.md`, committed at `6a2451a`. Architecture decision (Apex over Flow) justified specifically against this feature's own hard requirement — cross-record, same-transaction ordering for same-rep bulk closes — not a generic preference, plus a Constitution Check against `CLAUDE.md` (no ratified `.specify/memory/constitution.md` exists in this repo) and a full test approach enumerating every acceptance scenario as a required test. `research.md`, `data-model.md`, and `contracts/apex-controller-contract.md` (same commit) round out the design.

**3. Gate discipline** — commit `89e5682`, **"Correct spec.md at the requirements-quality gate before planning."** The prior commit (`16bd89c`) contains the actual first-draft defects (a garbled leftover sentence from a different template's example, and a real scope gap where FR-006's ordering rule didn't account for direct-insert-as-Closed-Won, where no Id exists yet to order by). The diff between those two commits is the correction — not a re-run, a rewritten requirement (FR-006a added) plus the corresponding edge case.

**4. Implementation + tests** — `force-app/main/default/` (classes, trigger, CMDT, fields, LWC, permission set), committed across `037e639`, `b7f5a96`, and `1531b72`, extended by the specs/002 console app (see below). Follows `CLAUDE.md`'s Apex Engineering Conventions: `with sharing` by default with one documented exception (`CommissionRateSelector`, `without sharing`, inline-commented why), one trigger → handler → service → selector chain, zero SOQL/DML in loops (bulk selectors keyed by owner/Id), and a `plan.md` "Design Rationale" section justifying every custom schema/code element against the standard Salesforce alternative considered. **31/31 Apex tests passing, 96% org-wide code coverage**, run against the live `CapstoneProject` org — including the hard edge case (same-rep bulk close, 2 and 3 records) and a 200-record bulk governor-limit test.

**5. Agent direction** — `CLAUDE.md`'s **Durable Fixes Log** section, seven entries, each a real mistake caught during actual deployment/testing/usage against a live org, not staged:

- `@TestVisible` on a class doesn't cascade to its fields (deploy failure → fixed → rule added).
- Custom Metadata record XML needs an explicit `xsi` namespace (deploy failure → fixed → rule added).
- A hand-authored `FlexiPage` template reference didn't exist in this org (deploy failure → dropped the FlexiPage, documented the resulting one manual step, rule added: never hand-author a template reference from memory).
- Custom Metadata Type record deployment was blocked at the org level (diagnosed across 5 independent attempts across 3 different deploy mechanisms → resolved via manual creation → rule added for future diagnosis speed).
- Newly deployed custom fields aren't automatically queryable (every test failing with "No such column" → diagnosed as a Field-Level Security gap, not a missing field → fixed with a `PermissionSet` → rule added).
- A nested Apex class's fields need their own `@AuraEnabled`, not just the wrapping property's — the commission breakdown table rendered with blank Amount/Rate/Commission cells in the actual LWC weeks after specs/001 shipped, even though Apex-side tests passed, because Apex tests never exercise the Aura/LWC serialization boundary. Only caught by rendering the real component against real data, not by test coverage — the concrete reason this project's plan.md calls for manual UI validation even with high Apex coverage.
- A deployed Custom Application isn't automatically visible in the App Launcher without an explicit `applicationVisibilities` grant on a `PermissionSet` — the third confirmed instance in this project of "deployed metadata exists but is invisible to the running user without an explicit grant" (after FLS on fields and this).

## Specs/002: Commission Console App (UI extension)

A second spec (`specs/002-commission-console-app/`) extends 001 with a full themed Lightning App (`RevOps Commission Console`) — Home dashboard, a rebuilt stage path with click-to-jump navigation and win/loss celebration animations, a custom Details/Highlights/Commission Breakdown record page, and a Reports page with a win-rate donut and commission-by-month/tier charts. It introduces **zero new business logic** — specs/001's calculation engine, bulk ordering, and configuration-gap guard are untouched; this is presentation only, built via a strict mockup-approval-before-code workflow (every visual change was previewed and approved before implementation).

This extension is where the two newest Durable Fixes Log entries above came from, plus several real regressions caught only by looking at actual rendered screenshots against live data: a stage-path rendering defect with oversized segments on a real multi-stage picklist (only visible past a 3–4 stage mockup), a wrong percent-formatting flag showing 0% commission rate, a commission table that didn't auto-refresh because it wired a custom Apex method instead of `lightning/uiRecordApi`, and an invalid `PermissionSetApplicationVisibility` field (`default`) rejected by the platform's own schema validation. Each was diagnosed and fixed against the live org, not assumed correct from code review alone.

## Known accepted manual steps

- Placing the `commissionBreakdown` LWC onto the Opportunity record page requires one Lightning App Builder action (the component is deployed with `isExposed=true` / `lightning__RecordPage` targeting, ready to drag on) — documented in `tasks.md` T024 and `CLAUDE.md`'s Durable Fixes Log rather than silently omitted, after a hand-authored `FlexiPage` failed to deploy against a template that doesn't exist in this org.
- The three `Commission_Tier__mdt` seed records were created manually via Setup after Custom Metadata Type record deployment was confirmed to be blocked at the org/platform level (see Durable Fixes Log) — diagnosed, not silently worked around.
