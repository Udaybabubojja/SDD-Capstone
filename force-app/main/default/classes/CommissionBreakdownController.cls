/**
 * Controller for the commissionBreakdown LWC. Read-only; implements the
 * contract in specs/001-commission-calculation-engine/contracts/apex-controller-contract.md.
 * `with sharing` (CLAUDE.md default) - unlike CommissionRateSelector, this
 * reads Opportunity data and must respect the running user's record access.
 */
public with sharing class CommissionBreakdownController {
  public class CommissionBreakdownDTO {
    @AuraEnabled
    public Decimal commissionTotal;
    @AuraEnabled
    public List<CommissionCalculationService.TierSlice> tierSlices;
  }

  @AuraEnabled(cacheable=true)
  public static CommissionBreakdownDTO getCommissionBreakdown(
    Id opportunityId
  ) {
    List<Opportunity> matches = [
      SELECT Commission__c, Commission_Tier_Breakdown__c
      FROM Opportunity
      WHERE Id = :opportunityId
      WITH USER_MODE
    ];

    if (matches.isEmpty()) {
      throw new AuraHandledException(
        'Opportunity not found or not accessible.'
      );
    }

    Opportunity opp = matches[0];
    CommissionBreakdownDTO dto = new CommissionBreakdownDTO();
    dto.commissionTotal = opp.Commission__c == null ? 0 : opp.Commission__c;
    dto.tierSlices = String.isBlank(opp.Commission_Tier_Breakdown__c)
      ? new List<CommissionCalculationService.TierSlice>()
      : (List<CommissionCalculationService.TierSlice>) JSON.deserialize(
          opp.Commission_Tier_Breakdown__c,
          List<CommissionCalculationService.TierSlice>.class
        );
    return dto;
  }
}
