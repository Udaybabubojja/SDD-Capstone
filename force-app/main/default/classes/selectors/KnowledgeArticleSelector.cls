/**
 * Selector for Knowledge articles backing the relevant-articles section (FR-006).
 * Scaffolded in the Foundational phase for User Story 4.
 *
 * The real SOSL-based implementation (originally written against the
 * `Knowledge__kav` object) is deferred: a deployment validation dry-run against
 * the target org failed to compile with "Invalid type: Knowledge__kav" /
 * "sObject type 'knowledge__kav' is not supported", confirming Salesforce
 * Knowledge is not enabled in this org. Referencing an article-type object that
 * doesn't exist yet is a hard compile-time failure, not a runtime one, so this
 * class is intentionally reduced to an inert stub until Knowledge is enabled
 * and the real article-type API name can be verified against a live schema in
 * User Story 4.
 */
public inherited sharing class KnowledgeArticleSelector {
  public List<SObject> searchRelevantArticles(
    String searchTerm,
    Integer maxResults
  ) {
    return new List<SObject>();
  }
}
