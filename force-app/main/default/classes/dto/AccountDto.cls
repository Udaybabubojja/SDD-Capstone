/**
 * Read-only wrapper exposing Account fields to the LWC layer (FR-002).
 */
public class AccountDto {
  @AuraEnabled
  public Id accountId;
  @AuraEnabled
  public String name;
  @AuraEnabled
  public String phone;
  @AuraEnabled
  public String website;

  public AccountDto(Account acc) {
    this.accountId = acc.Id;
    this.name = acc.Name;
    this.phone = acc.Phone;
    this.website = acc.Website;
  }
}
