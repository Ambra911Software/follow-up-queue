# BILL-142 Follow-Up Queue Bug-Fix Design

- Intent: [intent/2026-12-31-follow-up-queue-spec-bugs.md](../../intent/2026-12-31-follow-up-queue-spec-bugs.md)
- Source: `TICKET.md` (`BILL-142`), `PR.md`
- Date: 2026-12-31

## Root Cause Investigation (Phase 1 Evidence)

Baseline commands run in this worktree on commit `d288bba`:

- `npm run typecheck` (`tsc --noEmit`): passed (exit 0)
- `npm test` (`vitest run`): passed — 6/6 tests passing (including one test encoding the wrong behavior: `excludes claims past their filing deadline`)
- `npm start` (`tsx src/main.ts 2026-03-31`):

```text
Claim                      Patient                    Payor                      Balance                    Days left
C-1001                     Danny Dolphin              Aetna                      $1200.00                   15
C-1007                     Holly Heron                Blue Shield                $2500.00                   15
C-1003                     Penny Penguin              Cigna                      $200.00                    20
C-1006                     Gary Goose                 Aetna                      $720.00                    79
C-1002                     Terry Turtle               Medicare                   $840.00                    344
C-1009                     Molly Moose                Humana Medicare Advantage  $560.00                    346
```

Comparing all 11 sample claims in `src/claims.ts` (as of `2026-03-31`) against `TICKET.md` confirms exactly 7 root causes:

| # | Location | Current Code | Actual vs Expected (`2026-03-31`) | Root Cause |
|---|---|---|---|---|
| 1 | `src/followUpQueue.ts` (`_getBalanceCents`) | `billedCents - paidCents` | `C-1003` included with `$200.00` (expected excluded, `$0`) | Omits `adjustedCents` |
| 2 | `src/followUpQueue.ts` (`MIN_BALANCE_CENTS = 2500`) | `balanceCents >= MIN_BALANCE_CENTS` | `C-1008` (`$18.00`) dropped (expected included) | Unauthorized `$25` minimum balance floor |
| 3 | `src/followUpQueue.ts` (`_isDueForFollowUp`) | `claim.lastContactedOn ?? claim.submittedOn` | `C-1006` (resubmitted `2026-03-20`, contacted `2026-02-10`) included (expected excluded) | Prefers older `lastContactedOn` over newer `submittedOn` |
| 4 | `src/followUpQueue.ts` (`_isDueForFollowUp`) | `_getDaysBetween(...) > followUpDays` | `C-1004` (30 days since `2026-03-01`) dropped (expected included) | Strict `>` instead of inclusive `>=` |
| 5 | `src/followUpQueue.ts` (`_isDueForFollowUp`) | `claim.payor.name.includes("Medicare")` | `C-1009` (`medicare_advantage`, 19 days) included (expected excluded) | Name substring match instead of `claim.payor.type === "medicare"` |
| 6 | `src/followUpQueue.ts` (`getFollowUpQueue`, `formatQueue`) & `src/__tests__/followUpQueue.test.ts` | `.filter(({ daysUntilDeadline }) => daysUntilDeadline >= 0)` and `String(daysUntilDeadline)` | `C-1005` (`filingDeadline: 2026-03-15`) dropped (expected included as `EXPIRED`) | Drops expired claims and has no `EXPIRED` display; unit test asserts the wrong exclusion |
| 7 | `src/followUpQueue.ts` (`getFollowUpQueue`) | `a.balanceCents - b.balanceCents` | `C-1001` (`$1200`) before `C-1007` (`$2500`) on `2026-04-15` (expected `C-1007` first) | Ascending balance tie-breaker instead of descending |

Claims `C-1002` (traditional Medicare, 21 days -> included), `C-1010` (`paid` -> excluded), and `C-1011` (contacted 6 days ago -> excluded) match `TICKET.md`.

## Rule Classification

- **Pure rules (Bend laws in `spec/LAWS.bend`):** Status eligibility, balance calculation and positive-balance filter, follow-up window by payor type, last activity date selection, due-date boundary, expired-claim retention and days-left classification, and queue sort order / assembly.
- **Behavioral rules (FizzBee):** None. The follow-up queue is a pure batch computation with no concurrency, actors, retries, crashes, or state transitions over time. No `.fizz` spec is needed.
- **Neither (No laws):** Terminal table column headers, padding width (`padEnd(27)`), and currency string formatting (`$X.XX`).

## Status Eligibility

Only claims with status `submitted` or `denied` are eligible for the follow-up queue. Claims with status `paid` are always excluded regardless of dates or amounts.

- `src/followUpQueue.ts`: keep `status === "submitted" || status === "denied"`.

Law: `submitted_eligible`, `denied_eligible`, `paid_claims_excluded`

## Balance Calculation and Positive-Balance Eligibility

A claim's balance is the billed amount minus payments and adjustments (`billedCents - paidCents - adjustedCents`). Every claim with a strictly positive balance (`balanceCents > 0`) is eligible — there is no minimum balance floor. Zero and negative (overpaid) balances are excluded.

- `src/followUpQueue.ts`: change `_getBalanceCents` to `billedCents - paidCents - adjustedCents`, remove `MIN_BALANCE_CENTS`, and filter on `balanceCents > 0`.

