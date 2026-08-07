/**
 * Controller for the myOpportunitiesHome LWC (specs/002-commission-console-app).
 * `with sharing` (CLAUDE.md default).
 */
public with sharing class MyOpenOpportunitiesController {
  @AuraEnabled(cacheable=true)
  public static List<MyOpenOpportunitiesSelector.Row> getMyOpportunities() {
    return new MyOpenOpportunitiesSelector().getMyOpportunities();
  }
}
