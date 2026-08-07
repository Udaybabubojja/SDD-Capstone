import { LightningElement, api, wire } from "lwc";
import { getRecord, updateRecord } from "lightning/uiRecordApi";
import { getObjectInfo, getPicklistValues } from "lightning/uiObjectInfoApi";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import CloseOpportunityModal from "c/closeOpportunityModal";
import OPPORTUNITY_OBJECT from "@salesforce/schema/Opportunity";
import STAGE_FIELD from "@salesforce/schema/Opportunity.StageName";
import ISWON_FIELD from "@salesforce/schema/Opportunity.IsWon";
import ISCLOSED_FIELD from "@salesforce/schema/Opportunity.IsClosed";

const RECORD_FIELDS = [STAGE_FIELD, ISWON_FIELD, ISCLOSED_FIELD];

export default class StagePath extends LightningElement {
  @api recordId;

  recordTypeId;
  picklistValues = [];
  currentStage;
  isWon = false;
  isClosed = false;
  isSaving = false;
  error;

  @wire(getObjectInfo, { objectApiName: OPPORTUNITY_OBJECT })
  wiredObjectInfo({ data }) {
    if (data) {
      this.recordTypeId = data.defaultRecordTypeId;
    }
  }

  @wire(getPicklistValues, {
    recordTypeId: "$recordTypeId",
    fieldApiName: STAGE_FIELD
  })
  wiredPicklistValues({ data }) {
    if (data) {
      this.picklistValues = data.values;
    }
  }

  @wire(getRecord, { recordId: "$recordId", fields: RECORD_FIELDS })
  wiredRecord({ data, error }) {
    if (data) {
      this.currentStage = data.fields.StageName.value;
      this.isWon = data.fields.IsWon.value;
      this.isClosed = data.fields.IsClosed.value;
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
    }
  }

  // Every real Opportunity picklist includes Closed Won / Closed Lost as
  // picklist values, but getPicklistValues doesn't expose IsWon/IsClosed
  // per value (that lives on the separate OpportunityStage object). Since
  // this component is intentionally zero-Apex (plan.md design decision),
  // "any label containing 'closed'" is used as the open/closed split -
  // a documented, defensible simplification, not a platform guarantee.
  get openStages() {
    return this.picklistValues.filter(
      (v) => !v.label.toLowerCase().includes("closed")
    );
  }

  get closedWonValue() {
    return this.picklistValues.find((v) =>
      v.label.toLowerCase().includes("closed won")
    );
  }

  get closedLostValue() {
    return this.picklistValues.find((v) =>
      v.label.toLowerCase().includes("closed lost")
    );
  }

  get currentOpenIndex() {
    return this.openStages.findIndex((v) => v.value === this.currentStage);
  }

  get isLastOpenStage() {
    return (
      this.currentOpenIndex >= 0 &&
      this.currentOpenIndex === this.openStages.length - 1
    );
  }

  get chevrons() {
    if (this.picklistValues.length === 0) {
      return [];
    }
    if (this.isClosed) {
      return [
        {
          key: this.currentStage,
          label: this.currentStage,
          cssClass: this.isWon
            ? "rcc-chevron rcc-chevron-won"
            : "rcc-chevron rcc-chevron-lost",
          showCheck: true
        }
      ];
    }
    // Show EVERY open stage, not just up to current - a partial list makes
    // early-pipeline deals render as one or two oversized segments
    // splitting the whole width, unlike the standard Path's consistently
    // sized segments (a real defect caught by actually using this against
    // a real, many-stage picklist rather than a 3-4-stage mockup).
    const open = this.openStages;
    const allStages = open.map((v, index) => ({
      key: v.value,
      label: v.label,
      cssClass:
        index < this.currentOpenIndex
          ? "rcc-chevron rcc-chevron-done"
          : index === this.currentOpenIndex
            ? "rcc-chevron rcc-chevron-current"
            : "rcc-chevron rcc-chevron-upcoming",
      showCheck: index < this.currentOpenIndex
    }));
    // Trailing "Closed" chevron is a UI affordance, not a real stage -
    // it represents the close action, always shown last while open.
    allStages.push({
      key: "close-action",
      label: "Closed",
      cssClass: "rcc-chevron rcc-chevron-upcoming",
      showCheck: false
    });
    return allStages;
  }

  get defaultOpenValue() {
    return this.openStages.length > 0 ? this.openStages[0] : undefined;
  }

  get primaryLabel() {
    return this.isLastOpenStage
      ? "Close Opportunity"
      : "Mark Stage as Complete";
  }

  get showCloseEarly() {
    return (
      !this.isClosed &&
      !this.isLastOpenStage &&
      !!(this.closedWonValue || this.closedLostValue)
    );
  }

  get hint() {
    if (this.isWon) {
      return "Closed Won — nothing left to mark complete.";
    }
    if (this.isClosed) {
      return "Closed Lost — this Opportunity can be reopened.";
    }
    if (this.isLastOpenStage) {
      return "This is the last step before closing.";
    }
    const next = this.openStages[this.currentOpenIndex + 1];
    return `Next step: ${next ? next.label : "none configured"}.`;
  }

  async handlePrimaryClick() {
    if (this.isLastOpenStage) {
      await this.openClosePopup();
      return;
    }
    const next = this.openStages[this.currentOpenIndex + 1];
    if (next) {
      this.saveStage(next.value);
    }
  }

  async handleCloseEarly() {
    await this.openClosePopup();
  }

  async openClosePopup() {
    const result = await CloseOpportunityModal.open({
      size: "small",
      wonLabel: this.closedWonValue ? this.closedWonValue.label : "Closed Won",
      wonValue: this.closedWonValue ? this.closedWonValue.value : null,
      lostLabel: this.closedLostValue
        ? this.closedLostValue.label
        : "Closed Lost",
      lostValue: this.closedLostValue ? this.closedLostValue.value : null
    });
    if (result) {
      this.saveStage(result);
    }
  }

  handleReopen() {
    if (this.defaultOpenValue) {
      this.saveStage(this.defaultOpenValue.value);
    }
  }

  saveStage(newStageValue) {
    this.isSaving = true;
    const fields = { Id: this.recordId };
    fields[STAGE_FIELD.fieldApiName] = newStageValue;

    updateRecord({ fields })
      .then(() => {
        this.dispatchEvent(
          new ShowToastEvent({
            title: "Stage updated",
            message: `Stage set to ${newStageValue}.`,
            variant: "success"
          })
        );
      })
      .catch((error) => {
        this.dispatchEvent(
          new ShowToastEvent({
            title: "Could not update stage",
            message: error.body ? error.body.message : error.message,
            variant: "error"
          })
        );
      })
      .finally(() => {
        this.isSaving = false;
      });
  }
}
