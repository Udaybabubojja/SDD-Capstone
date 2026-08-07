# Meridian Cloud Works — Commission Integrity Engine

A Salesforce capstone built end-to-end using Spec-Driven Development (SDD): one non-trivial story, fully specified, planned, implemented, and tested, plus a themed UI extension on top of it.

See [`docs/Project_Overview`](docs/Project_Overview) for the fictional business context this capstone is framed around, and [`SUBMISSION.md`](SUBMISSION.md) for how each grading dimension maps to specific commits.

## What it does

On Opportunity **Closed Won**, the engine calculates and persists a graduated (tax-bracket-style) commission against the rep's cumulative calendar-year closed-won revenue, using an admin-editable tiered rate table. The hard edge case it exists to solve: when two of the same rep's deals close in the **same bulk transaction**, both must be calculated against each other's running total — not both against the same stale pre-transaction baseline (a real overpayment bug this design prevents).

A second phase adds **RevOps Commission Console**, a themed Lightning App (Home dashboard, a custom stage path with win/loss celebration animations, a rebuilt record page, and a Reports page) built entirely on top of the same engine with zero new business logic.

## Architecture

```
Lightning Web Components
        ↓
  Apex Controllers
        ↓
   Service Layer
        ↓
  Selector Layer
        ↓
Standard Salesforce Objects
```

- **Trigger → Handler → Service → Selector**: `OpportunityCommissionTrigger` delegates to a handler, which calls `CommissionCalculationService` (all business logic, zero SOQL/DML), which reads exclusively through selector classes (the only classes that contain SOQL).
- **`Commission_Tier__mdt`** (Custom Metadata Type) is the admin-editable tiered commission rate table — the one pre-approved exception to "standard objects only."
- Every class declares `with sharing` except one documented, commented exception (`CommissionRateSelector`, which must read all tiers regardless of the running user's access).

## Specs

| Spec                                                                                 | What it covers                                                                                                                 |
| ------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------ |
| [`specs/001-commission-calculation-engine`](specs/001-commission-calculation-engine) | The core engine: spec, plan, research, data model, Apex contracts, quickstart, and task breakdown                              |
| [`specs/002-commission-console-app`](specs/002-commission-console-app)               | The UI extension: themed Lightning App, Home dashboard, stage path, Reports — built via a mockup-approval-before-code workflow |

## Testing

31/31 Apex tests passing, 96% org-wide coverage, including a 200-record bulk test proving the same-transaction ordering edge case holds under governor limits.

```
sf apex run test -o <your-org-alias> --code-coverage --result-format human
```

## Deployment

Everything deploys as source — fields, the Custom Metadata Type and its records (with one documented exception, see the Durable Fixes Log in [`CLAUDE.md`](CLAUDE.md)), Apex, permission sets, and all LWCs.

```
sf project deploy start -o <your-org-alias>
```

## Durable Fixes Log

[`CLAUDE.md`](CLAUDE.md) keeps a running log of real mistakes caught during actual deployment and usage against a live org — not staged — each with a concrete "rule going forward" so the same class of mistake doesn't recur silently. This is the project's evidence trail for the "agent direction" grading dimension.
