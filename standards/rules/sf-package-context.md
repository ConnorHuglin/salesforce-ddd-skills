---
description: Context for 2nd-generation managed and unlocked package repos. Activates when editing Salesforce source files under src/.
globs: "**/src/**/*.cls,**/src/**/*.trigger,**/src/**/*-meta.xml,**/src/**/lwc/**,**/src/**/aura/**"
alwaysApply: false
---

# Package Repo Context

You are working in a **2nd-generation (2GP) Salesforce package** repo, managed or unlocked. In domain-driven terms, a package is usually one bounded context or one shared layer (see `ddd-architecture`).

## Key Characteristics

- **Source layout varies by repo.** Read `sfdx-project.json → packageDirectories` and list the folder before generating file paths. Common layouts:
  - `src/main/` + `src/test/`
  - `src/main/` + `src/test/` + extra folders (`src/lwc/`, `src/legacy/`)
  - `src/main/` + `src/core/` (core split from extension code)
  - Flat `src/classes/`, `src/objects/`, `src/tests/`
- **Within a managed package, own Apex types use bare names** (no namespace prefix). Use `namespace.ClassName` only for another package's Apex types. Custom object and field API names use the `namespace__` double-underscore form when referenced from outside the package
- **API version:** 66.0 for all new files. Existing files may have lower versions; do not copy their version for new files
- **Cross-package references** use the target package's namespace prefix, and only go to lower layers (see `sf-project-context`)

## Public surface

- In a managed package, `global` classes and methods are a **permanent contract**: they cannot be removed or have their signature changed after a released version. Make something `global` only when a subscriber org or another package must call it, and design it as a published interface (DTOs in, DTOs out)
- Prefer `public` with `@NamespaceAccessible` for calls between packages in the same namespace
- Never expose internal domain classes or SObject-shaped internals through `global` methods. Expose an application service

## Namespace Lookup

1. `sfdx-project.json → namespace` (empty or absent means no namespace)
2. `package.json → sfdx.namespace`, if the repo keeps it there
3. Prefixes already in use in the codebase (`ns__Field__c`, `ns.ClassName`)

## Release Process

- **Never run** `sf package version create`, `sfdx force:package:version:create`, or any deploy or promote command directly
- Package versions are created by CI after merge, typically: merge to the development branch creates a **beta** version; merge to the release branch creates and promotes a **released** version after approval. Check the repo's workflows for the exact branches
- The commit type drives the version bump (see the `sf-packaging` skill)
