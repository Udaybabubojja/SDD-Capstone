/**
 * Selector for Account and Contact records used to enrich the Case summary
 * with customer information (FR-002). Kept separate from CaseSelector so each
 * selector owns exactly one object's query surface.
 */
public inherited sharing class AccountContactSelector {
  public Map<Id, Account> selectAccountsByIds(Set<Id> accountIds) {
    Map<Id, Account> results = new Map<Id, Account>();
    if (accountIds == null || accountIds.isEmpty()) {
      return results;
    }
    for (Account acc : [
      SELECT Id, Name, Phone, Website
      FROM Account
      WHERE Id IN :accountIds
      WITH USER_MODE
    ]) {
      results.put(acc.Id, acc);
    }
    return results;
  }

  public Map<Id, Contact> selectContactsByIds(Set<Id> contactIds) {
    Map<Id, Contact> results = new Map<Id, Contact>();
    if (contactIds == null || contactIds.isEmpty()) {
      return results;
    }
    for (Contact con : [
      SELECT Id, Name, Email, Phone
      FROM Contact
      WHERE Id IN :contactIds
      WITH USER_MODE
    ]) {
      results.put(con.Id, con);
    }
    return results;
  }
}
