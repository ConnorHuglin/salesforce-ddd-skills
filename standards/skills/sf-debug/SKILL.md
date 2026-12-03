---
name: sf-debug
description: Investigate and diagnose bugs in Salesforce Apex, triggers, LWC, flows, and async jobs. Use when the user mentions an error, unexpected behaviour, a failing test or job, or asks to debug or trace a specific issue.
---

# Salesforce Debug & Investigation

Start at the narrowest scope and widen only if needed. Read-only queries are fine in any org; anything that changes an org follows the `no-production-mutations` rule.

## Step 1: Triage, which layer?

| Symptom | Likely layer | Start here |
|---------|-------------|------------|
| Unhandled exception / `System.DmlException` | Repository or service | Log records + debug log |
| `FIELD_CUSTOM_VALIDATION_EXCEPTION` | Validation rule or flow | Setup → Validation Rules / Flow builder |
| LWC shows no data or JS error in console | LWC → Apex controller | Browser console + controller |
| Record not updating, no error | Trigger bypass active? Flow ordering? | Trigger framework bypass state, Flow trigger order |
| Callout / integration failure | Gateway or REST resource | Debug log CALLOUT lines + log records + Named Credential |
| Governor limit exception | Bulk operation or loop SOQL/DML | Debug log LIMIT lines |
| Scheduled or batch job not running | Scheduler / job config | `CronTrigger` and `AsyncApexJob` |
| Platform event subscriber not reacting | Subscriber trigger or flow | Event subscriber status in Setup, `EventBusSubscriber` |
| Works in one context, not another | Package boundary | Check the owning context's service and the domain manifest |

## Step 2: Application logs

If the project has a persistent logger (see `sf-shared-utilities`), query its log object before opening a debug log. Find the object and field names in the logger's package, then filter by recent date and source class:

```sql
SELECT Id, CreatedDate, <source field>, <message field>, <exception type field>, <related record field>
FROM <Log object>
WHERE CreatedDate = LAST_N_DAYS:1
ORDER BY CreatedDate DESC
LIMIT 50
```

No logger, or nothing logged? Note it as a finding: the failing path swallowed or never logged its error.

## Step 3: Debug log

1. Set a trace flag for the target user (or the Automated Process user for platform event and async work). This creates records: only in a non-production org, or have a person do it in production.
2. Recommended log levels for triage: `APEX_CODE: DEBUG`, `CALLOUT: INFO`, `DB: INFO`, `VALIDATION: INFO`, `WORKFLOW: INFO`, `APEX_PROFILING: NONE`, `SYSTEM: NONE`.
3. Key prefixes to scan in the raw log:

| Prefix | What it shows |
|--------|--------------|
| `EXCEPTION_THROWN` / `FATAL_ERROR` | Exception type + message |
| `DML_BEGIN` / `DML_END` | DML event with object and row count |
| `SOQL_EXECUTE_BEGIN` | Query text and cumulative governor usage |
| `LIMIT_USAGE_FOR_NS` | Governor snapshot per namespace |
| `CALLOUT_REQUEST` / `CALLOUT_RESPONSE` | Outbound HTTP calls |
| `CODE_UNIT_STARTED` | Which trigger, flow, or class ran, in order |

## Step 4: Governor limit issues

If `LIMIT_USAGE_FOR_NS` shows SOQL queries or DML rows nearing the limit:

- SOQL inside a loop → pre-query outside, build a `Map` keyed by Id
- DML inside a loop → collect into a `List`, single repository call after the loop
- Multiple DML calls per transaction → consolidate through the aggregate root's repository
- Recursion → the same handler runs repeatedly in `CODE_UNIT_STARTED`; use the trigger framework's bypass
- Unexpectedly large trigger batch → check whether a data load bypassed or overloaded the trigger
- Limits shared across namespaces → each managed package has its own SOQL/DML limits; the org's unmanaged code does not

## Step 5: Async and batch debugging

```sql
-- Scheduled jobs
SELECT Id, CronJobDetail.Name, State, NextFireTime FROM CronTrigger WHERE State != 'DELETED'

-- Recent async job history
SELECT Id, ApexClass.Name, JobType, Status, NumberOfErrors, ExtendedStatus, CreatedDate
FROM AsyncApexJob
WHERE CreatedDate = LAST_N_HOURS:24
ORDER BY CreatedDate DESC
```

If the project uses its own job runner or scheduler, check its configuration metadata (active flag, class name) too.

## Step 6: LWC front-end

1. Browser DevTools → Console: look for JS errors.
2. Network tab: failed Apex calls return an error with an `AuraHandledException` body; the `message` field holds the user-facing error.
3. If `e.body?.message` is empty, the controller is not translating the exception; verify it throws `AuraHandledException` with a readable message.
4. Wire adapter returns nothing: check the `@wire` import path, the field list, and FLS/sharing for the running user.

## Step 7: Environment gaps

- **Configuration:** the value exists in custom metadata for this environment (sandbox vs production rows if the config reader distinguishes them).
- **Named Credentials:** the endpoint and credential mapping exist in this org; sandboxes often point at a test endpoint.
- **Package version mismatch:** the installed beta/released version in the org is the one expected.
- **Data shape:** the bug needs data that exists in production but not in the sandbox (record types, owners, missing lookups).

## Output format

```
Layer:       [layer and bounded context]
Root cause:  [one sentence]
Evidence:    [log entry / debug log line / SOQL result]
Fix:         [concrete change or next step]
Test:        [test that would have caught it]
```

If multiple hypotheses remain after investigation, list them ranked by likelihood before recommending a fix.
