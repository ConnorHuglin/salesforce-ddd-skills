---
description: Reuse or extend existing methods instead of writing duplicates (repositories, services, utilities, LWC). Activates for Apex and LWC files.
globs: "**/*.cls,**/*.trigger,**/lwc/**/*.js"
alwaysApply: false
---

# Reuse Code, Don't Duplicate It

We reuse code as much as possible. Before writing a new method, look for one that already does the job. This applies to repositories, services, selectors, helpers, and LWC utilities alike.

## Before adding a method

1. Search where the logic belongs first: the object's repository, the domain's service, or the shared module. Then search more widely by what the code does, such as the filter field (`WHERE CaseId IN :`), the field it sets, or the calculation.
2. Check the shared layers before writing a helper: the project's shared utilities (see `sf-shared-utilities`) and the lower-layer packages this one depends on (see `sf-project-context`).
3. Pick the first option that fits:
   - **Reuse as-is** when the existing method returns or does what you need. Extra fields or extra output are fine.
   - **Extend it** when a small change makes it fit, such as adding a field, an optional parameter, or an overload. Check its callers first, and keep their behavior the same.
   - **Add a new method** only when neither works. Say why in the PR description.

If two places need the same logic and neither can call the other, move the logic to one shared method that both call. Respect the layering and the dependency direction. If the two places are in different bounded contexts, prefer a service call or event over sharing code (see `ddd-architecture`).

```apex
// ❌ BAD: a new repository method that duplicates getCasesByAccountId
public List<Case> getIdsAndAccountIdsByAccountIds(Set<Id> accountIds) {
    return [SELECT Id, AccountId FROM Case WHERE AccountId IN :accountIds];
}

// ✅ GOOD: reuse the existing method, which already returns Id and AccountId
List<Case> cases = CaseRepository.getInstance().getCasesByAccountId(accountIds);
```

## Repositories

- Extend an existing query, for example by adding fields to its `SELECT`, instead of adding a near-copy with a different name.
- For DML, follow the existing overload pattern, e.g. `updateRecords(List<X> records, Boolean allOrNone)` returning `List<Database.SaveResult>`.

## When not to reuse

- The method does something extra you don't want: an extra filter (status, date, `IsActive`), DML, a callout, or a notification.
- It loads heavy data, such as long text or JSON, and your caller handles large volumes. This is a heap risk in batches.
- It runs with different sharing, e.g. a `without sharing` class like `AdminRepository`. Reusing it would quietly change which records your code can see or change.
- Reusing it would break the layering, for example a controller calling a repository directly or another domain's service.
- Extending it would change results or performance for many existing callers.

## Clean up

If your change leaves an existing method with no callers, remove it or merge it into the method you use. Do not leave both.
