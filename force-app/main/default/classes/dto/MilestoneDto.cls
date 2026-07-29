/**
 * Read-only wrapper exposing a single CaseMilestone's derived SLA state to the
 * LWC layer (FR-003). timeRemainingDisplay carries the standard
 * CaseMilestone.TimeRemainingInMins value as-is for display — it is a String
 * ("Min:Sec") on the standard object, not a number, so it is not parsed here.
 */
public class MilestoneDto {
  @AuraEnabled
  public Id milestoneId;
  @AuraEnabled
  public String milestoneTypeName;
  @AuraEnabled
  public Boolean isCompleted;
  @AuraEnabled
  public Boolean isViolated;
  @AuraEnabled
  public Datetime targetDate;
  @AuraEnabled
  public Datetime completionDate;
  @AuraEnabled
  public String timeRemainingDisplay;
  @AuraEnabled
  public String state;

  public MilestoneDto(
    CaseMilestone milestone,
    String milestoneTypeName,
    String state
  ) {
    this.milestoneId = milestone.Id;
    this.milestoneTypeName = milestoneTypeName;
    this.isCompleted = milestone.IsCompleted;
    this.isViolated = milestone.IsViolated;
    this.targetDate = milestone.TargetDate;
    this.completionDate = milestone.CompletionDate;
    this.timeRemainingDisplay = milestone.TimeRemainingInMins;
    this.state = state;
  }
}
