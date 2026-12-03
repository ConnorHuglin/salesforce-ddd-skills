---
name: sf-domain-modeling
description: Model a Salesforce domain with domain-driven design - discover bounded contexts and ubiquitous language, draw a context map, map contexts to packages, define aggregates and domain events, and write domain manifests. Use when the user is designing a new package or domain, splitting a monolithic org into packages, untangling package dependencies, or asks about bounded contexts, aggregates, or context maps.
---

# Salesforce Domain Modeling

Turn a business area into bounded contexts, packages, aggregates, and events before code is written. Work with the user: domain knowledge comes from them, so ask rather than invent. Produce documents, not code.

## Step 1: Gather the language

Ask for, or read from existing docs and code:

- The business process in the user's words, step by step (a lightweight event storm: "what happens, in order, in the past tense": _Order Placed, Appointment Scheduled, Work Completed, Invoice Issued_)
- Who does each step (role or system) and what decision they make
- The nouns that keep coming up, and where the same noun means different things

Write a glossary as you go. Flag every term with two meanings: that is usually a context boundary.

## Step 2: Find the bounded contexts

Group the events and terms into contexts. A good boundary:

- Has its own consistent language (one meaning per term)
- Is owned by one team or role
- Changes for its own reasons, at its own pace
- Can do its core job when its neighbours are down (it reacts to their events later)

Signals of a wrong boundary: two contexts that must always change together, constant synchronous calls in both directions, or a context with no clear owner.

Classify each context: **core** (where the business differentiates; invest most), **supporting** (needed, specific to you), or **generic** (buy or use a standard: AppExchange, standard objects, an off-the-shelf library).

## Step 3: Draw the context map

For each pair of contexts that interact, state the relationship (see `ddd-architecture`): upstream/downstream, published language (event or DTO), anti-corruption layer, or shared kernel. Draw it as text:

```
[Sales] --Order_Placed__e--> [Scheduling] --Work_Completed__e--> [Billing]
                                   |                                |
                         ACL: RoutingGateway              ACL: PaymentProviderGateway
```

Check for cycles. If two contexts depend on each other, either merge them, move the shared decision to one of them, or decouple one direction with events.

## Step 4: Map contexts to Salesforce

| Model element | Salesforce shape |
|---------------|------------------|
| Bounded context | One 2GP package (managed or unlocked) with its own namespace or folder; unmanaged org folder only for org-specific glue |
| Shared kernel / generic utilities | Lower-layer package all contexts may depend on |
| Dependency direction | `sfdx-project.json` package dependencies, forming a DAG |
| Aggregate root | A custom or standard object with its own repository; children via master-detail or lookups saved through the root |
| Domain event | Platform event owned by the publishing context, Publish After Commit |
| Published service | `global` (cross-namespace) or `@NamespaceAccessible` (same namespace) application service with DTOs |
| Anti-corruption layer | `*Gateway` class + Named Credential per external system |

Standard objects are shared by the platform. Give each one a single owning context; others add their own fields and go through the owner's service.

## Step 5: Define aggregates

For each core context, list its aggregates:

- **Root** and **children**
- **Invariants** the aggregate protects ("an issued invoice never changes")
- **Commands** that change it (use cases on the service: `issue`, `cancel`)
- **Events** it emits after those commands

Keep aggregates small. If two records do not share an invariant, they are separate aggregates linked by Id.

## Step 6: Plan the migration (existing orgs)

When splitting an existing org into packages:

1. Start with the generic layer (utilities) and move it into a package first: it has no upward dependencies.
2. Pick one well-bounded supporting or core context next. Move its objects, Apex, and tests together.
3. Replace direct cross-context queries and DML with service calls or events before moving the code, so the move itself is mechanical.
4. Leave org-specific glue in the unmanaged app.

Each step is its own PR and release. Never move code and change behaviour in the same step.

## Output

Write a short design document with:

1. **Glossary**: terms per context, with conflicts called out
2. **Contexts**: name, classification (core / supporting / generic), owner, purpose in one sentence
3. **Context map**: text diagram plus the relationship type for each arrow
4. **Package plan**: package per context, namespaces, dependency DAG
5. **Aggregates and events** for each core context
6. **Open questions** for the domain experts
7. **Next step**: the first slice to build or migrate

Then offer to write one domain manifest per context, using the templates from the `sf-multi-agent` skill, saved in the owning repo (e.g. `docs/ai/domain-manifest.md`).
