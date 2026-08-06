<!-- SPECKIT START -->

For additional context about technologies to be used, project structure,
shell commands, and other important information, read the current plan
at specs/001-commission-calculation-engine/plan.md
<!-- SPECKIT END -->

# Project Context

This repository contains the Meridian Cloud Works Commission Integrity Engine, a Salesforce capstone built as part of the Spec-Driven Development (SDD) methodology.

The goal of this project is to demonstrate enterprise Salesforce development practice — one non-trivial story, fully specified, planned, implemented, and tested — rather than a sprawling multi-feature build.

See `docs/Project_Overview` for the fictional business context (Meridian Cloud Works) this capstone is framed around.

---

# Project Objectives

The application must:

- Leverage standard Salesforce objects wherever possible.
- Minimize manual Salesforce configuration.
- Follow the complete Spec-Driven Development lifecycle.
- Produce production-quality code and documentation.
- Demonstrate reusable enterprise architecture.
- Be fully deployable through source control.

---

# Core Salesforce Objects

The application should primarily use standard Salesforce objects.

Primary objects for this capstone:

- Opportunity
- User (read-only reference via `OwnerId` — no ownership reassignment logic)

Configuration:

- `Commission_Tier__mdt` (Custom Metadata Type) — the admin-editable tiered commission rate table.

Custom objects should not be introduced unless explicitly approved. A Custom Metadata Type is not a custom object and is pre-approved for admin-editable configuration.

---

# Project Architecture

This project follows a layered architecture.

Lightning Web Components

↓

Apex Controllers

↓

Service Layer

↓

Selector Layer

↓

Standard Salesforce Objects

Business logic should remain independent of the presentation layer. When automation is trigger-driven with no LWC/Controller caller, the trigger handler stands in as the entry point in place of a Controller — Service and Selector layers remain separated regardless.

---

# Apex Engineering Conventions

These are binding conventions, not suggestions — implementation is checked against them directly.

- **Sharing**: every Apex class declares `with sharing` explicitly. `without sharing` is permitted only when a class must intentionally bypass record-level sharing (e.g. a selector that must see all tiers of configuration data regardless of the running user's access), and every such exception must have an inline comment stating why.
- **One trigger per object**: all automation for a given object lives in a single trigger, which does nothing but delegate to a handler class.
- **Handler → Service → Selector**: the trigger handler dispatches to a Service class containing the business logic; the Service class reads data exclusively through Selector classes. Selectors are the only classes that contain SOQL.
- **Bulkification is mandatory**: zero SOQL or DML statements inside a loop, in trigger context or otherwise. Selectors accept bulk collections (e.g. `Set<Id>`) and return maps keyed by Id, never single-record convenience methods called per iteration.
- **LWC navigation**: any Lightning Web Component that navigates to a record or another page uses `NavigationMixin` — never manual URL construction or `window.location`.
- **Tests**: every class has a corresponding `*Test` class; bulk tests (200 records) are mandatory wherever a feature's correctness depends on cross-record state within a single transaction.

---

# Project Constraints

This project intentionally extends Salesforce rather than replacing native functionality.

Do not recreate Salesforce features that already exist.

Specifically avoid implementing:

- AI Recommendations
- Omni-Channel
- Service Cloud Voice
- Agentforce
- Einstein functionality
- CRM Analytics
- CPQ / OmniStudio
- External integrations unless explicitly requested

---

# Manual Configuration Philosophy

Manual Salesforce configuration should be kept to an absolute minimum.

The preferred approach is:

- Deploy metadata whenever possible.
- Generate source-controlled configuration.
- Avoid manual setup unless required by platform limitations.

This capstone's feature is designed to require zero manual Setup steps — fields, the Custom Metadata Type and its records, Apex, and the LWC all deploy as source.

---

# Development Workflow

Always follow the complete Spec-Driven Development workflow.

Specification

↓

Review

↓

Planning

↓

Review

↓

Task Breakdown

↓

Review

↓

Implementation

↓

Testing

↓

Deployment Validation

↓

Deployment

Do not skip workflow stages.

If requirements are ambiguous, stop and request clarification before implementation.

---

# Project Decisions

The following architectural decisions have already been made.

- Standard Salesforce objects are preferred over custom objects; Custom Metadata Type is the pre-approved exception for admin-editable configuration.
- Lightning Web Components will be used for the user interface.
- Apex will contain business logic; declarative config lives in Custom Metadata Type records, not Flow.
- The application should remain modular and reusable.
- Components should be loosely coupled.
- The project should remain deployable using Salesforce CLI.

These decisions should not be changed without explicit approval.

---

# Definition of Done

A feature is considered complete only when:

- Requirements are fully implemented.
- Unit tests are written and passing.
- Documentation is updated.
- The implementation follows the approved project architecture and the Apex Engineering Conventions above.
- No undocumented assumptions have been introduced.
- The feature is ready for deployment through source control.

---

# AI Collaboration Rules

Act as a senior Salesforce engineer assigned to this project.

Do not invent business rules.

Do not introduce unnecessary complexity.

If information is missing, ask questions instead of making assumptions.

When multiple implementation options exist, explain the trade-offs and recommend the approach that best aligns with this project's architecture.

Always preserve consistency with previous architectural decisions.

---

# Durable Fixes Log

When an AI-generated artifact (spec, plan, or code) contains a mistake that isn't a one-off typo but reflects a gap in how this project's rules were stated, the fix is recorded here so the same mistake doesn't recur silently in a later session.

_No entries yet — this section is populated the first time such a fix happens on this project._
