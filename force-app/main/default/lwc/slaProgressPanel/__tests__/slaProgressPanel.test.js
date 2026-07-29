import { createElement } from "lwc";
import { registerApexTestWireAdapter } from "@salesforce/sfdx-lwc-jest";
import SlaProgressPanel from "c/slaProgressPanel";
import getSlaProgress from "@salesforce/apex/CaseWorkspaceController.getSlaProgress";

const getSlaProgressAdapter = registerApexTestWireAdapter(getSlaProgress);

function createComponent(caseId) {
  const element = createElement("c-sla-progress-panel", {
    is: SlaProgressPanel
  });
  element.caseId = caseId;
  document.body.appendChild(element);
  return element;
}

describe("c-sla-progress-panel", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("shows a no-SLA message when the case has no entitlement", async () => {
    const element = createComponent("500000000000001AAA");

    getSlaProgressAdapter.emit({
      hasEntitlement: false,
      entitlementName: null,
      milestones: []
    });
    await Promise.resolve();

    const message = element.shadowRoot.querySelector(".slds-text-color_weak");
    expect(message.textContent).toBe("No SLA is active on this case.");
  });

  it("renders milestones with their derived state", async () => {
    const element = createComponent("500000000000002AAA");

    getSlaProgressAdapter.emit({
      hasEntitlement: true,
      entitlementName: "Gold Support",
      milestones: [
        {
          milestoneId: "m1",
          milestoneTypeName: "First Response",
          isCompleted: false,
          isViolated: true,
          targetDate: "2026-01-01T00:00:00.000Z",
          completionDate: null,
          timeRemainingDisplay: null,
          state: "Breached"
        },
        {
          milestoneId: "m2",
          milestoneTypeName: "Resolution",
          isCompleted: false,
          isViolated: false,
          targetDate: "2026-01-01T01:00:00.000Z",
          completionDate: null,
          timeRemainingDisplay: "30:00",
          state: "AtRisk"
        }
      ]
    });
    await Promise.resolve();

    const items = element.shadowRoot.querySelectorAll("li.slds-item");
    expect(items.length).toBe(2);
    expect(items[0].textContent).toContain("First Response");
    expect(items[0].textContent).toContain("Breached");
    expect(items[1].textContent).toContain("AtRisk");
    expect(items[1].textContent).toContain("30:00");
  });

  it("shows the error message when the wire adapter errors", async () => {
    const element = createComponent("500000000000003AAA");

    getSlaProgressAdapter.error({
      message: "Case not found or not accessible."
    });
    await Promise.resolve();

    const errorEl = element.shadowRoot.querySelector('[role="alert"]');
    expect(errorEl.textContent).toBe("Case not found or not accessible.");
  });
});
