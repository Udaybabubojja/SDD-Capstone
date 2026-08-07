import { LightningElement, wire } from "lwc";
import getMyDealsReport from "@salesforce/apex/MyDealsReportsController.getMyDealsReport";
import HOME_BACKGROUND from "@salesforce/resourceUrl/homeBackground";

const MONTH_LABELS = [
  "Jan",
  "Feb",
  "Mar",
  "Apr",
  "May",
  "Jun",
  "Jul",
  "Aug",
  "Sep",
  "Oct",
  "Nov",
  "Dec"
];
const RADIUS = 70;
const CIRCUMFERENCE = 2 * Math.PI * RADIUS;

let flexipageHeaderHidden = false;

export default class MyDealsReports extends LightningElement {
  wonCount = 0;
  lostCount = 0;
  monthBars = [];
  tierBars = [];
  isLoading = true;
  error;

  @wire(getMyDealsReport)
  wiredReport({ data, error }) {
    this.isLoading = false;
    if (data) {
      this.wonCount = data.wonCount;
      this.lostCount = data.lostCount;
      this.monthBars = this.buildMonthBars(data.commissionByMonth);
      this.tierBars = this.buildTierBars(data.commissionByTier);
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
    }
  }

  buildMonthBars(commissionByMonth) {
    const max = Math.max(...commissionByMonth, 0);
    return commissionByMonth.map((value, index) => ({
      key: MONTH_LABELS[index],
      label: MONTH_LABELS[index],
      value,
      widthStyle: `width: ${max > 0 ? (value / max) * 100 : 0}%`,
      cssClass:
        max > 0 && value === max && value > 0
          ? "rcc-bar-row rcc-bar-peak"
          : "rcc-bar-row"
    }));
  }

  buildTierBars(commissionByTier) {
    const max = Math.max(...commissionByTier.map((t) => t.total), 0);
    return commissionByTier.map((tierTotal) => ({
      key: tierTotal.tier,
      label: `Tier ${tierTotal.tier}`,
      value: tierTotal.total,
      widthStyle: `width: ${max > 0 ? (tierTotal.total / max) * 100 : 0}%`,
      cssClass:
        max > 0 && tierTotal.total === max
          ? "rcc-bar-row rcc-bar-peak"
          : "rcc-bar-row"
    }));
  }

  get totalDeals() {
    return this.wonCount + this.lostCount;
  }

  get hasDeals() {
    return this.totalDeals > 0;
  }

  get winRatePct() {
    return this.hasDeals
      ? Math.round((this.wonCount / this.totalDeals) * 100)
      : 0;
  }

  get meterDashArray() {
    return `${CIRCUMFERENCE}`;
  }

  get meterDashOffset() {
    const progress = this.hasDeals ? this.winRatePct / 100 : 0;
    return `${CIRCUMFERENCE * (1 - progress)}`;
  }

  get hasTierData() {
    return this.tierBars.length > 0;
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
}
