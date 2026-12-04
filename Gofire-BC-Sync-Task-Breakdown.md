# Gofire BC Sync – Task Breakdown

Source: Gofire BC sync meeting, 26 Oct 2026 (Aakrista Bhatta, Manoj Kumar, Nischal Rimal, Sudeksha Singh)
Owner: Aakrista Bhatta (dev) · Nischal Rimal (QA) · Manoj Kumar (functional)

## Background
Recurring-billing (Subscription Billing) sales invoices are created by the batch job but many are not posted because of posting errors (e.g. "General Product Posting Group must have a value"). Blank-numbered junk invoices also exist. Scope is to make unposted subscription invoices visible, notify finance, and clean up junk data.

## Jira tickets

| Key | Link | Scope (per meeting) |
|---|---|---|
| GBA-477 | [GBA-477](JIRA_BASE_URL/browse/GBA-477) | Recurring billing run / zero-total invoice and unposted invoices – queue + notification |
| GBA-473 | [GBA-473](JIRA_BASE_URL/browse/GBA-473) | Discussed alongside 477 – one of the queue / notification items |
| GBA-550 | [GBA-550](JIRA_BASE_URL/browse/GBA-550) | Unposted billing blocking invoices in acceptance environment – notification |

> Replace `JIRA_BASE_URL` with the Jira site URL. Exact mapping of 473/477/550 to the sub-tasks below is to be confirmed with Manoj (transcript is unclear).

## Task breakdown

### 1. Unposted subscription invoice queue (Cue) – GBA-473 / GBA-477
- [ ] 1.1 Define filter: Sales Header, Document Type = Invoice, not posted, with sales lines flagged Recurring Billing = Yes
- [ ] 1.2 Create cue table/field and cue group with count of unposted subscription invoices
- [ ] 1.3 Drill-down to the filtered sales invoice list
- [ ] 1.4 Add cue to role centers: Subscription Billing, Sales Order Processor, Accounts Receivable, Accountant, Astral (confirm role center name)
- [ ] 1.5 Dev test in sandbox

### 2. Email notification for stale unposted invoices – GBA-550 / GBA-477
- [ ] 2.1 Create setup table and page: enable flag, recipients / finance user group, age threshold (default > 1 day)
- [ ] 2.2 Create codeunit to find unposted subscription invoices past threshold (Recurring Billing = Yes)
- [ ] 2.3 Send summary email: "Subscription invoices not posted – please review and resolve"
- [ ] 2.4 Schedule via Job Queue Entry (daily); avoid duplicate/spam emails
- [ ] 2.5 Dev test in sandbox

### 3. One-time cleanup of blank-numbered invoices – ticket TBC
- [ ] 3.1 Build one-time batch to delete unposted sales invoices with blank invoice number
- [ ] 3.2 Add dry-run count and confirmation before delete
- [ ] 3.3 Run in acceptance environment and confirm with Manoj

### 4. Handover, QA and environment follow-ups
- [ ] 4.1 Review the ~10 sprint-plan BC items (DSM sheet) with Manoj; confirm which need development; do small ones directly
- [ ] 4.2 Complete functional-to-technical handover for all items (recording available for Nischal)
- [ ] 4.3 Nischal: test and close the ~5 previously developed items already in UAT
- [ ] 4.4 Add QA tasks for the above to the sprint in Jira
- [ ] 4.5 Product data cleanup: Sujan provides findings, Scott corrects UAT, then upload to QA (**do not sync QA until UAT is corrected**)
- [ ] 4.6 Discount document: finalized by Manoj and Sharon; circulate to customer after the internal meeting

## Open questions
- Confirm Jira mapping of GBA-473 / 477 / 550 to tasks 1–3 and the ticket for task 3.
- Which role center is "Astral"?
- Who receives the notification, and what is the age threshold?
