# Contracts: Apex Controller Methods (LWC ↔ Apex boundary)

All `@AuraEnabled` methods the workspace's LWCs depend on are exposed through a **single facade controller, `CaseWorkspaceController`**. The controller itself contains no query/DML or business logic — every method is a one-line delegation to a Service class, which in turn delegates to a Selector class, per the project's layered architecture (LWC → Apex Controller → Service Layer → Selector Layer → Standard Objects). Grouping all methods behind one controller class keeps the LWC-facing API surface centralized and avoids one controller class per UI section, while the Service/Selector layers underneath remain split by concern (Case, SLA, Task, Email, Knowledge, Activity) so business logic stays modular and independently testable.

Every method enforces FLS/sharing (`WITH USER_MODE` / `Security.stripInaccessible`) in its underlying Service call and throws an `AuraHandledException` with a user-safe message on permission or validation failure (supports FR-009, FR-017, FR-018). `WITH USER_MODE` is used rather than the older `WITH SECURITY_ENFORCED`, which a Phase 1 deployment validation dry-run confirmed is fully removed ("no longer supported") on this org's API version.

## CaseWorkspaceController

```
// --- Case search / select (FR-012) — delegates to CaseService ---

searchCases(String searchTerm) : List<CaseSearchResult>
  - CaseSearchResult: { Id caseId, String caseNumber, String subject, String status,
                        String priority, String accountName }
  - Returns cases matching searchTerm (SOSL) that the running user can see, capped at 25 results.

// --- Case summary, customer info, status update (FR-001, FR-002, FR-016) — delegates to CaseService ---

getCaseSummary(Id caseId) : CaseSummaryDto
  - CaseSummaryDto: { Id caseId, String caseNumber, String subject, String status,
                      String priority, String origin,
                      AccountDto account,   // nullable
                      ContactDto contact }  // nullable
  - AccountDto: { Id accountId, String name, String phone, String website }
  - ContactDto: { Id contactId, String name, String email, String phone }

updateCaseStatus(Id caseId, String newStatus) : CaseSummaryDto
  - Throws AuraHandledException if the user lacks edit access on Case.Status,
    or if the update fails validation/automation (message passed through, FR-018).

// --- SLA / milestone progress (FR-003) — delegates to SlaService ---

getSlaProgress(Id caseId) : SlaProgressDto
  - SlaProgressDto: { Boolean hasEntitlement, String entitlementName,
                      List<MilestoneDto> milestones }
  - MilestoneDto: { Id milestoneId, String milestoneTypeName, Boolean isCompleted,
                    Boolean isViolated, Datetime targetDate, Datetime completionDate,
                    String timeRemainingDisplay, String state }
    // timeRemainingDisplay is the standard CaseMilestone.TimeRemainingInMins value,
    // which is itself a String ("Min:Sec") — surfaced for display, not parsed.
    // state ∈ { "OnTrack", "AtRisk", "Breached", "Completed" }
  - hasEntitlement = false when Case.EntitlementId is null (Edge Case: no SLA active).

// --- Related Tasks + actions (FR-004, FR-014) — delegates to TaskService ---

getCaseTasks(Id caseId, Integer pageSize, Integer pageOffset) : TaskPageDto
  - TaskPageDto: { List<TaskDto> tasks, Boolean hasMore }
  - TaskDto: { Id taskId, String subject, String status, String priority,
              Id ownerId, String ownerName, Date activityDate }

completeTask(Id taskId) : TaskDto
  - Sets Status = 'Completed'. Throws AuraHandledException on permission/validation failure.

reassignTask(Id taskId, Id newOwnerId) : TaskDto
  - Sets OwnerId = newOwnerId. Throws AuraHandledException if newOwnerId is inactive/inaccessible
    or the user lacks transfer/edit rights.

// --- Email history + quick reply (FR-005, FR-015) — delegates to EmailService ---

getCaseEmails(Id caseId, Integer pageSize, Integer pageOffset) : EmailPageDto
  - EmailPageDto: { List<EmailMessageDto> emails, Boolean hasMore }
  - EmailMessageDto: { Id emailId, String subject, String fromAddress, String toAddress,
                      Datetime messageDate, Boolean incoming, String bodySnippet }

sendQuickReply(Id caseId, String subject, String body) : EmailMessageDto
  - Sends via Messaging.SingleEmailMessage to the Case's Contact (or primary email-to-case
    recipient), creates the resulting EmailMessage association.
  - Throws AuraHandledException if the user lacks Send Email permission or the Case has
    no resolvable recipient address.

// --- Knowledge articles (FR-006) — delegates to KnowledgeService ---

getRelevantArticles(Id caseId, Integer maxResults) : List<KnowledgeArticleDto>
  - KnowledgeArticleDto: { Id articleId, String title, String urlName, String summary,
                          String articleType }
  - Empty list when no matches (Edge Case), or when the user lacks Knowledge access
    (section omitted client-side per FR-009).

// --- Recent activity feed (FR-007) — delegates to ActivityService ---

getRecentActivity(Id caseId, Integer maxResults) : List<ActivityEntryDto>
  - ActivityEntryDto: { Datetime occurredAt, String actorName, String description,
                        String activityType }
    // activityType ∈ { "TaskChange", "EmailSent", "EmailReceived", "FieldChange",
    //                   "MilestoneUpdate" }
```

## Service layer (unchanged responsibilities, now the sole home of business logic)

`CaseWorkspaceController` has no logic of its own beyond argument pass-through and re-throwing service exceptions as `AuraHandledException`. Each method above maps 1:1 to a method on one of: `CaseService`, `SlaService`, `TaskService`, `EmailService`, `KnowledgeService`, `ActivityService` — see `plan.md` Project Structure for the class list. This keeps the controller thin and swappable (e.g., a future batch/Flow entry point can call the same Services directly without going through the controller) while giving LWC consumers one class to import (`c/caseWorkspaceController` Apex reference) instead of seven.

## Change notification contract (near-real-time refresh, FR-013)

Each child LWC subscribes to the standard Change Data Capture channels for its backing object(s) via `lightning/empApi`:

```
/data/CaseChangeEvent
/data/TaskChangeEvent
/data/EmailMessageChangeEvent
/data/CaseMilestoneChangeEvent
```

On a matching event where the changed record's `CaseId`/`WhatId`/`ParentId` equals the case in context, the owning child component re-invokes the relevant `CaseWorkspaceController` method (`refreshApex` where wired, direct imperative call otherwise). No custom Platform Event or Apex publisher is introduced (see `research.md` §2).
