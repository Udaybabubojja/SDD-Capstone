<!-- SPECKIT START -->
For additional context about technologies to be used, project structure,
shell commands, and other important information, read the current plan
at specs/001-case-management-workspace/plan.md
<!-- SPECKIT END -->

# Project Context

This repository contains the Support Operations Console, an enterprise Salesforce Lightning application built as part of the Spec-Driven Development (SDD) methodology.

The goal of this project is to demonstrate enterprise Salesforce application development by extending standard Service Cloud capabilities through a unified Lightning experience using modern Salesforce architecture.

This repository is intended to represent a real-world enterprise project rather than a demonstration of isolated Salesforce features.

---

# Project Objectives

The application must:

- Provide a unified workspace for support agents.
- Leverage standard Salesforce objects wherever possible.
- Minimize manual Salesforce configuration.
- Follow the complete Spec-Driven Development lifecycle.
- Produce production-quality code and documentation.
- Demonstrate reusable enterprise architecture.
- Be fully deployable through source control.

---

# Core Salesforce Objects

The application should primarily use standard Salesforce objects.

Primary objects include:

- Case
- Account
- Contact
- Task
- EmailMessage
- Knowledge
- User
- Entitlement
- CaseMilestone
- BusinessHours

Custom objects should not be introduced unless explicitly approved.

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

Business logic should remain independent of the presentation layer.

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
- External integrations unless explicitly requested

---

# User Experience Principles

The application should reduce navigation by consolidating related information into a single workspace.

Every screen should help support agents perform daily work with fewer clicks while remaining consistent with the Salesforce Lightning Design System.

---

# Manual Configuration Philosophy

Manual Salesforce configuration should be kept to an absolute minimum.

The preferred approach is:

- Deploy metadata whenever possible.
- Generate source-controlled configuration.
- Avoid manual setup unless required by platform limitations.

Expected manual configuration is limited to enabling required platform features such as Entitlement Management if unavailable in the target org.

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

- Standard Salesforce objects are preferred over custom objects.
- Entitlement Management will be used for SLA tracking.
- Lightning Web Components will be used for the user interface.
- Apex will contain business logic.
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
- The implementation follows the approved project architecture.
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