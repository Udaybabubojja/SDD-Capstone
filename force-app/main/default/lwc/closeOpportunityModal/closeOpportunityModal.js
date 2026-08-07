import { api } from "lwc";
import LightningModal from "lightning/modal";

/**
 * Invoked programmatically by stagePath via CloseOpportunityModal.open({...}).
 * Returns the chosen Stage picklist value (a string) via this.close(value),
 * or null if the user cancels - stagePath treats null as "do nothing".
 */
export default class CloseOpportunityModal extends LightningModal {
  @api wonLabel;
  @api wonValue;
  @api lostLabel;
  @api lostValue;

  handleChoose(event) {
    this.close(event.currentTarget.dataset.value);
  }

  handleCancel() {
    this.close(null);
  }
}
