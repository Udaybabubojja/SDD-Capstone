/**
 * Read-only wrapper exposing Contact fields to the LWC layer (FR-002).
 */
public class ContactDto {
  @AuraEnabled
  public Id contactId;
  @AuraEnabled
  public String name;
  @AuraEnabled
  public String email;
  @AuraEnabled
  public String phone;

  public ContactDto(Contact con) {
    this.contactId = con.Id;
    this.name = con.Name;
    this.email = con.Email;
    this.phone = con.Phone;
  }
}
