/**
 * Distinguishes a Commission_Tier__mdt configuration defect (gap/overlap/missing
 * unbounded tier) from any other runtime error, so callers can catch it
 * specifically and surface spec FR-009's required clear error message rather
 * than a generic failure. No standard Salesforce feature covers this - this
 * is the ordinary Apex idiom for a typed business exception, not a
 * reimplementation of platform functionality.
 */
public class CommissionConfigException extends Exception {
}
