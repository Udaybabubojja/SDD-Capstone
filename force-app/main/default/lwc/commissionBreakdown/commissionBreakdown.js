import { LightningElement, api, wire } from "lwc";
import { refreshApex } from "@salesforce/apex";
import getCommissionBreakdown from "@salesforce/apex/CommissionBreakdownController.getCommissionBreakdown";

export default class CommissionBreakdown extends LightningElement {
  @api recordId;

  commissionTotal;
  tierSlices = [];
  hasBreakdown = false;
  isRefreshing = false;
  error;

  wiredResult;

  @wire(getCommissionBreakdown, { opportunityId: "$recordId" })
  wiredBreakdown(result) {
    this.wiredResult = result;
    const { data, error } = result;
    if (data) {
      this.commissionTotal = data.commissionTotal;
      const pillVariants = ["rcc-pill-t1", "rcc-pill-t2", "rcc-pill-t3"];
      this.tierSlices = (data.tierSlices || []).map((slice, index) => ({
        ...slice,
        key: slice.tier,
        pillClass: `rcc-tier-pill ${pillVariants[index % pillVariants.length]}`
      }));
      this.hasBreakdown = this.tierSlices.length > 0;
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
      this.hasBreakdown = false;
    }
  }

  get spinnerClass() {
    return this.isRefreshing ? "rcc-refresh-icon rcc-spin" : "rcc-refresh-icon";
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
