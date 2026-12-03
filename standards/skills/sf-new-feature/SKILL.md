---
name: sf-new-feature
description: Plan and scaffold a new Salesforce feature using domain-driven design - pick the owning bounded context and package, place code in the right layer, and plan tests. Use when the user wants to add new functionality, create a new component, build a feature, or asks where something should live.
---

# New Feature: Plan & Scaffold

Settle ownership, layer placement, and structure before writing any code. Produce a plan for the user to confirm first.

## Step 1: Which bounded context owns this?

1. Read the workspace: each package's `sfdx-project.json` (namespace, dependencies) and any domain manifests (`docs/ai/`, `docs/domain/`). If the repo-local rules include a package map, use it.
2. Name the domain concept the feature is about in the domain's own words. The context whose ubiquitous language contains that concept owns the feature.
3. Place it:

| The feature is… | Put it in… |
|-----------------|-----------|
| A business rule about one domain's concept | That domain's package |
| Needed by several domains, with no domain meaning (logging, routing, ids, config) | The shared utilities layer |
| Org-specific glue, configuration, or a one-off automation | The unmanaged org app |
| Spanning two domains | The context that owns the decision; the other reacts through a service call or a domain event |
| A new concept no context owns | Propose a new context (use the `sf-domain-modeling` skill) before writing code |

4. Check the dependency direction (see `sf-project-context`): lower layers never depend on higher ones, and two domain packages never depend on each other. If the feature needs that, propose an event or an interface in a lower layer.

## Step 2: Confirm source layout

Read `sfdx-project.json → packageDirectories` and list the folder before generating any file path. Never assume the layout from the repo name.

## Step 3: Layer the code

```
*TriggerHandler / *Controller / REST resource / Invocable    entry point
        ↓
   *Service              use case: orchestration, access, transaction
        ↓
   domain classes        business rules, value objects (no SOQL/DML)
        ↓
   *Repository / *Gateway    SOQL and DML / callouts
```

| Layer | Responsibility | SOQL/DML? | Example |
|-------|---------------|-----------|---------|
| Entry point | Translate input, call the service, translate output | ❌ | `InvoiceTriggerHandler`, `InvoiceController` |
| Service | One use case per public method; loads, calls domain, saves | ❌ (via repositories) | `InvoiceService.issue()` |
| Domain | Rules, invariants, calculations | ❌ | `InvoicePolicy`, `Money`, `DateRange` |
| Repository | All SOQL and DML for one aggregate root; `Database.*` only | ✅ | `InvoiceRepository` |
| Gateway | Callouts to one external system; translates payloads | Callouts only | `PaymentProviderGateway` |

Rules:
- One trigger per SObject; trigger body is a single `new MyTriggerHandler().run();`
- Handler extends the project's trigger handler base class; override named hooks, never `run()`
- Repository, service, and gateway are singletons with `@TestVisible private static ... instance`
- No cross-layer skipping (a controller must not call a repository directly)
- Reuse before adding (see `code-reuse`): search the owning repository and service first

## Step 4: Data model and events

- New objects and fields belong to the owning context's package. Name them in the ubiquitous language
- Decide the aggregate: which record is the root, which are children saved with it
- If another context must react, define a past-tense platform event (`Invoice_Issued__e`) owned by this context, published after commit

## Step 5: Configuration

Any environment-varying value goes in Custom Metadata or Custom Settings, read through the project's config reader (see `sf-shared-utilities`). Endpoints and secrets go in Named Credentials. Name config records after the context and purpose: `Billing_Invoice_Due_Days`.

## Step 6: Tests

Write tests alongside the feature, not after.

| What to test | Pattern | DML? |
|-------------|---------|------|
| Domain class / value object | Plain unit test, records in memory | ❌ |
| Service or controller | `Test.createStub` for repositories and gateways | ❌ |
| Repository | `@TestSetup` + `Database.insert` | ✅ |
| End-to-end / trigger | `@TestSetup` + real data, 200 records for bulk | ✅ |

Minimum checklist:
- [ ] `@IsTest(testFor='ApexClass:...')` on every test class, without `SeeAllData=false`
- [ ] `Test.startTest()` / `Test.stopTest()` wraps the action under test
- [ ] `Assert.areEqual(expected, actual, 'message')` for all assertions
- [ ] Every config value the code reads is set through the config reader's test seam
- [ ] Synthetic Ids from the project's Id generator where no persisted record is needed

## Step 7: Commit and PR

- Use `feat:` for new functionality (see the `sf-packaging` skill for commit types).
- Keep the PR scoped to one coherent change; do not mix feature code with unrelated refactors.
- All new metadata files use API version 66.0 (or the repo's higher default).
- No deploy commands in the branch; CI handles packaging and deployment after merge.

## Output

Before generating any code, produce a short plan:

1. **Bounded context + repo + path**: where the code will live, and why that context owns it
2. **Domain terms**: the ubiquitous-language names you will use
3. **Layer sketch**: classes per layer, the aggregate root, and any events
4. **Config**: new custom metadata records or Named Credentials
5. **Test approach**: which layers get which test style
6. **Commit type**: `feat:` / `fix:` / `refactor:` / other

Ask the user to confirm the plan before writing code.
