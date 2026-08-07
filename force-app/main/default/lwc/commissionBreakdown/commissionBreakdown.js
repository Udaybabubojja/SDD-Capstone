import { LightningElement, api, wire } from "lwc";
import { refreshApex } from "@salesforce/apex";
import { getRecord } from "lightning/uiRecordApi";
import COMMISSION_FIELD from "@salesforce/schema/Opportunity.Commission__c";
import BREAKDOWN_FIELD from "@salesforce/schema/Opportunity.Commission_Tier_Breakdown__c";

const FIELDS = [COMMISSION_FIELD, BREAKDOWN_FIELD];

export default class CommissionBreakdown extends LightningElement {
  @api recordId;

  commissionTotal;
  tierSlices = [];
  hasBreakdown = false;
  isRefreshing = false;
  error;

  wiredResult;

  // Wired directly to the record's own fields via Lightning Data Service
  // (rather than a custom Apex read) so this component auto-refreshes
  // whenever ANY component on the page updates this record (e.g.
  // stagePath advancing/closing Stage, or an inline Amount edit) - LDS
  // invalidates every wired consumer of a record on any updateRecord
  // call to it. The icon-only refresh button (still wired to refreshApex
  // on this same result) covers the one case LDS can't see: the record
  // changing in a different browser session.
  @wire(getRecord, { recordId: "$recordId", fields: FIELDS })
  wiredRecord(result) {
    this.wiredResult = result;
    const { data, error } = result;
    if (data) {
      this.commissionTotal = data.fields.Commission__c.value || 0;
      const breakdownJson = data.fields.Commission_Tier_Breakdown__c.value;
      const slices = breakdownJson ? JSON.parse(breakdownJson) : [];
      this.tierSlices = slices.map((slice) => ({ ...slice, key: slice.tier }));
      this.hasBreakdown = this.tierSlices.length > 0;
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
      this.hasBreakdown = false;
    }
  }

  get refreshLabel() {
    return this.isRefreshing ? "Refreshing…" : "Refresh";
  }

  async handleRefresh() {
    this.isRefreshing = true;
    try {
      await refreshApex(this.wiredResult);
    } finally {
      this.isRefreshing = false;
    }
  }
}
