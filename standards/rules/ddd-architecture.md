---
description: Domain-driven design on Salesforce - bounded contexts as packages, ubiquitous language, layers, aggregates, repositories, domain events and anti-corruption layers. Activates for Apex and LWC files.
globs: "**/*.cls,**/*.trigger,**/lwc/**/*.js"
alwaysApply: false
---

# Domain-Driven Design on Salesforce

## Bounded contexts

- A **bounded context** is a part of the business with its own model and language (for example Billing, Scheduling, Customer Support). On Salesforce a bounded context maps to **one package** (2GP managed or unlocked), or to one clearly separated folder in an unmanaged org.
- Each context owns its custom objects, fields, Apex, LWC, and metadata. Another context reads that data through the owner's published service or events, not by querying or writing the owner's objects directly.
- Standard objects (`Account`, `Case`, `WorkOrder`) are shared. Give each one a single owning context that holds its repository and trigger handler. Other contexts extend it through their own fields and call the owner's service.
- When a domain manifest exists for the context (see the `sf-multi-agent` skill), read it before changing code in that context.

## Ubiquitous language

- Name classes, methods, fields, and LWC components after the terms the domain experts use, as listed in the domain manifest. `InvoiceService.issue()` beats `InvoiceHelper.processRecords()`.
- One term means one thing inside a context. If the same word means different things in two contexts (for example "Order"), keep the models separate and translate at the boundary.
- Avoid technical filler names: `Helper`, `Util`, `Manager`, `Handler2`. A class that only exists to share code across a context belongs in its domain or service layer under a domain name.

## Layers

```
Entry points   *TriggerHandler, *Controller (@AuraEnabled), REST resources, @InvocableMethod, Batch/Queueable/Schedulable
      ↓
Application    *Service        use cases: orchestrate, enforce access, own the transaction
      ↓
Domain         domain classes  business rules and invariants; pure Apex, no SOQL, DML, or callouts
      ↓
Infrastructure *Repository (SOQL/DML), *Gateway or *Client (callouts), event publishers
```

- Entry points translate input (trigger context, request body, LWC params) into a service call, and translate results or exceptions back. They hold no business rules.
- Application services implement one use case per public method. They load data through repositories, call domain logic, then save through repositories.
- Domain classes hold the rules: validation, state transitions, calculations. They take and return records or value objects and never query, write, or call out, so they unit-test without mocks.
- Infrastructure classes are the only place for SOQL, DML, HTTP callouts, and event publishing.
- Each layer calls only the layer directly below it. A controller never calls a repository. A service never calls another context's repository.
- Small features may merge the domain layer into the service. Split out a domain class as soon as the same rule is needed in two use cases, or the service mixes rules with orchestration.

## Aggregates

- An **aggregate** is a cluster of records saved together that must stay consistent, with one **aggregate root** (for example `Order__c` with its `Order_Line__c` children). Invariants that span the cluster are enforced through the root.
- One repository per aggregate root. Child records are loaded and saved through the root's repository, not their own.
- Change one aggregate per transaction where possible. Update other aggregates through domain events or a follow-up `Queueable`, so a failure in one does not roll back the other.
- Refer to another aggregate by Id (lookup), not by holding and saving its records.

## Value objects

Wrap concepts that have rules but no identity (money with currency, an address, a date range, an email) in small immutable Apex classes. Validate in the constructor. Keep them inside the domain layer.

```apex
public class DateRange {
    public final Date startDate;
    public final Date endDate;

    public DateRange(Date startDate, Date endDate) {
        if (startDate == null || endDate == null || endDate < startDate) {
            throw new IllegalArgumentException('A date range needs a start date on or before its end date');
        }
        this.startDate = startDate;
        this.endDate = endDate;
    }

    public Boolean overlaps(DateRange other) {
        return this.startDate <= other.endDate && other.startDate <= this.endDate;
    }
}
```

## Domain events

- Communicate across contexts with **platform events** (or Change Data Capture) named in the past tense after what happened: `Invoice_Issued__e`, `Appointment_Rescheduled__e`.
- The publishing context owns the event and its payload. Subscribers live in the consuming context and must be idempotent, because events can be redelivered.
- Publish After Commit (see `soql-dml-safety`), so subscribers never see work that rolled back.
- Do not use events inside a single context where a direct service call is clearer.

## Integrations: anti-corruption layer

- Each external system gets a **gateway** (`*Gateway` or `*Client`) in the infrastructure layer that owns the HTTP calls, Named Credential, and payload DTOs.
- Translate external payloads into the domain's own types at the gateway. External field names and codes never leak into services or domain classes.
- Inbound REST endpoints translate the request into a service call and the result into the published response contract. Version the contract (`/v1/`) and never expose SObjects directly.

## Context map

When a feature crosses contexts, state the relationship before coding:

| Relationship | Meaning on Salesforce |
|--------------|-----------------------|
| Upstream / downstream | Downstream package depends on upstream package and calls its `global` or `public` service |
| Published language | Shared platform event or DTO contract owned by the upstream context |
| Anti-corruption layer | Downstream translates the upstream model into its own at a gateway or adapter |
| Shared kernel | A small lower-layer package both contexts depend on. Keep it minimal and change it with both teams |

If a change would make two domain packages depend on each other, stop and propose an event, an interface in a lower layer, or a move of the logic to the owning context.
