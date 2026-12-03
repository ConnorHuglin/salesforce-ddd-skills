---
name: sf-code-review
description: Review Salesforce Apex, LWC, or trigger code against domain-driven design and Salesforce engineering standards. Use when the user asks for a code review, asks to check code quality, or is working on a pull request review.
---

# Salesforce Code Review

When asked to review code, run through every section of this checklist. Review changed and new code only. Report only findings; skip sections with no issues. Output feedback in three tiers.

## Output Format

- 🔴 **Must fix**: blocks merge; violates a hard rule
- 🟡 **Consider**: recommended improvement; doesn't block merge
- 🟢 **Optional**: nice to have

For each finding give the file and line, the checklist item, and a concrete fix. End with a one-line summary: `Overall: [Ready to merge / Needs changes]`

---

## Checklist

### 1. Governor Limit Safety
- [ ] No SOQL queries inside `for` loops
- [ ] No DML statements inside `for` loops
- [ ] No callout per record inside a `for` loop
- [ ] Collections are pre-built before DML (single DML per transaction where possible)
- [ ] SOQL queries all accessed fields, including relationship traversal fields

### 2. Domain Design
- [ ] Code lives in the bounded context (package) that owns the concept; no new dependency between two domain packages, and no dependency from a lower layer to a higher one
- [ ] The change does not query or write another context's custom objects directly; it calls that context's service or reacts to its events
- [ ] Class, method, and field names use the domain's ubiquitous language; no new `Helper` / `Util` / `Manager` dumping grounds
- [ ] Business rules live in services or domain classes, not in trigger handlers, controllers, REST resources, or LWC
- [ ] Domain classes and value objects contain no SOQL, DML, or callouts
- [ ] Child records of an aggregate are saved through the aggregate root's repository
- [ ] External payloads are translated at a gateway; external field names and codes don't leak into services
- [ ] Cross-context platform events are named in the past tense and their subscribers are idempotent

### 3. DML Isolation
- [ ] All DML goes through a `*Repository` class; no inline `insert`/`update`/`delete`/`upsert` in services, controllers, or handlers
- [ ] Repository uses `Database.*` methods, not shorthand DML statements
- [ ] Repository follows the singleton pattern with a `@TestVisible private static` instance
- [ ] New methods (repository, service, helper, LWC) don't duplicate an existing one that could be reused or slightly extended (see `code-reuse` rule). Methods left without callers are removed
- [ ] No callout after uncommitted DML in the same transaction. DML after a callout is allowed. A callout that must follow a save runs in a `Queueable` (`Database.AllowsCallouts`) after commit
- [ ] Every `SaveResult`, `UpsertResult`, and `DeleteResult` is checked. Failures are logged through the project's logger
- [ ] Setup sObjects and normal records are not modified in the same transaction (`MIXED_DML_OPERATION`)
- [ ] A callout that changes a remote system sends an idempotency key, or runs after commit when the remote change must survive only with the Salesforce save
- [ ] New platform events use Publish After Commit. Publish Immediately has a comment explaining why the event must survive a rollback

### 4. Security
- [ ] All classes declare `with sharing` (or `inherited sharing` for repositories, or `without sharing` with a justification comment)
- [ ] `global` classes use `global with sharing`; the `global` keyword does not apply sharing rules on its own
- [ ] Dynamic SOQL uses variable binding (`:myVar`) or `String.escapeSingleQuotes()`
- [ ] No filtering on `LongTextArea` or encrypted fields
- [ ] User-facing controllers, `@AuraEnabled` methods, and REST handlers enforce object and field access with `WITH USER_MODE`, `AccessLevel.USER_MODE`, or `Security.stripInaccessible()`. `WITH SECURITY_ENFORCED` is not used
- [ ] System-mode access in a trigger, batch, queueable, or integration is commented. `WITH USER_MODE` is not added to a repository method shared with those jobs
- [ ] Endpoints and secrets come from Named Credentials, not code or custom metadata

### 5. Trigger & Layer Architecture
- [ ] One trigger per object; trigger body is a single `new Handler().run()` line
- [ ] Handler extends the project's trigger handler base class and overrides named hooks (not `run()`)
- [ ] No manual static recursion flags; the framework's bypass API is used instead
- [ ] Layering respected: entry point → `*Service` → domain classes → `*Repository` / `*Gateway`. No cross-layer skipping (a controller must not call a repository directly; a service must not call another context's repository)
- [ ] Changes to a managed package's `global` surface are intentional, additive, and use DTOs, not internal classes

### 6. Framework Usage
- [ ] Errors and operational logs go through the project's logger; no `System.debug` in production code
- [ ] No exception is swallowed without being logged or translated at a boundary
- [ ] Config values come from Custom Metadata, Custom Settings, or the project's config reader; no hardcoded environment strings
- [ ] No hardcoded Salesforce Id (record type, user, queue, group, or profile)
- [ ] REST endpoints follow the project's routing pattern, are versioned, and hold no business logic
- [ ] Async work uses `Queueable`, Batch Apex, or the project's job runner; no `@future` for new code
- [ ] Batch scope is not 1 unless a comment explains why each record needs its own transaction

### 7. Null & Map Safety
- [ ] Properties accessed after a `!= null` check; strings checked with `String.isNotBlank()`
- [ ] `Map.containsKey()` called before `Map.get()` where null would cause an NPE

### 8. Test Quality
- [ ] Test class has `@IsTest(testFor='ApexClass:...')`. `SeeAllData=false` is not combined with `testFor`
- [ ] Domain classes and value objects have plain unit tests with no DML or mocks
- [ ] Service and controller tests stub repositories and gateways with `Test.createStub`; no direct DML
- [ ] Repository and integration tests use `@TestSetup` with `Database.insert`
- [ ] `Test.startTest()` / `Test.stopTest()` wraps the action
- [ ] Assertions use `Assert.areEqual(expected, actual, 'message')` and every test asserts behaviour
- [ ] `System.runAs(user)` used for sharing/permission tests
- [ ] Trigger and batch logic is tested with 200 records
- [ ] Callouts use `HttpCalloutMock`, including error responses
- [ ] Every config value the code under test reads is set through the config reader's test seam before the act step

### 9. API Version
- [ ] New files have `apiVersion` 66.0 (or the repo's higher default) in their `-meta.xml`

### 10. LWC (if applicable)
- [ ] No inline expressions in templates (`{a+b}`, ternaries, `{items.length}`); computed values in JS getters
- [ ] `lwc:if` / `lwc:elseif` / `lwc:else` used for conditional rendering; **`if:true` and `if:false` are deprecated and must not be used in new code**
- [ ] All used decorators imported from `'lwc'`
- [ ] Event listeners cleaned up in `disconnectedCallback`
- [ ] SLDS utility classes used; no hardcoded inline styles
- [ ] LDS wire adapters (`getRecord`, `updateRecord`, `getPicklistValues`) preferred over imperative Apex calls for record-based data
- [ ] All imperative Apex calls wrapped in `try/catch`; errors surfaced via `e.body?.message` (AuraHandledException)
- [ ] Every `@wire` handles both `data` and `error`
- [ ] No business rules in the component; it calls a controller that calls a service

### 11. Naming Conventions
- [ ] Classes: `PascalCase`, named after domain concepts with a layer suffix (`*Service`, `*Repository`, `*Gateway`)
- [ ] Methods and variables: `camelCase`
- [ ] Constants: `UPPER_SNAKE_CASE`
- [ ] Test classes: `[ClassUnderTest]Test` (e.g. `InvoiceRepositoryTest`)
