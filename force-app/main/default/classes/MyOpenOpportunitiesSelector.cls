/**
 * Selector for the Home dashboard's Opportunities table
 * (specs/002-commission-console-app, User Story 4). `with sharing`
 * (CLAUDE.md default) - explicitly filters by OwnerId = running user
 * (spec FR-008) rather than relying on sharing visibility alone, same
 * reasoning as MyCommissionSummarySelector.
 */
public with sharing class MyOpenOpportunitiesSelector {
  public class Row {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String accountName;
    @AuraEnabled
    public Decimal amount;
    @AuraEnabled
    public Decimal commission;
    @AuraEnabled
    public String stageName;
    @AuraEnabled
    public Boolean isWon;
    @AuraEnabled
    public Boolean isClosed;
  }

  // Most-recently-touched 50 Opportunities is a deliberate, documented
  // bound (spec.md does not require the full history) - a dashboard
  // table, not a full list view (the standard Opportunities tab already
  // provides that).
  private static final Integer MAX_ROWS = 50;

  public List<Row> getMyOpportunities() {
    List<Row> rows = new List<Row>();
    for (Opportunity opp : [
      SELECT
        Id,
        Name,
        Account.Name,
        Amount,
        Commission__c,
        StageName,
        IsWon,
        IsClosed
      FROM Opportunity
      WHERE OwnerId = :UserInfo.getUserId()
      ORDER BY LastModifiedDate DESC
      LIMIT :MAX_ROWS
    ]) {
      Row row = new Row();
      row.id = opp.Id;
      row.name = opp.Name;
      row.accountName = opp.Account != null ? opp.Account.Name : null;
      row.amount = opp.Amount;
      row.commission = opp.Commission__c;
      row.stageName = opp.StageName;
      row.isWon = opp.IsWon;
      row.isClosed = opp.IsClosed;
      rows.add(row);
    }
    return rows;
  }
}
