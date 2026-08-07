# Feature Specification: Tiered Commission Calculation Engine

**Feature Branch**: `001-commission-calculation-engine`

**Created**: 2026-08-05

**Status**: Draft

**Input**: User description: "Tiered Commission Calculation Engine for Meridian Cloud Works: on Opportunity Closed Won, compute and persist a Commission__c amount using an admin-editable tiered commission rate table (Custom Metadata Type), applied against the Opportunity Owner's cumulative calendar-year closed-won revenue (read-only use of OwnerId, no ownership reassignment). The hard edge case is that two Opportunities owned by the same rep can be transitioned to Closed Won in the same bulk DML operation, and their tier-bracket calculation must correctly account for each other within that single transaction rather than both being calculated against stale pre-transaction cumulative revenue. Out of scope: recalculating commission retroactively for Opportunities already Closed Won before this feature existed, handling multi-currency, and any UI beyond a read-only commission breakdown display on the Opportunity record page."

## User Scenarios & Testing _(mandatory)_

### User Story 1 - Correct Commission on a Single Deal (Priority: P1)

A sales rep at Meridian Cloud Works closes a deal Won. Finance needs the commission for that deal calculated automatically and correctly, using the rep's tiered rate schedule, instead of a manual spreadsheet calculation done after the fact.

**Why this priority**: This is the root capability — without a correct single-deal calculation, nothing else in this feature has value. It is also independently valuable: even before any bulk-transaction edge case matters, Finance immediately stops doing this calculation by hand for every individual deal.

**Independent Test**: Can be fully tested by closing a single Opportunity Won for a rep with a known prior cumulative calendar-year closed-won total, and verifying the persisted `Commission__c` matches the expected tiered calculation by hand.

**Acceptance Scenarios**:

