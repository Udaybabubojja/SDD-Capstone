import { LightningElement, api } from "lwc";

/**
 * Parent workspace shell for a single Case in context. Hosts the panel
 * components for each workspace section; panels are wired in as their
 * owning user story is implemented (User Story 1 adds the summary/SLA
 * panels — see T032).
 */
export default class CaseWorkspace extends LightningElement {
  @api caseId;
}
