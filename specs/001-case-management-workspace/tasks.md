---

description: "Task list for implementing the Unified Case Management Workspace"
---

# Tasks: Unified Case Management Workspace

**Input**: Design documents from `/specs/001-case-management-workspace/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/apex-controllers.md](contracts/apex-controllers.md), [quickstart.md](quickstart.md)

**Tests**: Included. CLAUDE.md's Definition of Done requires "Unit tests are written and passing" for every feature, so Apex (`@isTest`) and LWC (`sfdx-lwc-jest`) test tasks are part of each story's implementation, not optional add-ons.

**Organization**: Tasks are grouped by user story (from spec.md, in priority order) to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: Which user story this task belongs to (US1, US2, US3, US4)
- Exact file paths are included in every description

## Path Conventions

Single Salesforce DX package per `sfdx-project.json` — all paths are under `force-app/main/default/`. Apex is split into `classes/controllers/`, `classes/services/`, `classes/selectors/`, `classes/dto/`, `classes/testutils/` per the layered architecture in `plan.md`. LWC components live one-per-workspace-section under `lwc/`.

**Important — shared-file tasks**: All `@AuraEnabled` methods live in the single facade `CaseWorkspaceController.cls` (per the architecture decision to consolidate 7 controllers into one). Every story therefore has one task that edits this same file to add its methods. Those tasks are never marked `[P]` relative to each other and must run in the task-ID order given below. The same applies to `TaskService.cls`, `TaskServiceTest.cls`, `EmailService.cls`, `EmailServiceTest.cls`, `CaseService.cls`, `relatedTasksList` (component + test), `emailHistoryPanel` (component + test), and `caseSummaryPanel` (component + test) — each is created in one story and extended in a later story.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project/metadata scaffolding shared by every story

- [ ] T001 Create Apex layered folder structure (`controllers/`, `services/`, `selectors/`, `dto/`, `testutils/`) under `force-app/main/default/classes/`
- [ ] T002 [P] Create empty LWC component scaffolds (bundle folder + `.js`/`.html`/`.js-meta.xml`) for `caseWorkspaceApp`, `caseWorkspace`, `caseSummaryPanel`, `slaProgressPanel`, `relatedTasksList`, `emailHistoryPanel`, `knowledgeArticlesPanel`, `recentActivityFeed` under `force-app/main/default/lwc/`
- [ ] T003 [P] Create `Support_Operations_Console` CustomApplication metadata in `force-app/main/default/applications/Support_Operations_Console.app-meta.xml`
- [ ] T004 [P] Create `Support_Operations_Console` CustomTab metadata (hosting `caseWorkspaceApp`) in `force-app/main/default/tabs/Support_Operations_Console.tab-meta.xml`
- [ ] T005 [P] Create `Support_Operations_Console` FlexiPage (App Page) metadata in `force-app/main/default/flexipages/Support_Operations_Console.flexipage-meta.xml`
- [ ] T006 [P] Create `Support_Ops_Console_User` permission set shell (app + tab visibility only, no object permissions yet) in `force-app/main/default/permissionsets/Support_Ops_Console_User.permissionset-meta.xml`
- [ ] T007 Create `ChangeDataCaptureEnabledEntity` metadata enabling CDC on Case, Task, EmailMessage, and CaseMilestone (per research.md §2) under `force-app/main/default/objects/`

**Checkpoint**: Metadata scaffolding exists; no business logic yet.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Selector layer, shared DTOs, the controller facade skeleton, the app shell, and the message channel — everything every user story builds on.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [ ] T008 [P] Create `CaseSelector.cls` (SOQL for Case incl. Account/Contact/Entitlement lookups) in `force-app/main/default/classes/selectors/CaseSelector.cls`
- [ ] T009 [P] Create `AccountContactSelector.cls` in `force-app/main/default/classes/selectors/AccountContactSelector.cls`
- [ ] T010 [P] Create `EntitlementMilestoneSelector.cls` (Entitlement + CaseMilestone queries) in `force-app/main/default/classes/selectors/EntitlementMilestoneSelector.cls`
- [ ] T011 [P] Create `TaskSelector.cls` in `force-app/main/default/classes/selectors/TaskSelector.cls`
- [ ] T012 [P] Create `EmailMessageSelector.cls` in `force-app/main/default/classes/selectors/EmailMessageSelector.cls`
- [ ] T013 [P] Create `KnowledgeArticleSelector.cls` (SOSL-based) in `force-app/main/default/classes/selectors/KnowledgeArticleSelector.cls`
- [ ] T014 [P] Create shared DTO classes (`CaseSummaryDto`, `AccountDto`, `ContactDto`) in `force-app/main/default/classes/dto/`
- [ ] T015 [P] Create `TestDataFactory.cls` (builders for Account/Contact/Case/Entitlement/CaseMilestone/Task/EmailMessage test records) in `force-app/main/default/classes/testutils/TestDataFactory.cls`
- [ ] T016 Create `CaseWorkspaceController.cls` facade skeleton (class declaration + ApexDoc only, no business methods yet) in `force-app/main/default/classes/controllers/CaseWorkspaceController.cls`
- [ ] T017 Implement `CaseService.searchCases` in `force-app/main/default/classes/services/CaseService.cls` (depends on T008, T009)
- [ ] T018 Add `searchCases(String searchTerm)` to `CaseWorkspaceController.cls` (depends on T016, T017)
- [ ] T019 [P] Create `caseWorkspaceApp` LWC (App Page root: case search input + result list, calls `searchCases`) in `force-app/main/default/lwc/caseWorkspaceApp`
- [ ] T020 Create `caseWorkspace` parent LWC shell (accepts `caseId`, renders child panel placeholders) in `force-app/main/default/lwc/caseWorkspace` (depends on T019)
- [ ] T021 Create `CaseWorkspaceChannel` Lightning Message Channel metadata in `force-app/main/default/messageChannels/CaseWorkspaceChannel.messageChannel-meta.xml`
- [ ] T022 Wire `caseWorkspaceApp` to navigate into `caseWorkspace` with the selected `caseId` in `force-app/main/default/lwc/caseWorkspaceApp` (depends on T020)

**Checkpoint**: Foundation ready — user story implementation can now begin.

---

## Phase 3: User Story 1 - View Full Case Context at a Glance (Priority: P1) 🎯 MVP

**Goal**: Case summary, customer information, and SLA/milestone progress all visible together with no extra navigation.

**Independent Test**: Open a Case in the workspace and confirm case summary + customer info + SLA progress (or "no SLA active") render without navigating away; repeat for a Case with no Entitlement.

### Tests for User Story 1

- [ ] T023 [P] [US1] Apex test `getCaseSummary` (with/without Account/Contact) in `force-app/main/default/classes/controllers/CaseWorkspaceControllerTest.cls`
- [ ] T024 [P] [US1] Apex test `SlaServiceTest` covering OnTrack/AtRisk/Breached/Completed/no-entitlement states in `force-app/main/default/classes/services/SlaServiceTest.cls`
- [ ] T025 [P] [US1] Jest test `caseSummaryPanel.test.js` in `force-app/main/default/lwc/caseSummaryPanel/__tests__/caseSummaryPanel.test.js`
- [ ] T026 [P] [US1] Jest test `slaProgressPanel.test.js` in `force-app/main/default/lwc/slaProgressPanel/__tests__/slaProgressPanel.test.js`

### Implementation for User Story 1

- [ ] T027 [P] [US1] Implement `CaseService.getCaseSummary` in `force-app/main/default/classes/services/CaseService.cls` (depends on T008, T009)
- [ ] T028 [P] [US1] Implement `SlaService.getSlaProgress` with OnTrack/AtRisk/Breached/Completed state derivation in `force-app/main/default/classes/services/SlaService.cls` (depends on T010)
- [ ] T029 [US1] Add `getCaseSummary` and `getSlaProgress` methods to `CaseWorkspaceController.cls` (depends on T027, T028, T018)
- [ ] T030 [P] [US1] Create `caseSummaryPanel` LWC (case summary + customer info display) in `force-app/main/default/lwc/caseSummaryPanel`
- [ ] T031 [P] [US1] Create `slaProgressPanel` LWC (SLA/milestone progress incl. no-SLA and breached/at-risk/on-track visual states) in `force-app/main/default/lwc/slaProgressPanel`
- [ ] T032 [US1] Wire `caseSummaryPanel` and `slaProgressPanel` into `caseWorkspace` parent LWC in `force-app/main/default/lwc/caseWorkspace` (depends on T030, T031, T020)
- [ ] T033 [US1] Add Case/Account/Contact/Entitlement/CaseMilestone read object & field permissions to `Support_Ops_Console_User` permission set in `force-app/main/default/permissionsets/Support_Ops_Console_User.permissionset-meta.xml`

**Checkpoint**: User Story 1 is fully functional and independently testable/demoable (MVP).

---

## Phase 4: User Story 2 - Review Related Work and History Without Leaving the Case (Priority: P2)

**Goal**: Related Tasks, Email history, and a recent activity feed all visible in the workspace.

**Independent Test**: Open a Case with existing Tasks and Email Messages; confirm both display with a chronological/status-grouped recent activity feed.

### Tests for User Story 2

- [ ] T034 [P] [US2] Apex test `TaskServiceTest.getCaseTasks` pagination in `force-app/main/default/classes/services/TaskServiceTest.cls`
- [ ] T035 [P] [US2] Apex test `EmailServiceTest.getCaseEmails` chronological ordering/pagination in `force-app/main/default/classes/services/EmailServiceTest.cls`
- [ ] T036 [P] [US2] Apex test `ActivityServiceTest.getRecentActivity` in `force-app/main/default/classes/services/ActivityServiceTest.cls`
- [ ] T037 [P] [US2] Jest test `relatedTasksList.test.js` in `force-app/main/default/lwc/relatedTasksList/__tests__/relatedTasksList.test.js`
- [ ] T038 [P] [US2] Jest test `emailHistoryPanel.test.js` in `force-app/main/default/lwc/emailHistoryPanel/__tests__/emailHistoryPanel.test.js`
- [ ] T039 [P] [US2] Jest test `recentActivityFeed.test.js` in `force-app/main/default/lwc/recentActivityFeed/__tests__/recentActivityFeed.test.js`

### Implementation for User Story 2

- [ ] T040 [P] [US2] Implement `TaskService.getCaseTasks` (paginated) in `force-app/main/default/classes/services/TaskService.cls` (depends on T011)
- [ ] T041 [P] [US2] Implement `EmailService.getCaseEmails` (paginated, chronological) in `force-app/main/default/classes/services/EmailService.cls` (depends on T012)
- [ ] T042 [P] [US2] Implement `ActivityService.getRecentActivity` (aggregated across Task/Email/Milestone changes) in `force-app/main/default/classes/services/ActivityService.cls` (depends on T010, T011, T012)
- [ ] T043 [US2] Add `getCaseTasks`, `getCaseEmails`, `getRecentActivity` methods to `CaseWorkspaceController.cls` (depends on T040, T041, T042, T029)
- [ ] T044 [P] [US2] Create `relatedTasksList` LWC (read-only paginated Task display) in `force-app/main/default/lwc/relatedTasksList`
- [ ] T045 [P] [US2] Create `emailHistoryPanel` LWC (read-only paginated email history display) in `force-app/main/default/lwc/emailHistoryPanel`
- [ ] T046 [P] [US2] Create `recentActivityFeed` LWC in `force-app/main/default/lwc/recentActivityFeed`
- [ ] T047 [US2] Wire `relatedTasksList`, `emailHistoryPanel`, `recentActivityFeed` into `caseWorkspace` parent LWC (depends on T044, T045, T046, T032)
- [ ] T048 [US2] Add Task/EmailMessage read object & field permissions to `Support_Ops_Console_User` permission set

**Checkpoint**: User Stories 1 and 2 both work independently.

---

## Phase 5: User Story 3 - Take Action on a Case Without Leaving the Workspace (Priority: P2)

**Goal**: Complete/reassign a Task, send a quick email reply, and update Case status directly from the workspace, with permission and validation errors surfaced clearly.

**Independent Test**: On a Case with an open Task, mark it complete from the workspace and confirm the underlying Task record updates immediately; repeat for reassignment, quick reply, and status update; confirm a permission-denied action is blocked with a clear message.

**Note**: This story extends components/classes created in US1 (`caseSummaryPanel`, `CaseService`) and US2 (`relatedTasksList`, `emailHistoryPanel`, `TaskService`, `TaskServiceTest`, `EmailService`, `EmailServiceTest`) — those tasks below are sequential (not `[P]`) with respect to each other since they touch already-existing files.

### Tests for User Story 3

- [ ] T049 [US3] Apex test `TaskService.completeTask`/`reassignTask` incl. permission-denied and validation-failure scenarios in `force-app/main/default/classes/services/TaskServiceTest.cls` (extends T034's file)
- [ ] T050 [US3] Apex test `EmailService.sendQuickReply` in `force-app/main/default/classes/services/EmailServiceTest.cls` (extends T035's file)
- [ ] T051 [P] [US3] Apex test `CaseServiceTest.updateCaseStatus` incl. permission/validation handling in `force-app/main/default/classes/services/CaseServiceTest.cls`
- [ ] T052 [US3] Jest test: `relatedTasksList` complete/reassign actions in `force-app/main/default/lwc/relatedTasksList/__tests__/relatedTasksList.test.js` (extends T037's file)
- [ ] T053 [US3] Jest test: `emailHistoryPanel` quick reply send in `force-app/main/default/lwc/emailHistoryPanel/__tests__/emailHistoryPanel.test.js` (extends T038's file)
- [ ] T054 [US3] Jest test: `caseSummaryPanel` status update action in `force-app/main/default/lwc/caseSummaryPanel/__tests__/caseSummaryPanel.test.js` (extends T025's file)

### Implementation for User Story 3

- [ ] T055 [US3] Implement `TaskService.completeTask` and `reassignTask` (`stripInaccessible`-guarded DML) in `force-app/main/default/classes/services/TaskService.cls` (extends T040's file)
- [ ] T056 [US3] Implement `EmailService.sendQuickReply` (`Messaging.SingleEmailMessage`) in `force-app/main/default/classes/services/EmailService.cls` (extends T041's file)
- [ ] T057 [US3] Implement `CaseService.updateCaseStatus` in `force-app/main/default/classes/services/CaseService.cls` (extends T027's file)
- [ ] T058 [US3] Add `completeTask`, `reassignTask`, `sendQuickReply`, `updateCaseStatus` methods to `CaseWorkspaceController.cls` (depends on T055, T056, T057, T043)
- [ ] T059 [US3] Add Complete/Reassign action controls + permission/error handling to `relatedTasksList` LWC (extends T044's component)
- [ ] T060 [US3] Add Quick Reply compose/send UI + permission/error handling to `emailHistoryPanel` LWC (extends T045's component)
- [ ] T061 [US3] Add Case status update control + permission/error handling to `caseSummaryPanel` LWC (extends T030's component)
- [ ] T062 [US3] Add Task (`Status`/`OwnerId`) edit, Case (`Status`) edit, and Send Email permissions to `Support_Ops_Console_User` permission set

**Checkpoint**: User Stories 1, 2, and 3 all work independently.

---

## Phase 6: User Story 4 - Find Relevant Knowledge Without Searching Separately (Priority: P3)

**Goal**: Knowledge articles relevant to the Case's subject/description surfaced automatically.

**Independent Test**: Open a Case whose subject/description matches existing Knowledge articles and confirm the top matches display with title and link; repeat for a Case with no matches.

### Tests for User Story 4

- [ ] T063 [P] [US4] Apex test `KnowledgeServiceTest` (SOSL relevance matching, empty results, no-access) in `force-app/main/default/classes/services/KnowledgeServiceTest.cls`
- [ ] T064 [P] [US4] Jest test `knowledgeArticlesPanel.test.js` in `force-app/main/default/lwc/knowledgeArticlesPanel/__tests__/knowledgeArticlesPanel.test.js`

### Implementation for User Story 4

- [ ] T065 [P] [US4] Implement `KnowledgeService.getRelevantArticles` (SOSL against Case Subject/Description) in `force-app/main/default/classes/services/KnowledgeService.cls` (depends on T013)
- [ ] T066 [US4] Add `getRelevantArticles` method to `CaseWorkspaceController.cls` (depends on T065, T058)
- [ ] T067 [P] [US4] Create `knowledgeArticlesPanel` LWC in `force-app/main/default/lwc/knowledgeArticlesPanel`
- [ ] T068 [US4] Wire `knowledgeArticlesPanel` into `caseWorkspace` parent LWC (depends on T067, T047)
- [ ] T069 [US4] Add Knowledge article read object & field permissions to `Support_Ops_Console_User` permission set

**Checkpoint**: All four user stories are independently functional.

---

## Phase 7: Near-Real-Time Refresh & Cross-Story Integration

**Purpose**: Cross-cutting FR-013/SC-006 behavior that depends on every panel existing — not owned by a single story.

- [ ] T070 Implement Change Data Capture subscription (`lightning/empApi`) for `CaseChangeEvent`, `TaskChangeEvent`, `EmailMessageChangeEvent`, `CaseMilestoneChangeEvent` in `caseWorkspace` parent LWC, publishing refresh signals over `CaseWorkspaceChannel` (depends on T021, T068)
- [ ] T071 [P] Add CDC refresh handler for `CaseChangeEvent` to `caseSummaryPanel` in `force-app/main/default/lwc/caseSummaryPanel`
- [ ] T072 [P] Add CDC refresh handler for `CaseMilestoneChangeEvent` to `slaProgressPanel` in `force-app/main/default/lwc/slaProgressPanel`
- [ ] T073 [P] Add CDC refresh handler for `TaskChangeEvent` to `relatedTasksList` in `force-app/main/default/lwc/relatedTasksList`
- [ ] T074 [P] Add CDC refresh handler for `EmailMessageChangeEvent` to `emailHistoryPanel` in `force-app/main/default/lwc/emailHistoryPanel`
- [ ] T075 Add a 60-second periodic reconciliation fallback refresh in `caseWorkspace` parent LWC (research.md §2 fallback; depends on T070)

**Checkpoint**: Workspace updates automatically as underlying records change (SC-006).

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: Final validation and cleanup spanning all stories

- [ ] T076 [P] Run `npm run lint` and `npm run prettier:verify` across all new Apex/LWC files and fix violations
- [ ] T077 Verify Apex test coverage ≥75% org-wide across all new classes (`sf apex run test --code-coverage`)
- [ ] T078 [P] Update `README.md` with a Support Operations Console overview and deployment steps
- [ ] T079 Execute the full `quickstart.md` validation walkthrough (all 4 user stories + near-real-time refresh + edge cases) end-to-end in a scratch/sandbox org
- [ ] T080 Run `sf project deploy start --dry-run` against a clean org to confirm zero manual configuration is required beyond enabling Entitlement Management (SC-005)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — start immediately
- **Foundational (Phase 2)**: Depends on Setup — BLOCKS all user stories
- **User Story 1 (Phase 3)**: Depends on Foundational only
- **User Story 2 (Phase 4)**: Depends on Foundational only (independent of US1's files)
- **User Story 3 (Phase 5)**: Depends on Foundational **and** extends files created in US1 (`CaseService.cls`, `caseSummaryPanel`) and US2 (`TaskService.cls`/Test, `EmailService.cls`/Test, `relatedTasksList`, `emailHistoryPanel`) — must run after US1 and US2
- **User Story 4 (Phase 6)**: Depends on Foundational; extends `CaseWorkspaceController.cls` (shared file, must follow whichever of US1-3 ran last) but does not otherwise depend on US1-3's business logic
- **Near-Real-Time Refresh (Phase 7)**: Depends on all four user story phases being complete (every panel must exist to wire its refresh handler)
- **Polish (Phase 8)**: Depends on everything above

### User Story Dependencies

- **User Story 1 (P1)**: No dependencies on other stories — true MVP candidate
- **User Story 2 (P2)**: No dependencies on other stories — independently testable alongside US1
- **User Story 3 (P2)**: Builds on US1's case summary panel and US2's task/email panels; cannot be demoed before US1 and US2 exist, though its own acceptance scenarios are independently verifiable once they do
- **User Story 4 (P3)**: No dependencies on US1-3's business logic; only shares the controller file

### Within Each User Story

- Tests are written alongside (not strictly before) implementation tasks, since Apex/LWC test scaffolding here doubles as the coverage requirement rather than a strict red-green TDD gate
- Selectors/Services before Controller methods; Controller methods before LWC wiring; permission set updates last in each story
- Story checkpoint (independent test from spec.md) must pass before moving to the next story

### Parallel Opportunities

- All Setup tasks marked `[P]` (T002-T006) can run in parallel
- All Foundational selector/DTO/test-factory tasks marked `[P]` (T008-T015) can run in parallel
- Within US1: T023-T026 (tests) in parallel; T027-T028 in parallel; T030-T031 in parallel
- Within US2: T034-T039 (tests) in parallel; T040-T042 in parallel; T044-T046 in parallel
- Within US4: T063-T064 in parallel; T065 and T067 in parallel
- US1 and US2 can be built in parallel by different developers (no shared files) since both depend only on Phase 2
- US3 cannot start in parallel with US1/US2 — it extends their files

---

## Parallel Example: User Story 1

```bash
# Launch all tests for User Story 1 together:
Task: "Apex test getCaseSummary in force-app/main/default/classes/controllers/CaseWorkspaceControllerTest.cls"
Task: "Apex test SlaServiceTest in force-app/main/default/classes/services/SlaServiceTest.cls"
Task: "Jest test caseSummaryPanel.test.js in force-app/main/default/lwc/caseSummaryPanel/__tests__/caseSummaryPanel.test.js"
Task: "Jest test slaProgressPanel.test.js in force-app/main/default/lwc/slaProgressPanel/__tests__/slaProgressPanel.test.js"

