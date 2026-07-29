import { LightningElement } from "lwc";
import searchCases from "@salesforce/apex/CaseWorkspaceController.searchCases";

/**
 * App Page root for the standalone Support Operations Console (FR-012).
 * Lets an agent search for and select a Case, then hosts the caseWorkspace
 * component for the selected Case.
 */
export default class CaseWorkspaceApp extends LightningElement {
  searchTerm = "";
  searchResults = [];
  isSearching = false;
  errorMessage;
  selectedCaseId;

  get hasSelectedCase() {
    return !!this.selectedCaseId;
  }

  get hasResults() {
    return this.searchResults && this.searchResults.length > 0;
  }

  get hasSearchTerm() {
    return !!(this.searchTerm && this.searchTerm.trim().length > 0);
  }

  get showNoResults() {
    return (
      !this.isSearching &&
      !this.hasResults &&
      this.hasSearchTerm &&
      !this.errorMessage
    );
  }

  /**
   * lightning-input's onchange fires on value commit (blur/Enter), not on
   * every keystroke, so no debounce is needed here.
   */
  handleSearchTermChange(event) {
    this.searchTerm = event.target.value;
    this.errorMessage = undefined;

    if (!this.hasSearchTerm) {
      this.searchResults = [];
      return;
    }
    this.runSearch();
  }

  async runSearch() {
    this.isSearching = true;
    try {
      this.searchResults = await searchCases({ searchTerm: this.searchTerm });
    } catch (error) {
      this.errorMessage = this.extractErrorMessage(error);
      this.searchResults = [];
    } finally {
      this.isSearching = false;
    }
  }

  handleSelectCase(event) {
    this.selectedCaseId = event.currentTarget.dataset.caseId;
  }

  handleBackToSearch() {
    this.selectedCaseId = undefined;
  }

  extractErrorMessage(error) {
    return (
      (error && error.body && error.body.message) ||
      "An unexpected error occurred while searching cases."
    );
  }
}
