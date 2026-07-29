# Quickstart: Unified Case Management Workspace

## Prerequisites

- Salesforce CLI (`sf`) authenticated to a target org/scratch org.
- Entitlement Management enabled in the target org (Setup → Entitlement Management → Enable). This is the one documented manual step (FR-011); not deployable as metadata.
- At least one `BusinessHours`, `Entitlement`, and Entitlement Process/Milestone configuration in the org if you want to validate User Story 1's SLA scenarios end-to-end. (Not required to validate the other user stories.)

## Deploy

```bash
sf project deploy start --source-dir force-app
sf org assign permset --name Support_Ops_Console_User
```

The permission set grants: access to the `Support Operations Console` custom app/tab, object/field permissions on Case, Account, Contact, Task, EmailMessage, Knowledge, Entitlement, CaseMilestone needed by the workspace, and access to the Apex controller classes.

## Validate: User Story 1 — View Full Case Context at a Glance

1. Open the App Launcher → **Support Operations Console**.
2. Search for and select a Case that has an Account, Contact, and an active Entitlement/Milestone.
3. **Expected**: case summary (number, subject, status, priority), customer info (Account + Contact), and SLA progress (state + time remaining) all render together, no navigation required.
4. Repeat with a Case that has no Entitlement.
5. **Expected**: SLA section shows a "no SLA active" state, not an error.

## Validate: User Story 2 — Review Related Work and History

1. Select a Case with existing Tasks and Email Messages.
2. **Expected**: Tasks list shows owner/status/due date; Email history shows sender/timestamp/subject in chronological order; recent activity feed shows recent entries.

## Validate: User Story 3 — Take Action Without Leaving the Workspace

1. On a Case with an open Task, click **Complete** on that Task in the workspace.
2. **Expected**: Task status updates in the workspace immediately; verify on the standard Task record that `Status = Completed`.
3. Reassign a Task to another active User; verify `OwnerId` updated on the Task record.
4. Use **Quick Reply** to send an email from the workspace.
5. **Expected**: a new `EmailMessage` appears in the email history section and the email is actually sent (verify via a test mailbox or debug log if using an org without a real outbound recipient).
6. Change the Case status from the workspace.
7. **Expected**: case summary reflects the new status; standard Case record confirms the change.
8. As a user without edit access to Task/Case (e.g., a read-only profile), attempt each action.
9. **Expected**: action is blocked with a clear permission message; no unhandled error.

## Validate: User Story 4 — Knowledge Surfacing

1. Select a Case whose Subject/Description matches existing published Knowledge articles.
2. **Expected**: top matching articles listed with title and a link to the full article.
3. Select a Case with no matching articles.
4. **Expected**: Knowledge section shows "no matching articles found," not an error.

## Validate: Near-real-time refresh (FR-013, SC-006)

1. Open the same Case in the workspace in two browser sessions (or one workspace + the standard Task/Case record page in another tab).
2. In the second session/tab, complete a Task or update the Case status directly on the standard record.
3. **Expected**: within a few seconds, the first session's workspace reflects the change without a manual refresh.

## Validate: Edge cases / graceful degradation

- Open a Case with no Account/Contact — customer section indicates missing info, page still loads.
- Open a Case as a user without Knowledge access — Knowledge section is omitted/shows an access notice, rest of workspace still loads.
- Open a Case with a large number of related Tasks/Emails — list is paginated ("Load more"), not fully loaded at once.

## Reference

- Data shapes: [data-model.md](data-model.md)
- Apex method contracts: [contracts/apex-controllers.md](contracts/apex-controllers.md)
- Technical decisions and rationale: [research.md](research.md)