Law: `balance_subtracts_paid_and_adjusted`, `zero_or_overpaid_balance_excluded`, `every_positive_balance_included`

## Follow-Up Window by Payor Type

Traditional Medicare (`payor.type === "medicare"`) uses a 14-day follow-up window. Commercial (`payor.type === "commercial"`) and Medicare Advantage (`payor.type === "medicare_advantage"`) use a 30-day follow-up window. Payor name substrings must not be used to classify Medicare.

- `src/followUpQueue.ts`: check `claim.payor.type === "medicare"`.

Law: `traditional_medicare_uses_14_days`, `commercial_uses_30_days`, `medicare_advantage_uses_30_days`

## Last Activity Date

The reference date for follow-up timing is the later of `submittedOn` and `lastContactedOn` (or `submittedOn` when `lastContactedOn` is `null`). Because `submittedOn` holds the most recent submission (including resubmissions), a resubmission newer than `lastContactedOn` resets the clock.

- `src/followUpQueue.ts`: pick the later of `claim.submittedOn` and `claim.lastContactedOn` when `lastContactedOn !== null` (ISO `YYYY-MM-DD` strings sort chronologically, or compare via `parseISO`/calendar day difference).

Law: `last_activity_without_contact`, `last_activity_ge_submitted`, `last_activity_ge_contacted`, `last_activity_is_submitted_or_contacted`

## Follow-Up Due Date Boundary

A claim is due for follow-up when at least 30 days (or 14 days for traditional Medicare) have elapsed since its last activity date. A claim is due on the 30th (or 14th) day itself, and not due on any earlier day.

- `src/followUpQueue.ts`: change `>` to `>=` in `_isDueForFollowUp`.

Law: `due_on_exact_window_day`, `due_after_window_day`, `not_due_before_window_day`

## Expired Claims and Days-Left Display

Claims past their filing deadline stay on the queue for supervisor review; inclusion does not depend on `filingDeadline`. On the deadline day itself (`asOf === filingDeadline`), the claim is not expired and shows `0` days left. Before the deadline, it shows the positive number of days remaining. Past the deadline (`asOf > filingDeadline`), it shows `EXPIRED`.

- `src/followUpQueue.ts`: remove the `.filter(({ daysUntilDeadline }) => daysUntilDeadline >= 0)` line, and render `"EXPIRED"` in `formatQueue` when `daysUntilDeadline < 0`.

Law: `expired_claims_kept`, `not_expired_on_deadline_day`, `expired_past_deadline`, `days_left_before_deadline`

## Queue Ordering and Assembly

Rows are sorted by `filingDeadline` soonest first (smallest `daysUntilDeadline` first, so expired claims naturally appear at the top). When filing deadlines match, the row with the largest balance comes first.

- `src/followUpQueue.ts`: change the tie-breaker in `.sort(...)` from `a.balanceCents - b.balanceCents` to `b.balanceCents - a.balanceCents`.

Law: `sooner_deadline_comes_first`, `later_deadline_comes_second`, `tie_deadline_larger_balance_first`, `tie_deadline_smaller_balance_second`, `sort_rows_is_sorted`, `build_queue_is_sorted`, `build_queue_includes_eligible`, `build_queue_excludes_ineligible`

## Formatting and Open Questions Resolution

Addressing the open questions from the intent document while preserving strict bug-fix scope:

1. **Representation of `EXPIRED`:** Keep `QueueRow.daysUntilDeadline: number` (negative integers represent days past deadline, `0` is deadline day). `formatQueue` renders `"EXPIRED"` whenever `daysUntilDeadline < 0` and `String(daysUntilDeadline)` otherwise.
2. **Full ties (equal deadline and balance):** Keep JavaScript's stable `Array.prototype.sort` behavior unchanged; no secondary tie-breaker key is added.
3. **Table padding and currency formatting:** Keep `padEnd(27)` and `` `$${(balanceCents / 100).toFixed(2)}` `` unchanged to stay strictly within `TICKET.md` bug-fix scope.
4. **Negative balances (`paid + adjusted > billed`):** Excluded by `balanceCents > 0`; no additional clamping or error behavior is introduced.

## Laws

The pure model, laws, and proofs live under `spec/`:

- Model: [spec/laws/follow_up_queue.bend](../../spec/laws/follow_up_queue.bend)
- Laws: [spec/LAWS.bend](../../spec/LAWS.bend)
- Proofs: [spec/PROOF.bend](../../spec/PROOF.bend)

Premise witness laws (`exs`) in `spec/LAWS.bend` confirm every conditional law's premise is satisfiable by a realistic input:

- `some_zero_or_overpaid_balance`: `(5n, 3n, 2n)`
- `some_not_due_before_window`: `(Commercial{}, 10n, None{}, 20n)`
- `some_included_claim`: `(Claim{Submitted{}, Medicare{}, 10n, None{}, 5n, 100n, 0n, 0n}, 24n)`
- `some_excluded_claim`: `(Claim{Paid{}, Medicare{}, 10n, None{}, 50n, 100n, 100n, 0n}, 40n)`

No `.fizz` specs exist because this change contains no behavioral rules.
