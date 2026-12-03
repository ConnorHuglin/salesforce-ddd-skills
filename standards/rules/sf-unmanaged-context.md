---
description: Context for unmanaged Salesforce repos (no namespace, force-app layout, org-based deployment). Activates when editing files under force-app/.
globs: "**/force-app/**"
alwaysApply: false
---

# Unmanaged Salesforce Repo Context

An unmanaged repo deploys source straight to an org instead of building a package. It usually holds the **org app**: configuration, flows, page layouts, and the glue between installed packages.

## Key Characteristics

- **No namespace.** Never prefix your own class names, field API names, or references
- **Source layout:** `force-app/main/default/` (standard SFDX structure), unless `sfdx-project.json` says otherwise
- **API version:** 66.0 for all new files, even when `sourceApiVersion` in `sfdx-project.json` is lower

## Two kinds of objects

- **Local (no prefix):** defined in this repo, for example `Region__c`
- **Package objects (prefixed):** defined in installed managed packages and referenced with their namespace:
  - SObject and field API names: double underscore, `ns__Invoice__c`, `ns__Status__c`
  - Apex types: dot notation, `ns.InvoiceService`

## Keep domain logic in its context

The org app sits at the top of the dependency graph and may call any package. It should still not become a dumping ground:

- Business rules for a bounded context belong in that context's package. Put code here only when it is genuinely org-specific (configuration glue, one-off automation, org-only integrations)
- Organise Apex here by domain too (folder or name prefix), and follow the same layering (see `ddd-architecture`)
- Prefer calling a package's service over querying or writing its objects directly

## Script and tooling code

Some unmanaged repos hold test-data or admin tooling that is deployed everywhere but must never run in production. Every entry point of such code checks `[SELECT IsSandbox FROM Organization LIMIT 1].IsSandbox` and stops in production, unless the repo-local rules say otherwise.

## Deployment

Unmanaged repos have no package versions: changes go to the org through CI after a reviewed merge. See the deployment policy in `sf-project-context`. **Never run `sf project deploy` or any equivalent command directly.**
