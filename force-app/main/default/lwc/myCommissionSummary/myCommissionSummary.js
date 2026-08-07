import { LightningElement, wire } from "lwc";
import getMyCommissionSummary from "@salesforce/apex/MyCommissionSummaryController.getMyCommissionSummary";

export default class MyCommissionSummary extends LightningElement {
  totalCommission = 0;
  dealCount = 0;
  isLoading = true;
  error;

  @wire(getMyCommissionSummary)
  wiredSummary({ data, error }) {
    this.isLoading = false;
    if (data) {
      this.totalCommission = data.totalCommission;
      this.dealCount = data.dealCount;
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
    }
  }

  get currentYear() {
    return new Date().getFullYear();
  }
}
