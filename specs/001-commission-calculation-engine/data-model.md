# Phase 1 Data Model: Tiered Commission Calculation Engine

## Opportunity (existing standard object — new fields only)

| Field                          | Type                    | Notes                                                                                                                                                              |
| ------------------------------ | ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `Commission__c`                | Currency(16,2)          | NEW. Persisted result of the graduated calculation (spec FR-001). Null until the Opportunity's first Closed Won transition.                                        |
| `Commission_Tier_Breakdown__c` | Long Text Area (32,768) | NEW. JSON array of `{tier, amount, rate, commission}` slices summing to `Commission__c` (spec FR-010). Populated/overwritten atomically alongside `Commission__c`. |

No changes to any existing Opportunity field. `Amount`, `OwnerId`, `StageName`, `CloseDate` are read, never written, by this feature (except `Amount`, which a user may independently edit post-close per FR-005 — this feature reacts to that, it does not set it).

## Commission_Tier__mdt (new Custom Metadata Type)

| Field        | Type         | Notes                                                                                                                                              |
| ------------ | ------------ | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Ceiling__c` | Number(18,2) | Upper bound of this tier's cumulative-revenue range, inclusive. Blank/null = this is the unbounded top tier. Exactly one row must have this blank. |
| `Rate__c`    | Percent(5,4) | Commission rate applied to the portion of a rep's revenue falling within this tier.                                                                |

**Validation (enforced in `CommissionRateSelector`, not as a Custom Metadata validation rule, since CMDT records don't support standard validation rules)**: tiers must form a contiguous, non-overlapping range when sorted by `Ceiling__c` ascending, and exactly one row must have a blank `Ceiling__c` (the top tier). A violation is a configuration error surfaced per spec FR-009 the next time an Opportunity closes Won and its rep's cumulative total would need that tier — not caught proactively at metadata-save time (CMDT records don't support a save-time Apex trigger).

**Example seed data** (deployed as source, illustrating a 3-tier schedule):

| Label  | `Ceiling__c` | `Rate__c` |
| ------ | ------------ | --------- |
| Tier 1 | 50000        | 5%        |
| Tier 2 | 100000       | 7%        |
| Tier 3 | _(blank)_    | 10%       |

## Relationships

- `Commission_Tier__mdt` has no relationship field to Opportunity — it is global configuration, read by rate, not looked up per record.
- `Opportunity.Commission__c` and `Commission_Tier_Breakdown__c` have no relationship to any other new object; the breakdown is self-contained JSON on the Opportunity itself (see research.md's rejected child-object alternative).

## State transitions (Opportunity, as relevant to this feature)

- **Not Closed Won → Closed Won**: triggers calculation (FR-001). Applies whether reached via update or direct insert (FR-006a).
- **Closed Won → Closed Won, unrelated field changed**: no recalculation (FR-007).
- **Closed Won → Closed Won, `Amount` changed**: recalculates this Opportunity's own `Commission__c`/breakdown only (FR-005).
- **Closed Won → not Closed Won → Closed Won again**: treated as a fresh transition into Closed Won; recalculates using the rep's cumulative total at that later time (spec Edge Cases).
