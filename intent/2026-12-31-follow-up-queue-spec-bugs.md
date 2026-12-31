# Fix follow-up queue bugs so BILL-142's outcome is explicitly met

- Author: Nathan Standiford
- Captured: 2026-12-31
- Status: agreed
- Source: TICKET.md (BILL-142), PR.md

## Problem

`BILL-142` was already implemented (with `PR.md` stating *"All requirements are implemented. All tests pass and the typecheck is clean."*), but the outcome in `TICKET.md` was not met.

Billers track unpaid claims in a spreadsheet and miss some, and `TICKET.md` establishes a core trust requirement: *"Billers must be able to trust that a claim missing from this list does not need a call."* Because the existing implementation diverges from the explicit requirements in `TICKET.md`, the queue cannot be trusted:

- Claims with adjustments that reduce the balance to zero can still appear, while claims with small positive balances are silently dropped.
- Follow-up timing misses claims on the 30th (or 14th) day itself, ignores resubmissions that occurred after an earlier contact, and applies the 14-day Medicare window to Medicare Advantage instead of only traditional Medicare.
- Claims past their filing deadline are omitted instead of kept on the list as `EXPIRED` for supervisor review.
- Claims with matching filing deadlines are ordered with the smallest balance first instead of the largest balance first.

## Proposed Outcome

The already-implemented follow-up queue explicitly meets every requirement in `TICKET.md` (`BILL-142`), restoring biller trust that any claim missing from the list does not need a call:

1. Includes claims with status `submitted` or `denied` that still have any positive balance (`billed - payments - adjustments > 0`), with every positive balance included (no minimum balance floor).
2. Flags a claim as needing follow-up once 30 days have passed since it was submitted or since the payor was last contacted, whichever is later — or 14 days for traditional Medicare only (not Medicare Advantage). A claim is due on the 30th (or 14th) day itself.
3. Keeps claims past their filing deadline on the list and shows `EXPIRED` instead of the days left so a supervisor can review them. A claim is not expired on the deadline day itself.
4. Sorts by filing deadline, soonest first; when deadlines match, puts the largest balance first.
5. Shows the claim ID, patient, payor, balance in dollars, and days until the filing deadline (or `EXPIRED`).

Observable signal that it is done: every explicit requirement in `TICKET.md` is met and verified against the queue behavior and tests, with no remaining spec mismatches.

## Affected Users and Systems

- **Billers:** Rely on the follow-up queue for the single list of every claim that needs a call today, and must be able to trust that any claim omitted does not need a call.
- **Supervisors:** Rely on expired claims remaining on the list marked `EXPIRED` so they can review them.
- **Must stay unaffected:** Existing behavior of the follow-up queue that already satisfies `TICKET.md` (e.g., excluding `paid` claims, excluding recently contacted claims, and displaying the five required fields).

## Constraints

- **Bug-fix scope only:** We are not building new features; we are only finding and fixing bugs where `TICKET.md` (`BILL-142`) is not explicitly met.
- **Existing implementation:** Work starts from the already-implemented codebase and tests, correcting the gaps where the spec outcome was not met rather than expanding scope.

## Open Questions

Design decisions left for the design stage:

- How `EXPIRED` status is represented between the queue data structure and the plain-text table formatter.
- How ties should be ordered when both filing deadline and balance match.
- Whether formatting details not explicitly specified in `TICKET.md` (such as column padding for long names or thousands separators in dollar amounts) should remain unchanged to preserve bug-fix scope.
- How edge-case inputs not explicitly specified in `TICKET.md` (such as negative balances where payments and adjustments exceed the billed amount) should be handled beyond ensuring only positive balances are included.
