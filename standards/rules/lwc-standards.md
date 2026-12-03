---
description: LWC JavaScript and HTML template standards for Lightning Web Components.
globs: "**/lwc/**"
alwaysApply: false
---

# LWC Standards

## HTML Templates — Logic-Less Rule

LWC templates do **not** support expressions, ternaries, or arithmetic. All computed values must live in JavaScript getters.

```html
<!-- ❌ Compile errors in LWC -->
<p>{record.Name + ' - ' + record.Industry}</p>
<span>{count + 1}</span>
<span>{isActive ? 'Yes' : 'No'}</span>
<template lwc:if={items.length > 0}>

<!-- ✅ Use JS getters -->
<p>{formattedTitle}</p>
<span>{rowNumber}</span>
<span>{activeLabel}</span>
<template lwc:if={hasItems}>
```

```javascript
get formattedTitle() {
    return this.record ? `${this.record.Name} - ${this.record.Industry}` : '';
}
get rowNumber() { return this.index + 1; }
get activeLabel() { return this.isActive ? 'Yes' : 'No'; }
get hasItems() { return this.items && this.items.length > 0; }
```

No object literals in templates either: `{{"key": "val"}}` is invalid — define a getter instead.

## Component Composition

When a UI grows beyond a simple view, prefer composing it from smaller reusable LWC components instead of building one large monolith. For example, a dashboard should usually be split into focused pieces such as panels, lists, action areas, and shared empty/state widgets that can be reused elsewhere.

Name reusable child components generically whenever possible. A top-level page can stay domain-specific, but lower-level pieces should describe their role, not the parent screen: for example, `adminDashboard` is fine for the main container, while a list child should be something like `recordList` or `dataList`, not `adminDashboardList`.

Keep these reusable components configurable through clear `@api` inputs so they can adapt to different use cases without copy-paste. Prefer passing the object, columns, filters, labels, view state, or other context needed to render the same component in multiple places.

## Conditional Rendering

Use `lwc:if` / `lwc:elseif` / `lwc:else` (introduced API 55.0). **`if:true` and `if:false` are deprecated** and must not be used in new code.

```html
<!-- ❌ Deprecated — do not use in new code -->
<template if:true={isLoading}>...</template>
<template if:false={isLoading}>...</template>

<!-- ✅ Correct -->
<template lwc:if={isLoading}>
    <lightning-spinner></lightning-spinner>
</template>
<template lwc:elseif={hasError}>
    <p>{errorMessage}</p>
</template>
<template lwc:else>
    <p>{content}</p>
</template>
```

`if:false` has no direct new equivalent — use a negated JS getter with `lwc:if`, or restructure with `lwc:else`. Existing codebases often contain legacy `if:true`/`if:false` usage that still functions; migrate to `lwc:if` when editing those templates.

## JavaScript

```javascript
// Always import all used decorators explicitly
import { LightningElement, api, track, wire } from 'lwc';

export default class MyComponent extends LightningElement {
    @api recordId;

    // Clean up in disconnectedCallback
    disconnectedCallback() {
        // clear intervals, remove event listeners
    }
}
```

- Prefer **LDS** (`getRecord`, `updateRecord`, `getPicklistValues`) over imperative Apex calls where the data is record-based
- Wrap all imperative Apex calls in `try/catch` and surface errors via `AuraHandledException`:

```javascript
async handleSave() {
    try {
        await saveRecord({ data: this.payload });
    } catch (e) {
        // AuraHandledException message is in e.body.message
        this.errorMessage = e.body?.message ?? 'An unexpected error occurred';
    }
}
```

A `@wire` handles both `data` and `error`. Use the function form so a failed wire is visible:

```javascript
import { getRecord } from 'lightning/uiRecordApi';

@wire(getRecord, { recordId: '$recordId', fields: FIELDS })
wiredRecord({ data, error }) {
    if (data) {
        this.record = data;
        this.errorMessage = undefined;
    } else if (error) {
        this.record = undefined;
        this.errorMessage = error.body?.message ?? 'An unexpected error occurred';
    }
}
```

## Styling

- Use **SLDS utility classes** (e.g. `slds-m-around_medium`, `slds-p-horizontal_small`)
- Never hardcode margins, padding, or colours in inline styles or component CSS
