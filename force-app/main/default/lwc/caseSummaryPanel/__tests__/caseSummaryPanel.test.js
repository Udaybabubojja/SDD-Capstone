import { createElement } from "lwc";
import { registerApexTestWireAdapter } from "@salesforce/sfdx-lwc-jest";
import CaseSummaryPanel from "c/caseSummaryPanel";
import getCaseSummary from "@salesforce/apex/CaseWorkspaceController.getCaseSummary";

const getCaseSummaryAdapter = registerApexTestWireAdapter(getCaseSummary);

function createComponent(caseId) {
  const element = createElement("c-case-summary-panel", {
    is: CaseSummaryPanel
  });
  element.caseId = caseId;
  document.body.appendChild(element);
  return element;
}

describe("c-case-summary-panel", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("renders case summary fields and customer info when data is returned", async () => {
    const mockSummary = {
      caseId: "500000000000001AAA",
      caseNumber: "00001000",
      subject: "Printer not working",
      status: "New",
      priority: "High",
      origin: "Web",
      account: {
        accountId: "001000000000001AAA",
        name: "Acme Corp",
        phone: "555-1234",
        website: "acme.test"
      },
      contact: {
        contactId: "003000000000001AAA",
        name: "Jane Doe",
        email: "jane@acme.test",
        phone: "555-4321"
      }
    };

    const element = createComponent("500000000000001AAA");
    getCaseSummaryAdapter.emit(mockSummary);
    await Promise.resolve();

    const detailValues = element.shadowRoot.querySelectorAll(
      "dd.slds-item_detail"
    );
    expect(detailValues[0].textContent).toBe(mockSummary.caseNumber);
    expect(detailValues[1].textContent).toBe(mockSummary.subject);

    const bodyParagraphs = element.shadowRoot.querySelectorAll(
      ".slds-text-body_regular"
    );
    expect(bodyParagraphs[0].textContent).toBe("Acme Corp");
    expect(bodyParagraphs[1].textContent).toBe("Jane Doe");
  });

  it("shows a graceful message when the case has no account or contact", async () => {
    const mockSummary = {
      caseId: "500000000000002AAA",
      caseNumber: "00002000",
      subject: "Orphaned case",
      status: "New",
      priority: "Low",
      origin: "Phone",
      account: null,
      contact: null
    };

    const element = createComponent("500000000000002AAA");
    getCaseSummaryAdapter.emit(mockSummary);
    await Promise.resolve();

    const message = element.shadowRoot.querySelector(".no-customer-info");
    expect(message.textContent).toBe("No account or contact on this case.");
  });

  it("shows the error message when the wire adapter errors", async () => {
    const element = createComponent("500000000000003AAA");

    getCaseSummaryAdapter.error({
      message: "Case not found or not accessible."
    });
    await Promise.resolve();

    const errorEl = element.shadowRoot.querySelector('[role="alert"]');
    expect(errorEl.textContent).toBe("Case not found or not accessible.");
  });
});
