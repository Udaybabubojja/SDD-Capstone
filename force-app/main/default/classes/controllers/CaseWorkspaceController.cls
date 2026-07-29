/**
 * Single Apex facade for every @AuraEnabled method the Support Operations
 * Console's Lightning Web Components call. Every method here is a thin
 * delegation to a Service class — no query/DML or business logic lives in
 * this class. Declared `with sharing` so Service/Selector layers declared
 * `inherited sharing` run under this controller's (the running user's)
 * sharing rules.
 *
 * Methods are added incrementally per user story:
 *  - searchCases: Foundational (case search/select, FR-012)
 *  - getCaseSummary / updateCaseStatus: User Story 1 / User Story 3
 *  - getSlaProgress: User Story 1
 *  - getCaseTasks / completeTask / reassignTask: User Story 2 / User Story 3
 *  - getCaseEmails / sendQuickReply: User Story 2 / User Story 3
 *  - getRelevantArticles: User Story 4
 *  - getRecentActivity: User Story 2
 */
public with sharing class CaseWorkspaceController {
  @AuraEnabled
  public static List<CaseSearchResultDto> searchCases(String searchTerm) {
    try {
      return new CaseService().searchCases(searchTerm);
    } catch (Exception e) {
      throw toAuraHandledException(e);
    }
  }

  @AuraEnabled(cacheable=true)
  public static CaseSummaryDto getCaseSummary(Id caseId) {
    try {
      return new CaseService().getCaseSummary(caseId);
    } catch (Exception e) {
      throw toAuraHandledException(e);
    }
  }

  @AuraEnabled(cacheable=true)
  public static SlaProgressDto getSlaProgress(Id caseId) {
    try {
      return new SlaService().getSlaProgress(caseId);
    } catch (Exception e) {
      throw toAuraHandledException(e);
    }
  }

  /**
   * AuraHandledException.getMessage() returns a generic "Script-thrown
   * exception" on the client unless setMessage() is called explicitly —
   * this helper ensures the real message always reaches the LWC (FR-018).
   */
  private static AuraHandledException toAuraHandledException(Exception e) {
    AuraHandledException ahe = new AuraHandledException(e.getMessage());
    ahe.setMessage(e.getMessage());
    return ahe;
  }
}
