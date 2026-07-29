import { LightningElement, api, wire } from "lwc";
import getCaseSummary from "@salesforce/apex/CaseWorkspaceController.getCaseSummary";

/**
 * Displays the case summary and customer information sections (FR-001, FR-002).
 */
export default class CaseSummaryPanel extends LightningElement {
  @api caseId;

  summary;
  errorMessage;

  @wire(getCaseSummary, { caseId: "$caseId" })
  wiredSummary({ data, error }) {
    if (data) {
      this.summary = data;
      this.errorMessage = undefined;
    } else if (error) {
      this.summary = undefined;
      this.errorMessage = this.extractErrorMessage(error);
    }
  }

  get hasError() {
    return !!this.errorMessage;
  }

  get hasSummary() {
    return !!this.summary && !this.hasError;
  }

  get hasAccount() {
    return !!(this.summary && this.summary.account);
  }

  get hasContact() {
    return !!(this.summary && this.summary.contact);
  }

  get hasNoCustomerInfo() {
    return this.hasSummary && !this.hasAccount && !this.hasContact;
  }

  extractErrorMessage(error) {
    return (
      (error && error.body && error.body.message) ||
      "Unable to load case summary."
    );
  }
}
