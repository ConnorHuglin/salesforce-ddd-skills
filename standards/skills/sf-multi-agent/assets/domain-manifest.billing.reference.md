# Domain manifest: Billing (`bill`)

_This is a **reference example** of a filled domain manifest for a fictional Billing package. Copy the structure into your product repo (e.g. `docs/ai/domain-manifest.md`) and describe your own bounded context. Do not keep this file as a live manifest._

---

## Domain name

Billing: turning delivered work into invoices, collecting payment, and handling credit notes.

## Ubiquitous language

| Term | Meaning |
|------|---------|
| Invoice | A request for payment sent to an account. Draft until issued; immutable once issued |
| Invoice Line | One billable item on an invoice. Saved only through its invoice |
| Issue | The act of finalising a draft invoice: it gets a number and can no longer change |
| Credit Note | A separate document that reverses all or part of an issued invoice. Issued invoices are never edited |
| Billing Account | The `Account` that receives invoices, with billing address and payment terms |
| Payment Terms | Number of days between issue date and due date |

## Ownership

- **Package / namespace:** `billing` package, namespace `bill`
- **Upstream (depends on):** shared utilities, core data
- **Downstream (depends on this):** the unmanaged org app
- **Owned objects:** `bill__Invoice__c` (aggregate root), `bill__Invoice_Line__c`, `bill__Credit_Note__c`
- **Owned events:** `bill__Invoice_Issued__e`, `bill__Payment_Received__e`

## Entry points

```
src/main/triggers/          InvoiceTrigger → InvoiceTriggerHandler
src/main/classes/service/   InvoiceService (issue, cancel), CreditNoteService
src/main/classes/domain/    InvoicePolicy, Money, PaymentTerms
src/main/classes/repository/ InvoiceRepository (invoice + lines), CreditNoteRepository
src/main/classes/gateway/   PaymentProviderGateway (Named Credential: Payment_Provider)
src/main/lwc/               invoiceSummary, invoiceLineEditor
```

## Invariants & policies

- An issued invoice is immutable. Corrections are made with a credit note.
- An invoice's total always equals the sum of its lines, in one currency.
- Invoice numbers are assigned only on issue, are unique, and never reused.
- Invoice lines are saved only through `InvoiceRepository`.
- Other contexts learn about issued invoices from `bill__Invoice_Issued__e`; they never query `bill__Invoice__c` directly.
- Payment provider codes are translated in `PaymentProviderGateway` and never stored on domain objects.

## Related shards

- `ddd-architecture` rule: layers, aggregates, events
- `soql-dml-safety` rule: repository and callout ordering
- Scheduling domain manifest: produces the completed work that Billing invoices

## Stale after

Re-validate when an event payload or the `global` API changes, a new object is added, or after a major release. Suggested cadence: quarterly.
