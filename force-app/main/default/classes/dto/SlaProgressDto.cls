/**
 * Read-only wrapper exposing SLA/milestone progress for a Case to the LWC
 * layer (FR-003). hasEntitlement is false when the Case has no Entitlement
 * assigned (Edge Case: no SLA active).
 */
public class SlaProgressDto {
  @AuraEnabled
  public Boolean hasEntitlement;
  @AuraEnabled
  public String entitlementName;
  @AuraEnabled
  public List<MilestoneDto> milestones;

  public SlaProgressDto(
    Boolean hasEntitlement,
    String entitlementName,
    List<MilestoneDto> milestones
  ) {
    this.hasEntitlement = hasEntitlement;
    this.entitlementName = entitlementName;
    this.milestones = milestones;
  }
}
