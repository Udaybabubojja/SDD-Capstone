/**
 * Controller for the myCommissionSummary LWC (specs/002-commission-console-app).
 * Deliberately a separate class from CommissionBreakdownController (specs/001)
 * so that feature's controller, DTO, and tests remain completely untouched.
 * `with sharing` (CLAUDE.md default).
 */
public with sharing class MyCommissionSummaryController {
  @AuraEnabled(cacheable=true)
  public static MyCommissionSummarySelector.Summary getMyCommissionSummary() {
    return new MyCommissionSummarySelector()
      .getSummaryForRunningUser(Date.today().year());
  }
}
