/**
 * Test-only record builders for Support Operations Console Apex tests.
 * Every builder defaults to standard out-of-the-box picklist values and
 * never sets SeeAllData=true; callers own DML via Test.startTest()/stopTest()
 * boundaries where relevant.
 */
@isTest
public class TestDataFactory {
  public static Account createAccount(String accountName, Boolean doInsert) {
    Account acc = new Account(Name = accountName);
    if (doInsert) {
      insert acc;
    }
    return acc;
  }

  public static Contact createContact(
    String lastName,
    Id accountId,
    Boolean doInsert
  ) {
    Contact con = new Contact(
      LastName = lastName,
      AccountId = accountId,
      Email = lastName.deleteWhitespace().toLowerCase() + '@example.test'
    );
    if (doInsert) {
      insert con;
    }
    return con;
  }

  public static Case createCase(Id accountId, Id contactId, Boolean doInsert) {
    Case caseRecord = new Case(
      Subject = 'Test Case Subject',
      Description = 'Test case description for automated tests.',
      Status = 'New',
      Priority = 'Medium',
      Origin = 'Web',
      AccountId = accountId,
      ContactId = contactId
    );
    if (doInsert) {
      insert caseRecord;
    }
    return caseRecord;
  }

  public static Entitlement createEntitlement(Id accountId, Boolean doInsert) {
    Entitlement ent = new Entitlement(
      Name = 'Test Entitlement',
      AccountId = accountId
    );
    if (doInsert) {
      insert ent;
    }
    return ent;
  }

  public static MilestoneType createMilestoneType(
    String milestoneName,
    Boolean doInsert
  ) {
    MilestoneType mt = new MilestoneType(Name = milestoneName);
    if (doInsert) {
      insert mt;
    }
    return mt;
  }

  // No createCaseMilestone() builder: a deployment validation dry-run confirmed
  // CaseMilestone cannot be constructed or inserted via Apex DML at all
  // ("Field is not writeable" / "DML operation Insert not allowed on
  // CaseMilestone") — milestone rows are created exclusively by the
  // Entitlement Process engine, not by application or test code. SlaService's
  // milestone-state logic is unit-tested directly (see SlaServiceTest) instead
  // of via inserted CaseMilestone fixtures.

  public static Task createTask(Id whatId, Boolean doInsert) {
    Task t = new Task(
      Subject = 'Test Task',
      Status = 'Not Started',
      Priority = 'Normal',
      WhatId = whatId,
      ActivityDate = Date.today().addDays(3)
    );
    if (doInsert) {
      insert t;
    }
    return t;
  }

  public static EmailMessage createEmailMessage(
    Id parentId,
    Boolean incoming,
    Boolean doInsert
  ) {
    EmailMessage email = new EmailMessage(
      ParentId = parentId,
      Subject = 'Test Email Subject',
      TextBody = 'Test email body.',
      FromAddress = 'customer@example.test',
      ToAddress = 'agent@example.test',
      Incoming = incoming,
      MessageDate = Datetime.now()
    );
    if (doInsert) {
      insert email;
    }
    return email;
  }
}
