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

### `@TestVisible` on a class does not cascade to its fields

`CommissionCalculationService.CalculationResult` was declared `@TestVisible private class` with plain private fields inside it. Deploy failed with "Variable is not visible" on every field access from the test class. `@TestVisible` must be applied to each field individually, not assumed to cascade from the containing class's annotation.

**Rule going forward**: when a private inner class is exposed to tests via `@TestVisible`, annotate every field that a test needs to read/write with its own `@TestVisible`, not just the class declaration.

### Custom Metadata record XML requires an explicit `xsi` namespace declaration

The first draft of `Commission_Tier.Tier_1/2/3.md-meta.xml` used `<value xsi:type="xsd:double">` without declaring `xmlns:xsi` on the root `<CustomMetadata>` element. Deploy failed with "The prefix 'xsi' for attribute 'xsi:type' ... is not bound."

**Rule going forward**: any Custom Metadata record file using a typed `<value xsi:type="...">` must declare `xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"` on the root element alongside the standard `xmlns="http://soap.sforce.com/2006/04/metadata"`.

### Do not hand-author a FlexiPage's `<template>` reference from memory

A hand-written `FlexiPage` referencing `flexipage:defaultRecordHomeTemplateDesktop` failed to deploy ("Template ... doesn't exist"). No existing Opportunity record page existed in this org to copy a verified template reference from, and guessing a second name risked the same failure for a low-value cosmetic piece.

**Rule going forward**: never hand-author a `FlexiPage`'s `template` reference from memory. Either retrieve a real, already-deployed page's template name from the target org first, or skip the custom FlexiPage and rely on a component's `isExposed`/`lightning__RecordPage` targeting, placed via Lightning App Builder as an explicit, documented manual step.

### Custom Metadata Type record creation was blocked at the platform/org level in this trial org

Deploying the three `Commission_Tier__mdt` seed records failed with a generic `UNKNOWN_EXCEPTION` (no component-level error) across five independent attempts: source-format deploy, MDAPI-format deploy, and a Tooling API direct record insert — while the `Commission_Tier__mdt` object/fields, all Apex classes, the trigger, and the LWC all deployed successfully in isolation. This is a genuine org-side limitation, not a defect in the files.

**Resolution**: the three tier records were created manually via Setup → Custom Metadata Types → Commission Tier → Manage Records, and verified via `sf data query` to match the seed values in `data-model.md`. This is this feature's one accepted manual step (alongside the FlexiPage placement above), diagnosed and documented rather than silently worked around.

**Rule going forward**: if a Custom Metadata Type record deploy ever fails with an `UNKNOWN_EXCEPTION` giving zero component-level detail, don't keep re-attempting the same deploy path — isolate by deploying the object/fields alone first (confirms the type itself is fine), then try both source and MDAPI formats and a Tooling API insert before concluding it's an org-level issue requiring manual creation.

### Newly deployed custom fields are not automatically queryable by the running user

After deploying `Opportunity.Commission__c` and `Opportunity.Commission_Tier_Breakdown__c`, every test failed with `System.QueryException: No such column 'Commission__c' on entity 'Opportunity'` even though `FieldDefinition` (Tooling API) confirmed the fields existed. A plain `sf data query` against the field, outside Apex entirely, failed identically — ruling out an Apex-specific cache issue. The real cause: Metadata API field deploys do not automatically grant Field-Level Security to any profile; without FLS, SOQL reports the field as nonexistent rather than as an access error, which is why the symptom looked like a missing field, not a permissions problem.

**Rule going forward**: whenever a newly deployed custom field's SOQL query fails with "No such column" immediately after a successful deploy, check FLS before assuming the field didn't actually deploy — cross-check with `FieldDefinition` (Tooling API) to see whether the field exists at the schema level but is merely invisible to the running user. Deploy a `PermissionSet` granting `readable`/`editable` on the field and assign it, rather than re-deploying the field itself.

### A nested Apex class's fields need their own `@AuraEnabled`, not just the wrapping property's

`CommissionCalculationService.TierSlice` (`tier`, `amount`, `rate`, `commission`) was declared with plain `public` fields, no `@AuraEnabled`. `CommissionBreakdownController`'s DTO correctly marked its own `tierSlices` list property `@AuraEnabled`, and Apex-side tests (`CommissionBreakdownControllerTest`) passed, because server-side Apex code can read plain public fields fine regardless of the annotation. The bug only became visible in the real UI, weeks after specs/001 shipped: the commission breakdown table rendered with a tier badge but blank Amount/Rate/Commission cells, because Aura/LWC's client-side serialization for a method's `@AuraEnabled` response only carries fields that are themselves `@AuraEnabled` — the list wrapper being annotated does not cascade to the class it contains. Apex unit tests never caught this because they don't exercise LWC-boundary serialization; only looking at the actual rendered component did.

**Rule going forward**: whenever a class is returned (directly or nested inside another type) from an `@AuraEnabled` Apex method, every field of every class in that return shape needs its own `@AuraEnabled` annotation — annotating the outer wrapper/property is not sufficient. Apex-side tests asserting on the object's fields will pass even when this is missing, so this class of bug is only caught by actually rendering the LWC against real data, not by Apex test coverage alone — a concrete reason "manual UI validation" earns its place in plan.md's Manual Validation section even on a project with high Apex coverage.

### A Custom Application deployed successfully is not automatically visible in the App Launcher

`RevOps_Commission_Console` deployed without error and was visible in Setup → App Manager, but did not appear when searching the App Launcher — the exact same "deployed but invisible" shape already diagnosed twice above for fields (FLS) and now confirmed for whole Custom Applications. A Custom Application needs explicit Application Visibility granted to a profile or permission set before any user (including the org's own admin, depending on profile configuration) sees it in the App Launcher; App Manager visibility is a setup-time view, not a user-facing visibility grant.

**Rule going forward**: after deploying any new Custom Application, don't rely on App Manager showing it as proof users can actually open it from the App Launcher — that's this project's third confirmed instance of "deployed metadata exists but isn't visible to the running user without an explicit grant" (custom fields via FLS, this App via Application Visibility). Grant visibility via a `PermissionSet`'s `applicationVisibilities` (reusing the same already-assigned `Commission_Engine_Access` set rather than creating a new one) and verify by actually checking the App Launcher, not just the deploy result. Note: `applicationVisibilities` on a `PermissionSet` supports `application` and `visible` only — `default` is a `Profile`-only field and fails metadata validation if included on a `PermissionSet`.
