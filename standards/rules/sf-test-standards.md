---
description: Test class standards including API 66, testFor, StubProvider mocks, repository injection, and testing domain logic without the database. Activates for test classes.
globs: "**/*Test.cls,**/*Test.cls-meta.xml"
alwaysApply: false
---

# Test Class Standards

## API version and `testFor`

Every test class is API **66.0 or higher**. Set `<apiVersion>` in the test class `-meta.xml` to at least `66.0`. Do not use the repo `sourceApiVersion` when it is lower. `testFor` does not compile below 66.0.

Every test class declares `testFor` on the **class** `@IsTest` annotation. It names the Apex classes this test is responsible for, so `RunRelevantTests` runs the test when any of them is deployed. Add `ApexTrigger:TriggerName` when the test covers a trigger. Do not put `testFor` on a test method.

List every class in the test's process, not only the one the test calls directly. A handler test that only inserts records still names the handler and its trigger.

```apex
@IsTest(testFor='ApexClass:InvoiceTriggerHandler,ApexClass:InvoiceService,ApexTrigger:InvoiceTrigger')
private class InvoiceTriggerHandlerTest {
```

```xml
<apiVersion>66.0</apiVersion>
```

## Test by layer

| Layer under test | Pattern | DML allowed? |
|------------------|---------|--------------|
| Domain class / value object | Plain Apex: build records in memory, call the method, assert | ❌ Not needed |
| Service / controller | Stub every repository and gateway with `Test.createStub` | ❌ No |
| Repository | `@TestSetup` with `Database.insert` | ✅ Yes, the repository is the SUT |
| Integration / end-to-end | `@TestSetup` with real data, through the trigger or entry point | ✅ Yes |

**Never use `Database.insert/update/delete`** outside `@TestSetup` blocks, repository tests, or integration tests.

Domain classes (see `ddd-architecture`) need no mocks at all. Put the most cases there: they are the fastest tests and the clearest specification of the business rules.

## Mocking with `System.StubProvider`

Unit tests for a service or controller replace repositories and gateways with stubs. Use the project's mock class if it has one (see `sf-shared-utilities`). Otherwise add one generic `StubProvider` to the shared test utilities, with this shape:

```apex
@IsTest
public class GenericMock implements System.StubProvider {
    public Map<String, Object> returns = new Map<String, Object>();
    public Map<String, Exception> throws = new Map<String, Exception>();
    public Map<String, Integer> callCount = new Map<String, Integer>();
    public Map<String, List<List<Object>>> callArgs = new Map<String, List<List<Object>>>();

    public Object handleMethodCall(Object stubbedObject, String methodName, Type returnType,
            List<Type> paramTypes, List<String> paramNames, List<Object> args) {
        callCount.put(methodName, (callCount.containsKey(methodName) ? callCount.get(methodName) : 0) + 1);
        if (!callArgs.containsKey(methodName)) {
            callArgs.put(methodName, new List<List<Object>>());
        }
        callArgs.get(methodName).add(args);
        if (throws.containsKey(methodName)) {
            throw throws.get(methodName);
        }
        return returns.get(methodName);
    }

    public Integer calls(String methodName) {
        return callCount.containsKey(methodName) ? callCount.get(methodName) : 0;
    }
}
```

```apex
@IsTest
static void issue_savesInvoiceOnce() {
    // Arrange: register return values by method name and inject the stub
    GenericMock mock = new GenericMock();
    mock.returns.put('getByIds', new Map<Id, Invoice__c>{ invoiceId => draftInvoice });
    mock.returns.put('updateRecords', new List<Database.SaveResult>());
    InvoiceRepository.instance = (InvoiceRepository) Test.createStub(InvoiceRepository.class, mock);

    // Act
    Test.startTest();
    InvoiceService.getInstance().issue(new Set<Id>{ invoiceId });
    Test.stopTest();

    // Assert on calls and arguments
    Assert.areEqual(1, mock.calls('updateRecords'), 'updateRecords should be called exactly once');
}
```

`Test.createStub` cannot stub static methods, private methods, or classes without an accessible constructor. This is why repositories and services are instance-based singletons.

## Repository singleton injection

Every `*Repository`, `*Gateway`, and `*Service` that tests need to replace has a `@TestVisible private static ClassName instance` field and a `getInstance()` method. Set the field in the test; no factory or constructor injection is needed:

```apex
InvoiceRepository.instance = (InvoiceRepository) Test.createStub(InvoiceRepository.class, mock);
```

Reset between tests if needed by setting it back to `null`.

## Synthetic Ids

When logic only needs a record Id, not a persisted record, use the project's Id generator (for example `fflib_IDGenerator.generate(Invoice__c.SObjectType)`). If there is none, add one to the shared test utilities: it builds a valid 18-character Id from `SObjectType.getDescribe().getKeyPrefix()` and a counter.

## Callouts and configuration

- Callouts: `Test.setMock(HttpCalloutMock.class, ...)` with a mock that asserts the request and returns a canned response. Cover the error status codes, not only 200
- Config: set every config value the code under test reads through the config reader's test seam before the act step. Do not rely on custom metadata records in the org, and do not hardcode the value in production code to avoid setting it here

## Test class checklist

```apex
@IsTest(testFor='ApexClass:InvoiceService,ApexClass:InvoiceRepository')
private class InvoiceServiceTest {

    @TestSetup
    static void setup() {
        // Only for integration tests that need real persisted data
    }

    @IsTest
    static void issue_draftInvoice_setsStatusIssued() {
        // Arrange: mocks, in-memory records, config values

        Test.startTest();
        // Act: call the code under test
        Test.stopTest();

        // Assert
        Assert.areEqual(expected, actual, 'Descriptive failure message');
    }
}
```

- `<apiVersion>66.0</apiVersion>` or higher in the test class meta file
- `@IsTest(testFor='ApexClass:...')` on every test class. `testFor` lists the relevant Apex classes, plus `ApexTrigger:` when a trigger is covered. Do not also pass `SeeAllData=false`; the compiler rejects that combination, and `false` is already the default
- Method names describe the scenario and outcome: `method_condition_expectedResult`
- `Test.startTest()` / `Test.stopTest()` wrap the action to isolate governor limits and run async code
- `Assert.areEqual(expected, actual, message)` and the other `Assert` methods, not `System.assertEquals`
- `System.runAs(testUser)` when testing sharing rules or permission-dependent behaviour
- Bulk tests use 200 records for trigger and batch logic
- Every test asserts behaviour. A test that only executes code for coverage is not a test
