import { LightningElement, api, wire } from "lwc";
import { getRecord, updateRecord } from "lightning/uiRecordApi";
import { getObjectInfo, getPicklistValues } from "lightning/uiObjectInfoApi";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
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

  get currentIndex() {
    return this.picklistValues.findIndex((v) => v.value === this.currentStage);
  }

  get steps() {
    if (this.picklistValues.length === 0 || this.currentIndex < 0) {
      return [];
    }
    if (this.isClosed) {
      return [
        {
          key: this.currentStage,
          label: this.currentStage,
          cssClass: this.isWon
            ? "rcc-step rcc-step-won"
            : "rcc-step rcc-step-lost",
          showCheck: true
        }
      ];
    }
    return this.picklistValues
      .slice(0, this.currentIndex + 1)
      .map((v, index) => ({
        key: v.value,
        label: v.label,
        cssClass:
          index === this.currentIndex
            ? "rcc-step rcc-step-current"
            : "rcc-step rcc-step-done",
        showCheck: index < this.currentIndex
      }));
  }

  get closedLostValue() {
    return this.picklistValues.find((v) =>
      v.label.toLowerCase().includes("closed lost")
    );
  }

  get nextValue() {
    if (this.currentIndex < 0) {
      return undefined;
    }
    return this.picklistValues[this.currentIndex + 1];
  }

  get defaultOpenValue() {
    return this.picklistValues.length > 0 ? this.picklistValues[0] : undefined;
  }

  get canAdvance() {
    return !this.isClosed && !!this.nextValue;
  }

  get canMarkLost() {
    return !this.isClosed && !!this.closedLostValue;
  }

  get hint() {
    if (this.isWon) {
      return "Closed Won — nothing left to mark complete.";
    }
    if (this.isClosed) {
      return "Closed Lost — this Opportunity can be reopened.";
    }
    return `Next step: ${this.nextValue ? this.nextValue.label : "none configured"}.`;
  }

  handleMarkComplete() {
    if (this.nextValue) {
      this.saveStage(this.nextValue.value);
    }
  }

  handleMarkLost() {
    if (this.closedLostValue) {
      this.saveStage(this.closedLostValue.value);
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
