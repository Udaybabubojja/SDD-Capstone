import { LightningElement, api, wire } from "lwc";
import getSlaProgress from "@salesforce/apex/CaseWorkspaceController.getSlaProgress";

const STATE_COLOR_CLASS = {
  OnTrack: "slds-text-color_success",
  AtRisk: "slds-text-color_warning",
  Breached: "slds-text-color_error",
  Completed: "slds-text-color_weak"
};

/**
 * Displays SLA/milestone progress (FR-003), including the no-SLA-active and
 * breached/at-risk/on-track/completed visual states.
 */
export default class SlaProgressPanel extends LightningElement {
  @api caseId;

  progress;
  errorMessage;

  @wire(getSlaProgress, { caseId: "$caseId" })
  wiredProgress({ data, error }) {
    if (data) {
      this.progress = data;
      this.errorMessage = undefined;
    } else if (error) {
      this.progress = undefined;
      this.errorMessage = this.extractErrorMessage(error);
    }
  }

  get hasError() {
    return !!this.errorMessage;
  }

  get hasProgress() {
    return !!this.progress && !this.hasError;
  }

  get hasEntitlement() {
    return !!(this.progress && this.progress.hasEntitlement);
  }

  get milestoneRows() {
    if (!this.progress || !this.progress.milestones) {
      return [];
    }
    return this.progress.milestones.map((milestone) => ({
      ...milestone,
      colorClass:
        STATE_COLOR_CLASS[milestone.state] || "slds-text-color_default"
    }));
  }

  get hasMilestones() {
    return this.milestoneRows.length > 0;
  }

  extractErrorMessage(error) {
    return (
      (error && error.body && error.body.message) ||
      "Unable to load SLA progress."
    );
  }
}
