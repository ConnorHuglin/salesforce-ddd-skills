# Documentation Registry

This file is a curated list of Salesforce documentation sources for AI tools. It keeps everyone working from the same docs, and gives new team members a single place to onboard from.

How each tool uses it:

- **Cursor** indexes these URLs as `@Docs` (steps below).
- **Claude Code and Codex** have no docs index. Paste or reference the URL in the prompt, or let the agent fetch it with its web tool when it needs the source.

## How to add a doc in Cursor

1. Open Cursor Settings (`Cmd+,`) → **Features** → **Docs**
2. Click **+ Add new doc**
3. Paste the **Prefix** from the table below as the URL — this also acts as the crawl limit, so Cursor indexes only the relevant section
4. Give it the **Name** from the table so the team uses consistent names when typing `@Docs`

To share a doc with teammates on the same Cursor team account, toggle **Share with Team** when adding it.

---

## Registry

### Apex

| Name | URL | Notes |
|------|-----|-------|
| Apex Developer Guide | https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/ | Governor limits, DML, SOQL, `with sharing`, `@TestVisible`, test framework (`Assert.*`) |
| Apex Reference Guide | https://developer.salesforce.com/docs/atlas.en-us.apexref.meta/apexref/ | Full API reference for all system classes (`Database`, `Schema`, `Test`, `UserInfo`, etc.) |

### SOQL / SOSL

| Name | URL | Notes |
|------|-----|-------|
| SOQL and SOSL Reference | https://developer.salesforce.com/docs/atlas.en-us.soql_sosl.meta/soql_sosl/ | `WITH USER_MODE`, relationship queries, aggregate functions, semi-joins |

### LWC

| Name | URL | Notes |
|------|-----|-------|
| LWC Developer Guide | https://developer.salesforce.com/docs/platform/lwc/guide/ | `lwc:if`/`lwc:elseif`/`lwc:else`, decorators (`@api`, `@track`, `@wire`), `disconnectedCallback`, component targets |
| LWC Component Reference | https://developer.salesforce.com/docs/component-library/ | Base component APIs (`lightning-record-form`, `lightning-datatable`, etc.) |

### Salesforce DX / sf CLI

| Name | URL | Notes |
|------|-----|-------|
| Salesforce DX Developer Guide | https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/ | Project structure, scratch orgs, package development model |
| sf CLI Command Reference | https://developer.salesforce.com/docs/atlas.en-us.sfdx_cli_reference.meta/sfdx_cli_reference/ | All `sf` commands — project deploy, package version create, org commands |

### Metadata API

| Name | URL | Notes |
|------|-----|-------|
| Metadata API Developer Guide | https://developer.salesforce.com/docs/atlas.en-us.api_meta.meta/api_meta/ | Metadata types, `.js-meta.xml` format, API versions, deployment behaviours |

### REST API

| Name | URL | Notes |
|------|-----|-------|
| REST API Developer Guide | https://developer.salesforce.com/docs/atlas.en-us.api_rest.meta/api_rest/ | `@RestResource`, `HttpGet`/`HttpPost`, request/response handling |

### Field Service

| Name | URL | Notes |
|------|-----|-------|
| Field Service Developer Guide | https://developer.salesforce.com/docs/atlas.en-us.field_service_dev.meta/field_service_dev/ | FSL Apex APIs, work orders, service appointments, scheduling, dispatcher console |

### Objects and Fields Reference

| Name | URL | Notes |
|------|-----|-------|
| Salesforce Objects and Fields | https://developer.salesforce.com/docs/atlas.en-us.object_reference.meta/object_reference/ | Standard object schemas — fields, relationships, and supported operations for all Salesforce objects |

### Security

| Name | URL | Notes |
|------|-----|-------|
| Security Implementation Guide | https://developer.salesforce.com/docs/atlas.en-us.securityImplGuide.meta/securityImplGuide/ | Sharing rules, FLS, `WITH USER_MODE` vs `WITH SECURITY_ENFORCED` (deprecated Summer '23) |

---

## Adding a doc? Update this file too

When you find a doc that would benefit others, open a PR to this file with the new row. Keep the URL prefix as tight as possible to avoid slow or noisy indexing in Cursor.
