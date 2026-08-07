import { LightningElement, api, wire } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import { getRecord } from "lightning/uiRecordApi";
import NAME_FIELD from "@salesforce/schema/Opportunity.Name";
import AMOUNT_FIELD from "@salesforce/schema/Opportunity.Amount";
import CLOSE_DATE_FIELD from "@salesforce/schema/Opportunity.CloseDate";
import STAGE_FIELD from "@salesforce/schema/Opportunity.StageName";
import ISWON_FIELD from "@salesforce/schema/Opportunity.IsWon";
import ISCLOSED_FIELD from "@salesforce/schema/Opportunity.IsClosed";
import ACCOUNT_ID_FIELD from "@salesforce/schema/Opportunity.AccountId";
import ACCOUNT_NAME_FIELD from "@salesforce/schema/Opportunity.Account.Name";
import OWNER_NAME_FIELD from "@salesforce/schema/Opportunity.Owner.Name";

const FIELDS = [
  NAME_FIELD,
  AMOUNT_FIELD,
  CLOSE_DATE_FIELD,
  STAGE_FIELD,
  ISWON_FIELD,
  ISCLOSED_FIELD,
  ACCOUNT_ID_FIELD,
  ACCOUNT_NAME_FIELD,
  OWNER_NAME_FIELD
];

export default class OpportunityHighlights extends NavigationMixin(
  LightningElement
) {
  @api recordId;

  name;
  amount;
  closeDate;
  stageName;
  isWon = false;
  isClosed = false;
  accountId;
  accountName;
  ownerName;
  error;

  @wire(getRecord, { recordId: "$recordId", fields: FIELDS })
  wiredRecord({ data, error }) {
    if (data) {
      this.name = data.fields.Name.value;
      this.amount = data.fields.Amount.value;
      this.closeDate = data.fields.CloseDate.value;
      this.stageName = data.fields.StageName.value;
      this.isWon = data.fields.IsWon.value;
      this.isClosed = data.fields.IsClosed.value;
      this.accountId = data.fields.AccountId.value;
      this.accountName = data.fields.Account
        ? data.fields.Account.value.fields.Name.value
        : null;
      this.ownerName = data.fields.Owner
        ? data.fields.Owner.value.fields.Name.value
        : null;
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
    }
  }

  get stageChipClass() {
    if (this.isWon) {
      return "rcc-chip rcc-chip-won";
    }
    if (this.isClosed) {
      return "rcc-chip rcc-chip-lost";
    }
    return "rcc-chip rcc-chip-open";
  }

  handleAccountClick() {
    if (this.accountId) {
      this[NavigationMixin.Navigate]({
        type: "standard__recordPage",
        attributes: {
          recordId: this.accountId,
          objectApiName: "Account",
          actionName: "view"
        }
      });
    }
  }
}
