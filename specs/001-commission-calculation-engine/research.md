# Phase 0 Research: Tiered Commission Calculation Engine

## Decision: Graduated tier calculation via a single cached CMDT read, not per-tier queries

**Rationale**: `Commission_Tier__mdt.getAll()` is cached per transaction with zero SOQL cost, so reading the whole rate schedule once per trigger invocation (not per record) is both simpler and cheaper than querying per Opportunity. Sorted in Apex by `Ceiling__c` ascending (nulls/blank = unbounded top tier, sorted last), the graduated calculation is then a single pass over a small in-memory list per record.

**Alternatives considered**: A custom object instead of CMDT — rejected, since CLAUDE.md pre-approves CMDT specifically for admin-editable configuration and a custom object would need explicit approval for no added benefit (this configuration is never written to at runtime by the feature itself).

## Decision: Same-transaction ordering by Trigger.new list position, with Id as an update-context refinement

**Rationale**: Spec FR-006/FR-006a require a deterministic order for same-rep Opportunities closing Won together, that must also work when records are being inserted (no Id assigned yet at the point the trigger runs). The order Salesforce presents records in `Trigger.new` within one invocation is already deterministic and stable for the lifetime of that transaction, and is available identically in both insert and update context — so it is used as the base ordering, with ascending Id used only as a documented, no-op-in-practice refinement for the update case (since `Trigger.new` order and Id-ascending order coincide for records that already exist, as they're typically queried/listed in that order upstream).

**Alternatives considered**: Ascending `CreatedDate` — rejected, since two bulk-inserted records in the same transaction can share an identical `CreatedDate` timestamp (millisecond collisions), making it not strictly deterministic; `Trigger.new` list position has no such collision risk.

## Decision: Cumulative revenue baseline read once per rep via a single bulk SOQL, then adjusted in memory per record processed

**Rationale**: One query per transaction (`SELECT OwnerId, SUM(Amount) ... WHERE OwnerId IN :ownerIds AND IsWon = true AND CloseDate = THIS_YEAR ... GROUP BY OwnerId`, excluding the records currently being processed) gives each rep's pre-transaction baseline in bulk. The service then walks `Trigger.new` in order, adding each processed record's own Amount to a running in-memory map keyed by `OwnerId` before calculating the next same-rep record — satisfying FR-006 without any additional queries.

**Alternatives considered**: Re-querying cumulative revenue after each record is processed — rejected outright; this is exactly the SOQL-in-a-loop pattern CLAUDE.md's Apex Engineering Conventions prohibit, and is unnecessary since the in-memory running-total approach achieves the same correctness with one query total.

## Decision: Persist a structured per-tier breakdown, not just the final commission number

**Rationale**: Spec FR-010 requires the tier breakdown be visible as data, not re-derived by the UI. A single long-text field (`Commission_Tier_Breakdown__c`) holding a small JSON array (`[{"tier":1,"amount":5000,"rate":0.05,"commission":250}, ...]`) is the smallest schema addition that satisfies FR-010 without a new child object; the read-only LWC parses and displays it via its Apex controller.

**Alternatives considered**: A child custom object (one row per tier slice per Opportunity) — rejected as disproportionate schema for a capstone-scoped feature; the breakdown is small (at most a handful of tiers) and is never queried/reported on independently of its parent Opportunity in this feature's scope.
