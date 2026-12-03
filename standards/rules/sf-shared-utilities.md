---
description: Use the project's shared frameworks (trigger handler, logger, config, REST routing, async jobs) instead of inventing alternatives, with reference shapes for repos that have none. Activates for all Apex files.
globs: "**/*.cls,**/*.trigger"
alwaysApply: false
---

# Shared Frameworks and Utilities

Every Salesforce codebase needs the same few cross-cutting pieces. **Use the ones the project already has. Never invent a second one.**

## Find what the project uses

Before writing a trigger, a log line, a config read, a REST endpoint, or a test mock, search the repo and its package dependencies:

| Role | Search for | Common choices |
|------|-----------|----------------|
| Trigger handler base class | `extends .*TriggerHandler`, `implements .*TriggerHandler` | Kevin O'Hara `TriggerHandler`, fflib `fflib_SObjectDomain`, Trigger Actions Framework, an in-house base class |
| Logger | `Logger.`, `Log.`, `ErrorLog` | Nebula Logger, an in-house platform-event logger |
| Configuration | `__mdt`, `getInstance(`, `getValue(` | Custom Metadata Types, hierarchy Custom Settings, an in-house key-value reader |
| REST routing | `@RestResource` | One `@RestResource` per resource, or an in-house router registered in custom metadata |
| Async jobs | `implements Queueable`, `implements Database.Batchable` | Plain `Queueable` / Batch Apex, an in-house job runner or scheduler |
| Test mocks | `implements System.StubProvider`, `fflib_ApexMocks` | A generic `StubProvider` (see `sf-test-standards`), fflib ApexMocks |
| Fake Ids | `IdGenerator`, `fflib_IDGenerator` | A small Id generator utility |

If a repo-local rule names these classes, use exactly those. If a dependency package provides one, call it with that package's namespace (`ns.ClassName`).

## When the project has none

Propose adding the missing piece to the **lowest shared layer** (a utilities package or folder), not to the feature. Ask the user before introducing a framework. The shapes below are what the other rules assume.

### Trigger handler

```apex
// Trigger body: one line
trigger InvoiceTrigger on Invoice__c (before insert, before update, after insert, after update) {
    new InvoiceTriggerHandler().run();
}

// Handler: override named hooks, never run()
public with sharing class InvoiceTriggerHandler extends TriggerHandler {
    public override void beforeInsert() { /* ... */ }
    public override void afterUpdate()  { /* ... */ }
}
```

The base class must offer: named hooks per trigger event, a bypass API (`TriggerHandler.bypass('InvoiceTriggerHandler')`, `clearBypass`, `clearAllBypasses`) for recursion control and data loads, and a changed-field helper. Never use static boolean flags for recursion.

### Logger

The logger must persist when the transaction rolls back, so it publishes a platform event (Publish Immediately) that a subscriber saves as a log record. It needs: a source (class name), a message, the exception (type, message, stack trace), and an optional related record Id.

```apex
try {
    // ...
} catch (Exception e) {
    Logger.error('InvoiceService', 'Issuing invoice failed', e, invoiceId);
    throw e; // or translate at a boundary
}
```

### Configuration

Read config from Custom Metadata Types (deployable, cached, readable in tests through a seam). Environment-specific values (sandbox vs production) are selected by the reader, for example by checking `Organization.IsSandbox`, never by `if` branches in feature code. The reader must let tests set values (see `sf-test-standards`).

### REST endpoints

One `@RestResource` class per resource, versioned in the URL (`/v1/invoices/*`). The resource class parses the request, calls a service, and writes the response. It holds no business logic.

## fflib (Apex Common + ApexMocks)

Use `fflib_SObjectDomain`, `fflib_SObjectSelector`, `fflib_SObjectUnitOfWork`, and `fflib_ApexMocks` **only in repos that already adopt the fflib pattern**. Do not introduce fflib into repos that don't use it, and do not mix fflib selectors with plain repositories for the same object.
