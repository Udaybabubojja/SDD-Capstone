import { LightningElement, wire } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import { getRecord } from "lightning/uiRecordApi";
import USER_ID from "@salesforce/user/Id";
import NAME_FIELD from "@salesforce/schema/User.FirstName";
import getMyOpportunities from "@salesforce/apex/MyOpenOpportunitiesController.getMyOpportunities";
import HOME_BACKGROUND from "@salesforce/resourceUrl/homeBackground";

const CLOSED_WON = "won";
const CLOSED_LOST = "lost";
const NEGOTIATION_LIKE = "negotiation";
const OPEN = "open";

let flexipageHeaderHidden = false;

function stageVariant(row) {
  if (row.isWon) {
    return CLOSED_WON;
  }
  if (row.isClosed) {
    return CLOSED_LOST;
  }
  if (row.stageName && row.stageName.toLowerCase().includes("negotiation")) {
    return NEGOTIATION_LIKE;
  }
  return OPEN;
}

export default class MyOpportunitiesHome extends NavigationMixin(
  LightningElement
) {
  firstName;
  rows = [];
  isLoading = true;
  error;

  @wire(getRecord, { recordId: USER_ID, fields: [NAME_FIELD] })
  wiredUser({ data }) {
    if (data) {
      this.firstName = data.fields.FirstName.value;
    }
  }

  @wire(getMyOpportunities)
  wiredOpportunities({ data, error }) {
    this.isLoading = false;
    if (data) {
      this.rows = data.map((row) => {
        const variant = stageVariant(row);
        return {
          ...row,
          rowClass: `rcc-row-${variant}`,
          chipClass: `rcc-chip rcc-chip-${variant}`,
          hasCommission: row.commission !== null && row.commission !== undefined
        };
      });
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
    }
  }

  get greeting() {
    const hour = new Date().getHours();
    const timeOfDay =
      hour < 12 ? "morning" : hour < 17 ? "afternoon" : "evening";
    const name = this.firstName ? `, ${this.firstName}` : "";
    return `Good ${timeOfDay}${name} — have a great day ahead.`;
  }

  get hasRows() {
    return this.rows.length > 0;
  }

  get pageStyle() {
    return `background-image: url(${HOME_BACKGROUND});`;
  }

  connectedCallback() {
    if (!flexipageHeaderHidden) {
      flexipageHeaderHidden = true;
      const style = document.createElement("style");
      style.innerText = "app_flexipage-header { display: none !important; }";
      document.head.appendChild(style);
    }
  }

  handleOpenRecord(event) {
    const recordId = event.currentTarget.dataset.id;
    this[NavigationMixin.Navigate]({
      type: "standard__recordPage",
      attributes: {
        recordId,
        objectApiName: "Opportunity",
        actionName: "view"
      }
    });
  }
}