# Launch service implementations together:
Task: "Implement CaseService.getCaseSummary in force-app/main/default/classes/services/CaseService.cls"
Task: "Implement SlaService.getSlaProgress in force-app/main/default/classes/services/SlaService.cls"

# Launch LWC creation together:
Task: "Create caseSummaryPanel LWC in force-app/main/default/lwc/caseSummaryPanel"
Task: "Create slaProgressPanel LWC in force-app/main/default/lwc/slaProgressPanel"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: run the User Story 1 section of `quickstart.md` independently
5. Deploy/demo if ready

### Incremental Delivery

1. Setup + Foundational → foundation ready
2. Add User Story 1 → validate → deploy/demo (MVP)
3. Add User Story 2 → validate → deploy/demo
4. Add User Story 3 (after US1 & US2, since it extends their files) → validate → deploy/demo
5. Add User Story 4 → validate → deploy/demo
6. Add Near-Real-Time Refresh (Phase 7) once all panels exist → validate
7. Polish (Phase 8) → final deployment validation

### Parallel Team Strategy

With multiple developers:

1. Team completes Setup + Foundational together
2. Once Foundational is done:
   - Developer A: User Story 1
   - Developer B: User Story 2
   - Developer C: User Story 4 (no file overlap with US1/US2 business logic)
3. Once US1 and US2 land, one developer takes User Story 3 (it depends on both)
4. Any developer takes Phase 7 once all panels exist

---

## Notes

- `[P]` tasks = different files, no dependencies
- `[Story]` label maps task to specific user story for traceability
- Tasks touching a shared file across stories (`CaseWorkspaceController.cls`, `TaskService.cls`/Test, `EmailService.cls`/Test, `CaseService.cls`, `relatedTasksList`, `emailHistoryPanel`, `caseSummaryPanel`) are intentionally never marked `[P]` relative to each other — see "Path Conventions" above
- Commit after each task or logical group (continuing this feature's existing pattern of one commit per SDD artifact/milestone)
- Stop at any checkpoint to validate a story independently via `quickstart.md`
- Avoid: vague tasks, unnecessary same-file conflicts, cross-story dependencies that aren't already called out above
