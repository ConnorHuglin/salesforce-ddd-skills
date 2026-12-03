---
name: sf-packaging
description: Guide commit conventions, PR structure, and the release flow for Salesforce 2GP package repos versioned with Conventional Commits and semantic-release. Use when the user asks about package versioning, version bumps, release process, commit message types, changelog, or what will go into the next release.
---

# Salesforce Package: Release & Versioning

Package repos use **Conventional Commits** with **semantic-release** (or an equivalent tool). The commit type determines the version bump; CI creates the package version and changelog. Check the repo's CI workflows and release config (`.releaserc`, `release.config.js`, or `package.json → release`) for the exact branches and plugins.

## Commit message conventions

| Type prefix | Version bump | When to use |
|------------|-------------|-------------|
| `feat:` | minor | New externally visible feature |
| `fix:` | patch | Bug fix or behaviour correction |
| `perf:` | patch | Performance improvement |
| `refactor:` | none by default | Internal restructure, no behaviour change (some configs bump patch) |
| `test:` | none | Test-only changes |
| `chore:` | none | Build scripts, CI config, metadata cleanup |
| `docs:` | none | Documentation only |
| `BREAKING CHANGE:` (footer) | major | API-breaking change; add to any type's footer |

**Rules:**
- Subject line under 72 characters, imperative mood; put detail in the body.
- A release with mixed types bumps to the highest: `feat:` + `fix:` → minor.
- `BREAKING CHANGE:` in any commit's footer triggers a major bump regardless of type.
- `feat!:` is shorthand for a breaking feature (same as `feat:` + `BREAKING CHANGE:` footer).
- Scope is optional but useful; use the bounded context or module: `feat(billing): add credit note issuing`.

## What counts as breaking in a package

In a managed package, the `global` surface cannot be removed or changed after a released version, so most breaking changes are blocked by the platform. Treat these as breaking and mark them:

- Changed behaviour of a `global` method that subscribers rely on
- Removed or renamed `@NamespaceAccessible` members used by other packages in the namespace
- Changed platform event payloads or REST contracts that other contexts consume
- A new required field or validation rule that existing callers will fail

## PR structure

| PR intent | Use type | Avoid |
|-----------|---------|-------|
| Single new feature | `feat:` | Mixing with unrelated fixes |
| Bug fix (+ test) | `fix:` | Splitting fix and test into separate PRs |
| Internal refactor | `refactor:` | Mixing with `feat:` in the same PR |
| Breaking API change | `feat!:` or `feat:` + `BREAKING CHANGE:` footer | Sneaking breaking changes into `fix:` |
| Tests only | `test:` | N/A |
| CI / config cleanup | `chore:` | N/A |

One coherent change per PR. Mixing features with refactors makes changelog entries ambiguous. With squash merges, the PR title becomes the commit message, so it must follow the convention too.

## Typical release flow

```
feature branch → PR review → merge to development branch → beta package version (automatic)
                                                              ↓
                                   PR review → merge to release branch → released version (after approval)
```

- **Development branch merge:** CI creates a **beta** version. Beta versions install in sandboxes and scratch orgs, not production.
- **Release branch merge:** CI creates and promotes a **released** version after approval. Released versions are suitable for production orgs.
- Check the CI run for the exact version number created.

**Never run these manually:**
```
sf package version create
sf package version promote
sf project deploy start
```
Running any of these locally produces untracked versions or breaks release history. CI handles everything.

## Pre-merge checklist

- [ ] All new metadata files use API version 66.0 (or the repo's higher default)
- [ ] No `System.debug` in production code; the project's logger is used
- [ ] All new Apex classes declare sharing (`with sharing`, `inherited sharing`, or `without sharing` + justification)
- [ ] Tests pass, with at least 75% coverage on new code and assertions on behaviour
- [ ] Commit or PR title type reflects the change (it drives the version bump)
- [ ] No deploy, versioning, or org-push commands in the diff
- [ ] `global` surface changes are intentional and additive
- [ ] If breaking: migration notes written in the PR body

## Reading the changelog

semantic-release writes release notes (and `CHANGELOG.md` when the changelog plugin is enabled):

| Changelog section | Comes from |
|------------------|------------|
| **Features** | `feat:` commits |
| **Bug Fixes** | `fix:` commits |
| **Performance Improvements** | `perf:` commits |
| **BREAKING CHANGES** | Any `BREAKING CHANGE:` footer |

`refactor:`, `test:`, `chore:`, and `docs:` commits do not appear by default.

If a commit lands under the wrong section, the type was incorrect. Accept it and use the correct type on the next commit; do not rewrite merged history.
