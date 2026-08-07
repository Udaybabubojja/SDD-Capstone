import { LightningElement, api, wire } from "lwc";
import getCommissionBreakdown from "@salesforce/apex/CommissionBreakdownController.getCommissionBreakdown";

export default class CommissionBreakdown extends LightningElement {
  @api recordId;

  commissionTotal;
  tierSlices = [];
  hasBreakdown = false;
  error;

  @wire(getCommissionBreakdown, { opportunityId: "$recordId" })
  wiredBreakdown({ data, error }) {
    if (data) {
      this.commissionTotal = data.commissionTotal;
      this.tierSlices = data.tierSlices || [];
      this.hasBreakdown = this.tierSlices.length > 0;
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
      this.hasBreakdown = false;
    }
  }
}
