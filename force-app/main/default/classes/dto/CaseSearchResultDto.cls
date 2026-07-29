/**
 * Read-only wrapper for a single case-search result row on the workspace's
 * case search/select screen (FR-012).
 */
public class CaseSearchResultDto {
  @AuraEnabled
  public Id caseId;
  @AuraEnabled
  public String caseNumber;
  @AuraEnabled
  public String subject;
  @AuraEnabled
  public String status;
  @AuraEnabled
  public String priority;
  @AuraEnabled
  public String accountName;

  public CaseSearchResultDto(Case caseRecord, String accountName) {
    this.caseId = caseRecord.Id;
    this.caseNumber = caseRecord.CaseNumber;
    this.subject = caseRecord.Subject;
    this.status = caseRecord.Status;
    this.priority = caseRecord.Priority;
    this.accountName = accountName;
  }
}
