# Submission Note: Tiered Commission Calculation Engine

**Branch**: `001-commission-calculation-engine` (base: `master`)

**Story**: Meridian Cloud Works (fictional B2B SaaS company) — on Opportunity Closed Won, calculate and persist a graduated tiered commission against the rep's cumulative calendar-year closed-won revenue, correctly handling the case where two of the same rep's deals close in the same bulk transaction (the real business bug this feature exists to prevent: two same-rep deals calculated against the same stale baseline, overpaying the rep).

## Where each of the five required items lives

**1. Spec** — `specs/001-commission-calculation-engine/spec.md`, committed at `16bd89c`. Objective, four prioritized user stories with Given/When/Then acceptance scenarios, an explicit Edge Cases section (same-rep bulk close, tier-boundary-spanning deals, direct-insert-as-Closed-Won, configuration gaps), a dedicated **Out of Scope** section, and an Assumptions section.

**2. Plan** — `specs/001-commission-calculation-engine/plan.md`, committed at `6a2451a`. Architecture decision (Apex over Flow) justified specifically against this feature's own hard requirement — cross-record, same-transaction ordering for same-rep bulk closes — not a generic preference, plus a Constitution Check against `CLAUDE.md` (no ratified `.specify/memory/constitution.md` exists in this repo) and a full test approach enumerating every acceptance scenario as a required test. `research.md`, `data-model.md`, and `contracts/apex-controller-contract.md` (same commit) round out the design.

**3. Gate discipline** — commit `89e5682`, **"Correct spec.md at the requirements-quality gate before planning."** The prior commit (`16bd89c`) contains the actual first-draft defects (a garbled leftover sentence from a different template's example, and a real scope gap where FR-006's ordering rule didn't account for direct-insert-as-Closed-Won, where no Id exists yet to order by). The diff between those two commits is the correction — not a re-run, a rewritten requirement (FR-006a added) plus the corresponding edge case.

**4. Implementation + tests** — `force-app/main/default/` (classes, trigger, CMDT, fields, LWC, permission set), committed across `037e639`, `b7f5a96`, and `1531b72`. Follows `CLAUDE.md`'s Apex Engineering Conventions: `with sharing` by default with one documented exception (`CommissionRateSelector`, `without sharing`, inline-commented why), one trigger → handler → service → selector chain, zero SOQL/DML in loops (bulk selectors keyed by owner/Id), and a `plan.md` "Design Rationale" section justifying every custom schema/code element against the standard Salesforce alternative considered. **22/22 Apex tests passing, 94% org-wide code coverage**, run against the live `CapstoneProject` org — including the hard edge case (same-rep bulk close, 2 and 3 records) and a 200-record bulk governor-limit test.

**5. Agent direction** — `CLAUDE.md`'s new **Durable Fixes Log** section (added in `b7f5a96`, extended in `1531b72`), five entries, each a real mistake caught during actual deployment/testing against a live org, not staged:

- `@TestVisible` on a class doesn't cascade to its fields (deploy failure → fixed → rule added).
- Custom Metadata record XML needs an explicit `xsi` namespace (deploy failure → fixed → rule added).
- A hand-authored `FlexiPage` template reference didn't exist in this org (deploy failure → dropped the FlexiPage, documented the resulting one manual step, rule added: never hand-author a template reference from memory).
- Custom Metadata Type record deployment was blocked at the org level (diagnosed across 5 independent attempts across 3 different deploy mechanisms → resolved via manual creation → rule added for future diagnosis speed).
- Newly deployed custom fields aren't automatically queryable (every test failing with "No such column" → diagnosed as a Field-Level Security gap, not a missing field → fixed with a `PermissionSet` → rule added).

## Known accepted manual step

Placing the `commissionBreakdown` LWC onto the Opportunity record page requires one Lightning App Builder action (the component is deployed with `isExposed=true` / `lightning__RecordPage` targeting, ready to drag on) — documented in `tasks.md` T024 and `CLAUDE.md`'s Durable Fixes Log rather than silently omitted, after a hand-authored `FlexiPage` failed to deploy against a template that doesn't exist in this org.
