---
description: SOQL and DML safety rules, including the repository pattern, callout ordering, mixed DML, and platform events.
globs: "**/*.cls,**/*.trigger"
alwaysApply: false
---

# SOQL & DML Safety

## DML Must Go Through a Repository Class

All `insert`, `update`, `delete`, and `upsert` operations must live inside a `*Repository` class. **Never write DML inline in a service, controller, trigger handler, or utility class.**

```apex
// ❌ WRONG — DML inline in a service
public class MyService {
    public void process(List<Case> cases) {
        update cases; // ← not allowed
    }
}

// ✅ CORRECT — DML delegated to the repository
public with sharing class MyService {
    public void process(List<Case> cases) {
        CaseRepository.getInstance().updateRecords(cases);
    }
}

// ✅ Repository owns DML using Database.* methods
public inherited sharing class CaseRepository {
    // @TestVisible allows tests to inject a stub: CaseRepository.instance = (CaseRepository) Test.createStub(...)
    // See sf-test-standards for the full GenericMock injection pattern.
    @TestVisible private static CaseRepository instance;
    public static CaseRepository getInstance() {
        if (instance == null) instance = new CaseRepository();
        return instance;
    }

    public List<Database.SaveResult> updateRecords(List<Case> records) {
        return Database.update(records, false); // allOrNone = false for bulk safety
    }
}
```

Use `Database.*` methods (`Database.insert`, `Database.update`, `Database.upsert`, `Database.delete`), not the shorthand DML statements — this enables partial success handling.

`allOrNone = false` still fails individual rows. Inspect every `SaveResult`, `UpsertResult`, and `DeleteResult`. Log failures through the project's logger (see `sf-shared-utilities`). A successful call that ignored `isSuccess() == false` has dropped those rows.

## Bulkification

```apex
// ❌ SOQL or DML inside a loop
for (Case c : cases) {
    Account acc = [SELECT Id, Name FROM Account WHERE Id = :c.AccountId]; // ← governor limit
    c.Description = acc.Name;
}

// ✅ Pre-query, then process
Set<Id> accountIds = new Map<Id, Case>(cases).keySet();
Map<Id, Account> accountMap = new Map<Id, Account>(
    [SELECT Id, Name FROM Account WHERE Id IN :accountIds]
);
for (Case c : cases) {
    c.Description = accountMap.get(c.AccountId)?.Name;
}
```

The same rule covers callouts. One HTTP call per record in a loop exhausts the transaction limit of 100 callouts and 120 seconds of callout time. Collect the payload and send one request, or move the work to a `Queueable` or Batch Apex job that allows callouts.

## SOQL Rules

- **Query every field you access** — including relationship traversal (`Account.Name` must be in `SELECT` if you read `c.Account.Name`)
- **No filtering on `LongTextArea` or encrypted fields**
- **Variable binding always:** use `:myVar`, never string concatenation
- Dynamic SOQL: wrap user input with `String.escapeSingleQuotes()`

```apex
// ❌ Injection risk
String query = 'SELECT Id FROM Account WHERE Name = \'' + userInput + '\'';

// ✅ Binding (preferred)
[SELECT Id FROM Account WHERE Name = :userInput];

// ✅ Dynamic with escaping (when binding isn't possible)
String safe = String.escapeSingleQuotes(userInput);
String query = 'SELECT Id FROM Account WHERE Name = \'' + safe + '\'';
```

## Callouts and uncommitted DML

A callout after uncommitted DML in the same transaction throws `System.CalloutException: You have uncommitted work pending`. DML after a callout is allowed. The same block applies to a later callout if any DML sits between the two callouts.

`insert`, `update`, `delete`, `upsert`, and the `Database.*` methods all count as pending work, including DML inside a repository method. Publishing the result of a callout is fine. Starting the callout after a save in the same transaction is not.

```apex
// ❌ Callout after uncommitted DML
public void sync(Account account) {
    AccountRepository.getInstance().updateRecords(new List<Account>{ account });
    new Http().send(request); // CalloutException: uncommitted work pending
}

// ✅ Callout first, then DML
public void sync(Account account) {
    HttpResponse response = new Http().send(request);
    account.External_Id__c = response.getBody();
    AccountRepository.getInstance().updateRecords(new List<Account>{ account });
}
```

When the record must be saved before the external call, enqueue a `Queueable` (`Database.AllowsCallouts`) so the callout runs in a new transaction after this one commits. Do not use `@future` for new code. Do not use a savepoint and rollback to clear pending work so a callout can proceed.

A callout that succeeded is not undone when the Salesforce transaction later rolls back. Send an idempotency key the remote system can use to ignore a retry. When the remote change must exist only after the Salesforce save succeeds, make the callout from a `Queueable` that runs after commit.

## Mixed DML

Setup sObjects and normal records cannot be inserted, updated, or deleted in the same transaction. Salesforce throws `MIXED_DML_OPERATION`. Setup sObjects include `User`, `Group`, `GroupMember`, `QueueSobject`, `PermissionSetAssignment`, and the other security and setup objects.

Save the normal records in this transaction. Change the setup records in a `Queueable` that runs after commit.

## Platform events

New platform events use **Publish After Commit**. The subscriber then runs only when the publishing transaction commits. **Publish Immediately** delivers the event even when the transaction rolls back, and the subscriber can lock rows this transaction is still saving. Use it only with a comment that says why the event must survive a rollback.
