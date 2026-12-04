# Technical Prompt – Unposted Subscription Invoice Handling (Gofire BC)

Tickets: GBA-473, GBA-477, GBA-550 (see [Gofire-BC-Sync-Task-Breakdown.md](Gofire-BC-Sync-Task-Breakdown.md))

> Note: this repo (`app.json`, ID range 90000–90149) is the Tasklet Mobile WMS extension. Confirm with the team whether this work belongs in the Gofire BC app instead. Use that app's own `app.json` for ID range, prefix, publisher and target version.

---

## Prompt

You are an experienced Microsoft Dynamics 365 Business Central AL developer. Implement the following in a **per-tenant extension** (target the `application` and `runtime` in the app's `app.json`; BC 27 / runtime 16 if built in this repo). Follow the existing code's naming, object-ID range, prefix, comment density and file layout (`Source/<ObjectType>/<TypeAbbrev><ID>.<Name>.al`). Use no `with` statements, no hardcoded text (use `Label`s), and `Caption`/`ToolTip` on every field and action.

### Business context
Subscription Billing (recurring billing) creates sales invoices through a scheduled Job Queue (create recurring sales invoices, then batch post sales invoices). Many of these invoices stay unposted because posting fails (for example "General Product Posting Group must have a value"), and there are junk sales invoices with a blank "No.". Finance has no visibility of these, so we need: (A) a role-center queue, (B) an email notification, (C) a one-time cleanup.

Do **not** attempt to predict posting errors before a posting preview. The queue simply counts all unposted subscription invoices.

### Definition of "unposted subscription invoice"
`Sales Header` where `Document Type = Invoice` and at least one `Sales Line` of that header has the Subscription Billing recurring flag set (find the real field on `Sales Line` in the installed Subscription Billing / Recurring Billing app, i.e. the boolean that marks the line as recurring billing; do not assume its name; inspect the symbols first). If a header-level flag exists, use it instead. Implement this once in a shared helper codeunit (`Get Unposted Subscr. Invoices`) returning a filtered `Sales Header` record set / count, and reuse it for A and B. Exclude headers with a blank "No." from the count (they are handled by C).

### A. Cue (GBA-473 / GBA-477)
1. Add a cue table (or extend an existing cue table if the role-center already has one) with a FlowField-less `Integer` field `Unposted Subscr. Invoices` calculated in `OnOpenPage` through the helper (a Cue cannot filter on "has a line with flag" through a simple CalcFormula, so compute and assign the value).
2. Add a cue group on a new `CardPart` and a page extension for each role center:
   - Subscription Billing
   - Sales Order Processor
   - Accounts Receivable
   - Accountant
   - "Astral" role center (**confirm the exact role center / profile name before building; leave it out and flag it if it cannot be identified**)
3. Clicking the cue opens the Sales Invoices list filtered to the same set. Use a dedicated list page or a filter applied via `SetView`/`SetRecFilter` so the drill-down count matches the cue.
4. Style: `Unfavorable` when count > 0, `Favorable` otherwise.

### B. Email notification (GBA-550 / GBA-477)
Use BC's native email (Email module), **not** Power Automate.
1. Setup table `Subscr. Invoice Notif. Setup` (single record, PK blank) and card page with:
   - `Enabled` (Boolean)
   - `Recipient Mode` (enum: Email list / User group), `Recipient Emails` (Text) or `User Group Code`
   - `Min. Age (Days)` (Integer, default 1): notify when an unposted subscription invoice's `Posting Date` (or creation date if the posting date is blank) is more than this many days old
   - `Last Notification Date Time` (DateTime, read-only)
2. Codeunit `Notify Unposted Subscr. Invoices` (`OnRun`): exit if not enabled; collect headers via the helper filtered by age; if none, exit; build **one summary email** (subject: "Subscription invoices not posted - please review and resolve"; body: count plus a table of Invoice No. (document number), Customer, Posting Date, Amount, and last posting error if retrievable through `Error Message`/`Job Queue Log Entry`); send via `Email Message` and `Email` codeunits using the default account. Handle send failure with a logged error without stopping the job queue.
3. Throttling: send at most once per day; skip if `Last Notification Date Time` is today. Update it after a successful send.
4. Provide a `Job Queue Entry` for this codeunit (daily). Add an install/upgrade codeunit that creates the setup record and the job queue entry (Recurring, daily, not auto-started if the setup is disabled).
5. Permissions: create a permission set covering the new tables, pages and codeunits and add it to the relevant roles.

### C. One-time cleanup (ticket TBC)
1. Report/codeunit `Delete Blank Sales Invoices` that finds `Sales Header` where `Document Type = Invoice`, `No. = ''`, not posted, and deletes them with their lines.
2. `Dry Run` option (default true) that only reports the count; real deletion requires a confirmation dialog stating the count.
3. Run it manually from a page action or Request Page. It is a one-time utility, so do not schedule it. Log the deleted count in the message shown to the user.
4. Guard: never delete headers that have a non-blank "No.", and never run if the helper reports unposted invoices with a blank "No." tied to open posting errors (fail safe).

### Quality requirements
- Run the AL analyzers (CodeCop, UICop, PerTenantExtensionCop) and fix warnings.
- Use `SetLoadFields`, filters and `FindSet` correctly; avoid loops over the whole `Sales Header` table when a filter works.
- Add unit tests (AL test codeunits) for the helper: invoice with recurring line counted, invoice without recurring line excluded, blank-number invoice excluded, age filter boundary.
- Do not modify base objects; use extensions and events only.

### Deliverables
1. AL source for all objects above, in the existing folder structure.
2. A short summary table of object IDs and names.
3. Manual test steps for QA (Nischal): create an unposted recurring invoice and check the cue and drill-down; age it past the threshold and run the job queue entry to receive the email; run the cleanup dry run, then the real run, in the acceptance environment.
4. List of assumptions or items needing confirmation (Astral role center, recipients, the threshold, the exact recurring flag field).

### Out of scope
- Predicting or previewing posting errors before posting.
- Fixing the underlying posting group / setup errors (flag these to Manoj separately).
- Product data sync between UAT and QA.
