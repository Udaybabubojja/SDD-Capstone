import { LightningElement, api } from "lwc";

const FIELDS = [
  "AccountId",
  "OwnerId",
  "Amount",
  "CloseDate",
  "StageName",
  "Type"
];

export default class OpportunityDetails extends LightningElement {
  @api recordId;
  fields = FIELDS;
}
