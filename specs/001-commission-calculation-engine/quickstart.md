# Quickstart: Tiered Commission Calculation Engine

## Prerequisites

- `sf` CLI authenticated against the target org (this capstone uses the `CapstoneProject` Developer Edition trial org).
- No manual Setup steps required — everything below deploys as source.

## Deploy

```bash
sf project deploy start -o CapstoneProject --source-dir force-app/main/default/classes,force-app/main/default/triggers,force-app/main/default/objects,force-app/main/default/lwc
```

**Known org-level exception**: deploying `force-app/main/default/customMetadata` (the three seed `Commission_Tier__mdt` records) fails with an org-side `UNKNOWN_EXCEPTION` in this trial org, confirmed across source deploy, MDAPI deploy, and a Tooling API direct insert — see CLAUDE.md's Durable Fixes Log. The seed records must be created manually: Setup → Custom Metadata Types → Commission Tier → Manage Records → New, using the values in `data-model.md`'s seed table. This has already been done in `CapstoneProject` and verified via:

```bash
sf data query -q "SELECT DeveloperName, Ceiling__c, Rate__c FROM Commission_Tier__mdt" -o CapstoneProject
```

## Run the automated tests

```bash
sf apex run test --test-level RunLocalTests -o CapstoneProject --result-format human --synchronous
```

Expect all `*Test` classes listed in plan.md's Project Structure to pass, with `CommissionCalculationServiceTest` covering every scenario listed in plan.md's "Test approach."

## Manually validate the primary flow (User Story 1 — single deal)

1. Open an existing Opportunity owned by a user with no prior Closed Won Opportunities this calendar year.
2. Set `Amount` to `30000` and `StageName` to `Closed Won`; save.
3. Confirm `Commission__c` is populated and equals `30000 * Tier 1 rate` (per the seeded `Commission_Tier__mdt` rows — see data-model.md).
4. Open the Opportunity's record page and confirm the `commissionBreakdown` LWC shows one tier slice matching that calculation.

## Manually validate the hard edge case (User Story 2 — same-rep bulk close)

1. Create two Opportunities owned by the same user, each `Amount = 30000`, both still open.
2. Select both from a list view and bulk-update `StageName` to `Closed Won` in a single action.
3. Confirm: the first-processed Opportunity's `Commission__c` reflects $0–$30,000 entirely in Tier 1; the second-processed Opportunity's breakdown shows its revenue split across Tier 1 (the remaining capacity) and Tier 2 — not both calculated as if starting from $0.

## Manually validate the configuration-gap guard (User Story 3)

1. Temporarily deploy a `Commission_Tier__mdt` set with a gap (e.g. no row covering revenue between two ceilings).
2. Attempt to close an Opportunity Won for a rep whose cumulative total would fall in that gap.
3. Confirm the save is blocked with a clear, specific error — not a silent default rate or an unset `Commission__c`.
4. Redeploy the correct seed tiers (data-model.md) to restore normal operation.
