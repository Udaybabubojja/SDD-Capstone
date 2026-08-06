# Apex Controller Contract: CommissionBreakdownController

The only interface this feature exposes beyond the org's own data model is the `@AuraEnabled` method the `commissionBreakdown` LWC calls. This is a read-only contract — it never writes.

## `getCommissionBreakdown(Id opportunityId)`

**Signature**:

```apex
@AuraEnabled(cacheable=true)
public static CommissionBreakdownDTO getCommissionBreakdown(Id opportunityId)
```

**Input**: a single Opportunity Id (the record the LWC is placed on).

**Output** (`CommissionBreakdownDTO`, an inner class of the controller — no separate schema object):

```json
{
  "commissionTotal": 2350.0,
  "tierSlices": [
    { "tier": 1, "amount": 5000.0, "rate": 0.05, "commission": 250.0 },
    { "tier": 2, "amount": 30000.0, "rate": 0.07, "commission": 2100.0 }
  ]
}
```

- `commissionTotal` mirrors `Opportunity.Commission__c` for the given Id.
- `tierSlices` is parsed from `Opportunity.Commission_Tier_Breakdown__c` (see data-model.md); an empty list if the Opportunity has never been Closed Won.

**Errors**: throws `AuraHandledException` if `opportunityId` does not resolve to a record visible to the running user (record-level access is enforced — this controller is `with sharing`, unlike the configuration selector).

**Contract stability**: this method is the only thing the LWC depends on; the Service/Selector classes behind it may be refactored freely as long as this signature and output shape are preserved.
