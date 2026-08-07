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
const CELEBRATION_DURATION_MS = 2600;
const CONFETTI_COLORS = ["#A9812E", "#1F2A56", "#2F7D4F", "#F5EEDC", "#FFFFFF"];

export default class StagePath extends LightningElement {
  @api recordId;

  recordTypeId;
  picklistValues = [];
  currentStage;
  isWon = false;
  isClosed = false;
  isSaving = false;
  error;
  celebration; // 'won' | 'lost' | undefined
  selectedStage; // stage value the user picked by clicking a chevron, pending confirmation

  canvasEl;
  animationFrameId;
  celebrationTimeoutId;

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
      this.selectedStage = undefined;
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
    }
  }

  disconnectedCallback() {
    this.stopCelebration();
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
    const open = this.openStages;
    if (this.isClosed) {
      // Keep the full pipeline visible even once closed, matching the
      // standard Path (which never collapses away the earlier stages) -
      // only the final segment changes shape/color. Closed Lost greys
      // out every earlier stage (no checkmarks) since those steps
      // didn't lead anywhere; Closed Won keeps them green and checked.
      const stageChevrons = open.map((v) => ({
        key: v.value,
        label: v.label,
        cssClass: this.isWon
          ? "rcc-chevron rcc-chevron-done"
          : "rcc-chevron rcc-chevron-lost-done",
        showCheck: this.isWon,
        showX: false,
        clickable: false,
        hoverLabel: false,
        value: v.value
      }));
      stageChevrons.push({
        key: this.currentStage,
        label: this.currentStage,
        cssClass: this.isWon
          ? "rcc-chevron rcc-chevron-final-pill rcc-chevron-final-won"
          : "rcc-chevron rcc-chevron-final-pill rcc-chevron-final-lost",
        showCheck: this.isWon,
        showX: !this.isWon,
        clickable: false,
        hoverLabel: true,
        value: this.currentStage
      });
      return stageChevrons;
    }
    // Show EVERY open stage, not just up to current - a partial list makes
    // early-pipeline deals render as one or two oversized segments
    // splitting the whole width, unlike the standard Path's consistently
    // sized segments (a real defect caught by actually using this against
    // a real, many-stage picklist rather than a 3-4-stage mockup).
    const allStages = open.map((v, index) => ({
      key: v.value,
      label: v.label,
      cssClass:
        (index < this.currentOpenIndex
          ? "rcc-chevron rcc-chevron-done rcc-chevron-clickable"
          : index === this.currentOpenIndex
            ? "rcc-chevron rcc-chevron-current rcc-chevron-clickable"
            : "rcc-chevron rcc-chevron-upcoming rcc-chevron-clickable") +
        (this.selectedStage === v.value ? " rcc-chevron-selected" : ""),
      showCheck: index < this.currentOpenIndex,
      showX: false,
      clickable: true,
      hoverLabel: false,
      value: v.value
    }));
    // Trailing "Closed" chevron is a UI affordance, not a real stage - it
    // represents the close action, always shown last while open, and is
    // itself clickable as a second entry point into the same popup.
    allStages.push({
      key: "close-action",
      label: "Closed",
      cssClass: "rcc-chevron rcc-chevron-upcoming rcc-chevron-clickable",
      showCheck: false,
      showX: false,
      clickable: true,
      hoverLabel: false,
      isCloseAction: true
    });
    return allStages;
  }

  get wrapClass() {
    return this.celebration === "lost"
      ? "rcc-path-wrap rcc-shake"
      : "rcc-path-wrap";
  }

  get defaultOpenValue() {
    return this.openStages.length > 0 ? this.openStages[0] : undefined;
  }

  // Clicking a chevron only selects/darkens it - it never saves by itself.
  // The user still has to click "Mark Stage as Complete" to confirm, same
  // as the standard Path requiring its own confirm step after a click.
  get selectedStageDetail() {
    return this.selectedStage
      ? this.openStages.find((v) => v.value === this.selectedStage)
      : undefined;
  }

  get primaryLabel() {
    if (this.selectedStage) {
      return "Mark Stage as Complete";
    }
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
    if (this.selectedStageDetail) {
      return `Selected: ${this.selectedStageDetail.label}. Click "Mark Stage as Complete" to confirm.`;
    }
    if (this.isLastOpenStage) {
      return "This is the last step before closing.";
    }
    const next = this.openStages[this.currentOpenIndex + 1];
    return `Next step: ${next ? next.label : "none configured"}.`;
  }

  async handlePrimaryClick() {
    if (this.selectedStage) {
      this.saveStage(this.selectedStage);
      return;
    }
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

  async handleChevronClick(event) {
    const { clickable, closeAction, value } = event.currentTarget.dataset;
    if (clickable !== "true") {
      return;
    }
    if (closeAction === "true") {
      await this.openClosePopup();
      return;
    }
    if (!value || value === this.currentStage) {
      this.selectedStage = undefined;
      return;
    }
    // Toggle: clicking the already-selected chevron again deselects it.
    this.selectedStage = this.selectedStage === value ? undefined : value;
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

    const isClosingWon =
      this.closedWonValue && newStageValue === this.closedWonValue.value;
    const isClosingLost =
      this.closedLostValue && newStageValue === this.closedLostValue.value;

    updateRecord({ fields })
      .then(() => {
        this.dispatchEvent(
          new ShowToastEvent({
            title: "Stage updated",
            message: `Stage set to ${newStageValue}.`,
            variant: "success"
          })
        );
        // Only celebrate on an actual save just performed here, never on
        // page load of an already-closed record - the wire handler alone
        // can't distinguish "just closed it" from "opened an old closed
        // record," so this fires only from the save's own success path.
        if (isClosingWon) {
          this.playCelebration("won");
        } else if (isClosingLost) {
          this.playCelebration("lost");
        }
        this.selectedStage = undefined;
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

  playCelebration(type) {
    if (
      window.matchMedia &&
      window.matchMedia("(prefers-reduced-motion: reduce)").matches
    ) {
      return;
    }
    this.celebration = type;
    // eslint-disable-next-line @lwc/lwc/no-async-operation
    requestAnimationFrame(() => {
      const canvas = this.template.querySelector(
        "canvas.rcc-celebration-canvas"
      );
      if (canvas) {
        if (type === "won") {
          this.runConfetti(canvas);
        } else {
          this.runPulse(canvas);
        }
      }
    });
    // eslint-disable-next-line @lwc/lwc/no-async-operation
    this.celebrationTimeoutId = setTimeout(
      () => this.stopCelebration(),
      CELEBRATION_DURATION_MS
    );
  }

  stopCelebration() {
    this.celebration = undefined;
    if (this.animationFrameId) {
      cancelAnimationFrame(this.animationFrameId);
      this.animationFrameId = undefined;
    }
    if (this.celebrationTimeoutId) {
      clearTimeout(this.celebrationTimeoutId);
      this.celebrationTimeoutId = undefined;
    }
  }

  runConfetti(canvas) {
    const ctx = canvas.getContext("2d");
    canvas.width = window.innerWidth;
    canvas.height = window.innerHeight;

    const pieces = Array.from({ length: 140 }, () => ({
      x: Math.random() * canvas.width,
      y: -20 - Math.random() * canvas.height * 0.5,
      size: 6 + Math.random() * 6,
      speedY: 2 + Math.random() * 3,
      speedX: -1.5 + Math.random() * 3,
      rotation: Math.random() * 360,
      spin: -6 + Math.random() * 12,
      color: CONFETTI_COLORS[Math.floor(Math.random() * CONFETTI_COLORS.length)]
    }));

    const start = performance.now();
    const draw = (now) => {
      const elapsed = now - start;
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      pieces.forEach((p) => {
        p.x += p.speedX;
        p.y += p.speedY;
        p.rotation += p.spin;
        ctx.save();
        ctx.translate(p.x, p.y);
        ctx.rotate((p.rotation * Math.PI) / 180);
        ctx.fillStyle = p.color;
        ctx.fillRect(-p.size / 2, -p.size / 4, p.size, p.size / 2);
        ctx.restore();
      });
      if (elapsed < CELEBRATION_DURATION_MS - 200) {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this.animationFrameId = requestAnimationFrame(draw);
      }
    };
    // eslint-disable-next-line @lwc/lwc/no-async-operation
    this.animationFrameId = requestAnimationFrame(draw);
  }

  runPulse(canvas) {
    const ctx = canvas.getContext("2d");
    canvas.width = window.innerWidth;
    canvas.height = window.innerHeight;
    const cx = canvas.width / 2;
    const cy = canvas.height / 2;
    const maxRadius = Math.hypot(cx, cy);

    const start = performance.now();
    const draw = (now) => {
      const elapsed = now - start;
      const progress = Math.min(elapsed / (CELEBRATION_DURATION_MS - 200), 1);
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      const radius = maxRadius * progress;
      const alpha = 0.18 * (1 - progress);
      const gradient = ctx.createRadialGradient(cx, cy, 0, cx, cy, radius);
      gradient.addColorStop(0, `rgba(179, 69, 62, ${alpha})`);
      gradient.addColorStop(1, "rgba(179, 69, 62, 0)");
      ctx.fillStyle = gradient;
      ctx.fillRect(0, 0, canvas.width, canvas.height);
      if (progress < 1) {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this.animationFrameId = requestAnimationFrame(draw);
      }
    };
    // eslint-disable-next-line @lwc/lwc/no-async-operation
    this.animationFrameId = requestAnimationFrame(draw);
  }
}
