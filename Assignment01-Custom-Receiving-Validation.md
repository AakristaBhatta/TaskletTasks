# Assignment 01 – Custom Receiving Validation

**Scenario:** A warehouse must stop employees from receiving items into bins that are blocked or have an incompatible warehouse class.

**Objects created (ID range 90000–90149):**

| ID | Object | Role |
|---|---|---|
| 90004 | `My MOB Receive Bin Check` | Event subscriber – runs during Mobile WMS receive posting |
| 90005 | `My Bin Validation Mgt` | Business rules – checks bin and item |
| 90006 | `My Bin Validation Tests` | Automated tests for the rules |

---

## Task 1 – Understand the Tasklet Receiving Process

**Title:** Understand How Mobile WMS Receives Goods

**Functional Requirement**
A warehouse worker scans a warehouse receipt on a mobile device, scans the item, scans the bin, enters a quantity, and posts. Each post can contain several *registrations* (one per scan or quantity). A partial receipt is simply a line that gets fewer registered quantity than the line total across more than one post or registration.

**Technical Guidance (AL)**
- Receiving is handled by codeunit `MOB WMS Receive` (Tasklet Mobile WMS).
- Each scan produces a `MOB WMS Registration` record. It holds the scanned `Bin Code`, `Location Code`, and the quantity.
- Posting walks through the registrations and converts them into warehouse receipt posting.
- **Learning point:** Find the place where the bin is actually used, then put your check there, not in the UI.

---

## Task 2 – Identify the Right Integration Event

**Title:** Pick the Event That Fires Per Registration During Receive Posting

**Functional Requirement**
The bin must be checked for *every* registration that goes into a receipt line, so partial receipts are covered too.

**Technical Guidance (AL)**
- Chosen event: `OnPostReceiveOrder_OnHandleRegistrationForWarehouseReceiptLine` on codeunit `MOB WMS Receive`.
- Parameters: `_Registration` (scanned bin and qty), `_WhseReceiptLine` (location and item), `_NewReservationEntry`.
- Other events considered:
  - `OnPostReceiveOrder_OnBeforePostWarehouseReceipt` – fires once per receipt, so it can't see each registration's bin. Rejected.
  - `OnGetReceiveOrderLines_*` – fires when the list is *shown*, not when goods are received. Rejected.
- **Learning point:** Integration events are usually named `On<Action>_On<Timing>`. The `ForWarehouseReceiptLine` suffix tells you it is per-line.

---

## Task 3 – Subscribe to the Event

**Title:** Subscribe to Receive Registration Event in Codeunit 90004

**Functional Requirement**
Every time a registration is posted for a warehouse receipt line, the system runs the bin validation. If validation fails, the post stops and the mobile user sees the error.

**Technical Guidance (AL)**
- File: `Source/Codeunit/Cod90004.MyMOBReceiveBinCheck.al`
- `[EventSubscriber(ObjectType::Codeunit, Codeunit::"MOB WMS Receive", '<event name>', '', true, true)]`
- The subscriber only calls `BinValidationMgt.ValidateBinForReceipt(Location, Bin, Item)`. Keeping logic out of the subscriber makes it easier to test.
- **Learning point:** Subscribers should be thin. Put rules in a separate codeunit.

---

## Task 4 – Validate the Item and Bin Combination

**Title:** Reject Blocked Bins and Mismatched Warehouse Classes

**Functional Requirement**
Before goods are received into a bin, the system checks three rules in order:
1. The bin exists at the location.
2. The bin is not blocked for inbound movement (`Inbound` or `All`).
3. The item's warehouse class matches the bin's warehouse class.

A blank bin is skipped here, since standard rules decide whether a bin is required.

**Technical Guidance (AL)**
- File: `Source/Codeunit/Cod90005.MyBinValidationMgt.al`
- `Bin.Get(LocationCode, BinCode)` for existence.
- `Bin."Block Movement"` option: ` `, `Inbound`, `Outbound`, `All`. Block when `Inbound` or `All`.
- `Item."Warehouse Class Code"` must equal `Bin."Warehouse Class Code"`.
- **Design choice to confirm:** Exact match is required, so a bin with a blank class rejects an item that has a class. This matches the "incompatible class" wording. Relax it if the business allows blank bins for any item.
- **Learning point:** Keep each rule's error message specific, so the warehouse worker knows what to fix.

---

## Task 5 – Return Meaningful Errors to the Mobile User

**Title:** Show Clear Bin Errors on the Mobile Device

**Functional Requirement**
The mobile user must see a message that says what is wrong and what to do next, for example *"Bin X is blocked for inbound movement. Use a different bin."*

**Technical Guidance (AL)**
- All messages are labels with placeholders (`%1`, `%2`) and `Comment` tags, so they can be translated.
- `Error(Label, args)` aborts the call. Mobile WMS returns the message to the device.
- **Transaction handling:** Because the error happens inside the posting call, nothing is partly saved. Confirm in the sandbox that the device shows the text and that no receipt lines were changed.

---

## Task 6 – Test Full Receipts, Partial Receipts and Invalid Bins

**Title:** Write Automated Tests for Bin Rules Including Partial Receipts

**Functional Requirement**
Tests must prove that valid bins pass, and blocked, unknown, and mismatched bins fail with the right message. A partial receipt where the second registration uses a blocked bin must fail.

**Technical Guidance (AL)**
- File: `Source/Codeunit/Cod90006.MyBinValidationTests.al` (`Subtype = Test`).
- Test cases:
  - `ValidBinWithMatchingClass_NoError`
  - `BlankBin_NoError`
  - `UnknownBin_ErrorShown`
  - `BlockedBin_ErrorShown`
  - `WarehouseClassMismatch_ErrorShown`
  - `PartialReceipt_SecondRegistrationInvalidBin_ErrorShown`
- `asserterror` expects the next call to fail. `GetLastErrorText()` is then checked for the expected text.
- No `Library Assert` is used, because the app does not depend on the Test Libraries. Add that dependency if you prefer it.
- **Not covered by these tests:** The event subscriber itself and the full mobile post flow. Test those in the sandbox with a real warehouse receipt.

---

## Task 7 – Test in the Sandbox (Manual)

**Title:** Verify End-to-End on a Mobile Device

**Steps**
1. Create a bin with `Block Movement = All` at the location used by a warehouse receipt.
2. Scan the receipt on the mobile device, pick the blocked bin, and post. Expect the error message and no posted receipt.
3. Post a partial quantity to a valid bin, then post the remainder to a blocked bin. Expect the second post to fail, and the first to remain posted.
4. Scan a bin with a different warehouse class. Expect a class mismatch error.

---

## Interview Topics Covered

- **Event subscribers:** `[EventSubscriber]` binding to a Tasklet integration event, `IsHandled`-free validation.
- **Warehouse receipt:** registrations per line, partial receipts.
- **Bin content:** `Block Movement`, `Warehouse Class Code`.
- **Validation:** ordered rules with specific errors.
- **Transaction handling:** an error during posting rolls back the post.