1. **Given** a rep with $0 of prior closed-won revenue this calendar year, **When** their Opportunity of Amount $30,000 closes Won, **Then** `Commission__c` is calculated entirely within the first tier's rate.
2. **Given** a rep with $45,000 of prior closed-won revenue this calendar year and a first-tier ceiling of $50,000, **When** their Opportunity of Amount $20,000 closes Won, **Then** the first $5,000 of that deal is calculated at the first tier's rate and the remaining $15,000 at the second tier's rate (the deal's revenue is split across tiers, not assigned entirely to one tier).
3. **Given** an Opportunity that is already Closed Won with a calculated `Commission__c`, **When** a user edits an unrelated field and saves without changing Stage or Amount, **Then** `Commission__c` is not recalculated.

---

### User Story 2 - Correct Commission Across Same-Rep Deals Closing Together (Priority: P2)

Two Opportunities owned by the same rep are transitioned to Closed Won in the same operation (e.g., a bulk "Close Won" action from a list view, or a data load). Finance needs both commissions calculated as if they closed in a defined, consistent order — never both calculated against the same stale starting point, which is the exact mistake that previously caused an overpayment.

**Why this priority**: This is the hard edge case that motivates the whole feature. A calculation that only works for one deal at a time silently reintroduces the original overpayment bug the moment two of the same rep's deals close together — which is a realistic, not rare, occurrence (e.g., quarter-end close pushes).

**Independent Test**: Can be fully tested by giving one rep two Opportunities that both cross a tier boundary when combined, updating both to Closed Won in a single DML statement, and verifying the combined commission equals the correct tiered calculation on their combined revenue — not double-counted, not each calculated against the same pre-transaction baseline.

**Acceptance Scenarios**:

1. **Given** a rep with $0 prior closed-won revenue this calendar year and two Opportunities of Amount $30,000 each with a first-tier ceiling of $50,000, **When** both Opportunities are updated to Closed Won in the same transaction, **Then** the first Opportunity (in a defined, deterministic order — see FR-006) is calculated entirely within the first tier, and the second Opportunity's revenue is split across the first and second tiers, reflecting that $30,000 of tier capacity was already consumed by the first.
2. **Given** two Opportunities owned by two _different_ reps, both closing Won in the same transaction, **When** the automation runs, **Then** each rep's commission is calculated independently against their own cumulative revenue, unaffected by the other rep's deal.
3. **Given** three Opportunities owned by the same rep, all closing Won in the same transaction, **When** the automation runs, **Then** all three are still correctly bracketed against each other in sequence (the rule generalizes beyond exactly two records).

---

### User Story 3 - Admin-Editable Rate Table (Priority: P3)

A RevOps administrator needs to change the commission tier thresholds or rates without requiring a deployment, since compensation plans change between fiscal periods.

**Why this priority**: Valuable but secondary to correctness — a hard-coded rate table would still deliver Stories 1 and 2's value once, but would require a deployment for every compensation plan change, which is an operational cost worth removing.

**Independent Test**: Can be fully tested by changing a tier's rate value in configuration, closing a new Opportunity Won, and verifying the new rate is applied without any code or metadata deployment.

**Acceptance Scenarios**:

1. **Given** an administrator changes a tier's rate, **When** the next Opportunity closes Won, **Then** the new rate is used for any revenue calculated within that tier.
2. **Given** the tier configuration has gaps or overlapping ranges, **When** an Opportunity closes Won and its rep's cumulative total falls in that gap or overlap, **Then** the save is blocked with a clear error identifying the misconfiguration, rather than silently applying an unpredictable rate.

---

### Edge Cases

- **Same-rep bulk close (the primary hard case)**: two or more Opportunities owned by the same rep close Won in the same transaction — see User Story 2. Resolved by defining a deterministic in-transaction ordering (FR-006) and computing each record's tier bracket against the _running_ cumulative total as of its position in that order, not the pre-transaction total.
- **Deal spans a tier boundary**: a single Opportunity's Amount is large enough that it starts in one tier and finishes in the next — the commission for that one deal is the sum of the rate-weighted slices in each tier it touches (FR-003), not a single rate applied to the whole Amount.
- **Re-saving an already Closed Won Opportunity**: does not recalculate or double-count (Acceptance Scenario 1.3) unless Amount changes while still Closed Won (FR-005).
- **Amount changes while already Closed Won**: recalculates that Opportunity's commission only; it does not ripple through and recalculate other already Closed Won Opportunities for the same rep, even though their original calculation was implicitly based on an ordering that assumed this one's prior value (accepted limitation — see Assumptions).
- **Opportunity closes Won with a null or negative Amount**: treated as $0 contribution to both the rep's cumulative total and that Opportunity's own commission; not an error.
- **Rep has no rate tier configured that covers their current cumulative total** (e.g., no tier defined above a certain ceiling): the save is blocked with a clear error (see User Story 3, Acceptance Scenario 2) rather than silently leaving `Commission__c` unset or applying the highest available tier's rate to out-of-range revenue.
- **Opportunity moves out of Closed Won and back in again**: treated as a new Closed-Won transition; recalculates as if newly closing (consistent with FR-001), using whatever the rep's cumulative total is at that later time.
- **Opportunity created directly with Stage already set to Closed Won** (e.g., a data migration or bulk load, rather than reaching Closed Won through an update): in scope, not an exception (FR-006a) — the calculation applies identically, using the triggering operation's record order in place of Opportunity Id for same-rep sequencing within that transaction, since inserted records have no Id yet at the point ordering must be decided.

## Requirements _(mandatory)_

### Functional Requirements

- **FR-001**: System MUST calculate and persist a commission amount (`Commission__c`) on an Opportunity at the moment it transitions to Closed Won.
- **FR-002**: The calculation MUST be based on the Opportunity Owner's cumulative closed-won Amount for the current calendar year, including the Opportunity currently being closed.
- **FR-003**: When an Opportunity's Amount causes the rep's cumulative total to cross one or more tier boundaries, the commission for that Opportunity MUST be the sum of each tier's rate applied only to the portion of that Opportunity's Amount falling within that tier (graduated/marginal calculation, not a single flat rate applied to the whole deal).
- **FR-004**: The tier schedule (ceiling and rate per tier, plus a top/unbounded tier) MUST be maintained in administrator-editable configuration, changeable without a deployment.
- **FR-005**: If an already Closed Won Opportunity's Amount is changed, System MUST recalculate that Opportunity's own `Commission__c` using its owner's cumulative total at the time of that save; System MUST NOT recalculate any other Opportunity's already-persisted `Commission__c` as a side effect.
- **FR-006**: When multiple Opportunities owned by the same rep transition to Closed Won within the same transaction, System MUST process them in a deterministic order — ascending Opportunity Id when updating existing records, or the order they appear in the triggering operation's record list when Opportunities are being inserted directly as Closed Won (FR-006a) — and MUST calculate each one's commission against a running cumulative total that includes every same-rep Opportunity already processed earlier in that same order within that same transaction — never against a stale, pre-transaction-only cumulative total.
- **FR-006a**: This feature's guard and calculation logic MUST apply equally whether an Opportunity reaches Closed Won via update or via direct insert (e.g., a data migration or bulk load creating records already in Closed Won) — insert is in scope, not a separate/exempt path.
- **FR-007**: System MUST NOT recalculate or duplicate a commission for an Opportunity save that does not represent a new transition into Closed Won and does not change Amount while already Closed Won.
- **FR-008**: System MUST treat a null or negative Amount as $0 for both cumulative-total and commission-calculation purposes.
- **FR-009**: If a rep's cumulative total (including the Opportunity being closed) falls outside every configured tier's range, System MUST block the save with a clear error identifying the gap, rather than leaving `Commission__c` unset or guessing a rate.
- **FR-010**: The originating tier breakdown (which tier(s) contributed how much to a given Opportunity's commission) MUST be visible as data on the Opportunity, so a read-only display can show the breakdown without re-deriving it.

### Key Entities

- **Opportunity**: The record whose Closed Won transition triggers calculation. Carries `Amount`, `OwnerId`, `StageName`, and the new `Commission__c` result.
- **Commission Tier Configuration**: Administrator-maintained tiered rate schedule (ceiling + rate per tier), including a top/unbounded tier, used to compute graduated commission.
- **Opportunity Owner (User)**: Read only. Used solely to group Opportunities by rep for the cumulative-total calculation; this feature never changes ownership.

## Success Criteria _(mandatory)_

### Measurable Outcomes

- **SC-001**: For any Closed-Won transaction — single-record or bulk, single-rep or multi-rep — the persisted commission on every affected Opportunity matches the tiered rate schedule applied to that rep's correct in-transaction-sequenced cumulative revenue, with zero instances of two same-rep deals being calculated against the same starting cumulative total.
- **SC-002**: An administrator can change a tier's rate or ceiling and have it apply to the next Closed-Won deal with no deployment and no code change.
- **SC-003**: Finance can see, on the Opportunity record itself, which tier(s) a given deal's commission came from, without needing a spreadsheet or a report.

## Out of Scope

- Retroactive recalculation of commission for Opportunities that were already Closed Won before this feature was deployed (no backfill).
- Multi-currency commission calculation (single-currency org assumed; see Assumptions).
- Any payment, payroll, or actual disbursement of commission — this feature only calculates and persists an amount for Finance's downstream use.
- Any UI beyond a read-only commission/tier-breakdown display on the Opportunity record page (no editable commission override UI, no approval workflow for the calculated amount).
- Reassigning or changing Opportunity ownership — `OwnerId` is read-only input to this feature.
- Commission calculation for any Stage other than Closed Won (e.g., no partial/at-risk commission accrual for open pipeline).

## Assumptions

- "Calendar year" (Jan 1–Dec 31) is the cumulative-revenue window, not the org's configured Fiscal Year settings — chosen to avoid a dependency on Fiscal Year Settings state, which may not be configured in every target org.
- The org operates in a single currency; multi-currency proration is explicitly out of scope.
- "Cumulative closed-won revenue" includes every Closed Won Opportunity owned by the rep in the calendar year, regardless of which deal type or record type it is — there is no exclusion list for this capstone.
- A rep's tier bracket depends on deal-processing order when multiple same-rep deals close in one transaction; ascending Opportunity Id is used as that deterministic order because it is stable, available on every record without an extra query, and matches insert/creation order in almost all realistic scenarios. This is a defensible convention, not a business requirement dictated by Meridian's real compensation policy (which does not exist, since Meridian is fictional).
- The tiered rate schedule is small (a handful of tiers) and is read via a cached custom metadata access pattern with no per-transaction query cost.
- Changing an already-closed deal's Amount does not retroactively re-sequence or recalculate other deals — accepted as a known limitation rather than solved with a cascading recalculation, to keep this capstone's scope to a single focused session.
