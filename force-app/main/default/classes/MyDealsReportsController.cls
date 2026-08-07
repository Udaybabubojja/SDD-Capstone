/**
 * Controller for the myDealsReports LWC (specs/002-commission-console-app).
 * `with sharing` (CLAUDE.md default).
 */
public with sharing class MyDealsReportsController {
  @AuraEnabled(cacheable=true)
  public static MyDealsReportsSelector.ReportData getMyDealsReport() {
    return new MyDealsReportsSelector().getMyDealsReport(Date.today().year());
  }
}
