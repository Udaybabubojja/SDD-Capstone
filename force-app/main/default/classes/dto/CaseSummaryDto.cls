/**
 * Read-only wrapper exposing the Case summary + customer info to the LWC
 * layer (FR-001, FR-002). Account/Contact are nullable to represent an
 * orphaned/anonymous Case (see spec.md Edge Cases).
 */
public class CaseSummaryDto {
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
  public String origin;
  @AuraEnabled
  public AccountDto account;
  @AuraEnabled
  public ContactDto contact;

  public CaseSummaryDto(Case caseRecord, Account acc, Contact con) {
    this.caseId = caseRecord.Id;
    this.caseNumber = caseRecord.CaseNumber;
    this.subject = caseRecord.Subject;
    this.status = caseRecord.Status;
    this.priority = caseRecord.Priority;
    this.origin = caseRecord.Origin;
    this.account = acc == null ? null : new AccountDto(acc);
    this.contact = con == null ? null : new ContactDto(con);
  }
}
