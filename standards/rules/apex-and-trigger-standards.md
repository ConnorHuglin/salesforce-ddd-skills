---
description: Apex and trigger coding standards - trigger architecture, layering, sharing, bulk safety, async, configuration, logging and naming.
globs: "**/*.cls,**/*.trigger"
alwaysApply: false
---

# Apex & Trigger Standards

## Architecture

- **One trigger per object.** Entry point: `new MyTriggerHandler().run()`. All logic lives in the handler class, never in the trigger body. Trigger bodies cannot declare sharing (platform constraint); sharing is enforced via `with sharing` on the handler class
- **Handlers extend the project's trigger handler base class** (see `sf-shared-utilities`). Override the named hooks (`beforeInsert`, `afterUpdate`, etc.); never override the dispatch method (`run()`) itself
- **Layering:** `*TriggerHandler` / `*Controller` → `*Service` → domain classes → `*Repository`. See `ddd-architecture` for what each layer owns. No cross-layer skipping: a controller must not call a repository directly, and a service must not call a repository from a different bounded context
- `with sharing` on all classes by default. `global` classes must use `global with sharing`: the `global` keyword does not apply sharing rules on its own. Repositories use `inherited sharing` so they run with the caller's sharing. If `without sharing` is genuinely needed, add a comment explaining why
- `with sharing` enforces which records are visible. It does not enforce object or field permissions. SOQL and DML run in system mode until the code opts into user mode
- A controller, `@AuraEnabled` method, or REST handler that acts for a logged-in user queries with `WITH USER_MODE` and writes with `AccessLevel.USER_MODE` or `Security.stripInaccessible()` before the repository call. Do not use `WITH SECURITY_ENFORCED`
- A trigger, batch, queueable, or integration job that must read or change records the running user cannot access stays in system mode. Comment why. Do not put `WITH USER_MODE` on a repository method that those jobs share with a controller

## No DML or queries in loops

Never put SOQL, DML, or callouts inside a loop, including a nested loop. A repository call that queries or performs DML counts as that query or DML. Collect the ids or records first, then call the repository once. Collect callout payloads and send them once, or move the callouts to a `Queueable` or batch that allows callouts.

```apex
// ❌ One query per iteration
for (Id accountId : accountIds) {
    AccountRepository.getInstance().getById(accountId);
}

// ✅ One call for the whole set
Map<Id, Account> accountsById = AccountRepository.getInstance().getByIds(accountIds);
```

## Null & Map Safety

```apex
// ✅ Check null before property access
if (account != null && String.isNotBlank(account.Name)) { ... }

// ✅ containsKey before get when a missing key would cause an NPE
if (myMap.containsKey(key)) {
    String val = (String) myMap.get(key);
}
```

## Errors

- Throw a custom exception named after the domain problem (`InvoiceAlreadyIssuedException extends Exception`), not a generic one with a string code
- Catch only where you can handle the error, add context, or translate it at a boundary (`AuraHandledException` for LWC, an error response for REST). Never swallow an exception silently: log it (see Logging)

## Async

- Prefer `Queueable` over `@future`. Use `Database.AllowsCallouts` for callouts and `System.Finalizer` when a failure must be recorded or retried
- Recursion prevention: use the trigger framework's bypass API. Never add manual static boolean flags
- Batch scope stays at the platform default, or at a size chosen for the work in that job. A scope of 1 floods the async queue. Use it only with a comment that says why each record needs its own transaction

## Configuration

- **Never hardcode environment-specific values** (endpoints, thresholds, feature switches, email addresses). Read them from Custom Metadata Types, Custom Settings, or Named Credentials, through the project's config reader if it has one (see `sf-shared-utilities`)
- **Never hardcode a Salesforce Id**: record type, user, queue, group, or profile. Resolve a record type with `Schema.SObjectType.ObjectName.getRecordTypeInfosByDeveloperName()`. Resolve a user, queue, or group with a query by developer name or a config value
- Callout endpoints and credentials live in **Named Credentials** and External Credentials, never in code or custom metadata

## Logging

- **Never leave `System.debug` in production code unless explicitly told**
- Errors and operational logs go through the project's logger (see `sf-shared-utilities`), which must persist across rollbacks (platform event based)

## Forbidden Java Types

| ❌ Wrong | ✅ Correct |
|----------|-----------|
| `StringBuffer` / `StringBuilder` | `String` or `List<String>` with `String.join()` |
| `HashMap` | `Map<K, V>` |
| `ArrayList` | `List<T>` |
| `dt.addMilliseconds(n)` | `dt.addSeconds(n)` |

## Naming

- Classes: `PascalCase`, named after domain concepts (see `ddd-architecture`)
- Methods & variables: `camelCase`
- Constants: `UPPER_SNAKE_CASE`
- Layer suffixes: `*TriggerHandler`, `*Controller`, `*Service`, `*Repository`, `*Gateway`, `*Exception`
- Test classes: `[ClassUnderTest]Test` (e.g. `InvoiceRepositoryTest`)
