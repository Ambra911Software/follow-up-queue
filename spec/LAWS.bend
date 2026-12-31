import Base
import ./laws/follow_up_queue.bend as Q

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Status Eligibility"
law submitted_eligible:
  {Q.status_eligible(Q.Submitted{}) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Status Eligibility"
law denied_eligible:
  {Q.status_eligible(Q.Denied{}) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Status Eligibility"
law paid_claims_excluded:
  for pt: Q.PayorType
  for s: Nat
  for lc: Maybe<&2, Nat>
  for dl: Nat
  for b: Nat
  for p: Nat
  for a: Nat
  for as_of: Nat
  {Q.should_include(Q.Claim{Q.Paid{}, pt, s, lc, dl, b, p, a}, as_of) == False{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Balance Calculation and Positive-Balance Eligibility"
law balance_subtracts_paid_and_adjusted:
  for billed: Nat
  for paid: Nat
  for adjusted: Nat
  {Q.balance(billed, paid, adjusted) == Nat.sub(billed, Nat.add(paid, adjusted)) : Nat}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Balance Calculation and Positive-Balance Eligibility"
law zero_or_overpaid_balance_excluded:
  for +billed: Nat
  for +paid: Nat
  for +adjusted: Nat
  for e: {Nat.is_le(billed, Nat.add(paid, adjusted)) == True{} : Bool}
  {Q.has_balance(billed, paid, adjusted) == False{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Balance Calculation and Positive-Balance Eligibility"
law every_positive_balance_included:
  for extra: Nat
  for +paid: Nat
  for +adjusted: Nat
  {Q.has_balance(Nat.add(Nat.add(paid, adjusted), 1n+extra), paid, adjusted) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Follow-Up Window by Payor Type"
law traditional_medicare_uses_14_days:
  {Q.follow_up_days(Q.Medicare{}) == 14n : Nat}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Follow-Up Window by Payor Type"
law commercial_uses_30_days:
  {Q.follow_up_days(Q.Commercial{}) == 30n : Nat}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Follow-Up Window by Payor Type"
law medicare_advantage_uses_30_days:
  {Q.follow_up_days(Q.MedicareAdvantage{}) == 30n : Nat}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Last Activity Date"
law last_activity_without_contact:
  for s: Nat
  {Q.last_activity(s, None{}) == s : Nat}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Last Activity Date"
law last_activity_ge_submitted:
  for +s: Nat
  for +c: Nat
  {Nat.is_ge(Q.last_activity(s, Some{c}), s) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Last Activity Date"
law last_activity_ge_contacted:
  for +s: Nat
  for +c: Nat
  {Nat.is_ge(Q.last_activity(s, Some{c}), c) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Last Activity Date"
law last_activity_is_submitted_or_contacted:
  for +s: Nat
  for +c: Nat
  {Bool.or(Nat.is_eq(Q.last_activity(s, Some{c}), s), Nat.is_eq(Q.last_activity(s, Some{c}), c)) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Follow-Up Due Date Boundary"
law due_on_exact_window_day:
  for +pt: Q.PayorType
  for +s: Nat
  for +lc: Maybe<&2, Nat>
  {Q.is_due(pt, s, lc, Nat.add(Q.last_activity(s, lc), Q.follow_up_days(pt))) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Follow-Up Due Date Boundary"
law due_after_window_day:
  for +pt: Q.PayorType
  for +s: Nat
  for +lc: Maybe<&2, Nat>
  for extra: Nat
  {Q.is_due(pt, s, lc, Nat.add(Nat.add(Q.last_activity(s, lc), Q.follow_up_days(pt)), extra)) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Follow-Up Due Date Boundary"
law not_due_before_window_day:
  for +pt: Q.PayorType
  for +s: Nat
  for +lc: Maybe<&2, Nat>
  for +as_of: Nat
  for e: {Nat.is_lt(as_of, Nat.add(Q.last_activity(s, lc), Q.follow_up_days(pt))) == True{} : Bool}
  {Q.is_due(pt, s, lc, as_of) == False{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Expired Claims and Days-Left Display"
law expired_claims_kept:
  for +status: Q.ClaimStatus
  for +pt: Q.PayorType
  for +s: Nat
  for +lc: Maybe<&2, Nat>
  for d1: Nat
  for d2: Nat
  for +b: Nat
  for +p: Nat
  for +a: Nat
  for +as_of: Nat
  {Q.should_include(Q.Claim{status, pt, s, lc, d1, b, p, a}, as_of) == Q.should_include(Q.Claim{status, pt, s, lc, d2, b, p, a}, as_of) : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Expired Claims and Days-Left Display"
law not_expired_on_deadline_day:
  for +d: Nat
  {Q.days_left(d, d) == Q.Days{0n} : Q.DaysLeft}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Expired Claims and Days-Left Display"
law expired_past_deadline:
  for +d: Nat
  for extra: Nat
  {Q.days_left(Nat.add(d, 1n+extra), d) == Q.Expired{} : Q.DaysLeft}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Expired Claims and Days-Left Display"
law days_left_before_deadline:
  for +as_of: Nat
  for +extra: Nat
  {Q.days_left(as_of, Nat.add(as_of, extra)) == Q.Days{extra} : Q.DaysLeft}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Queue Ordering and Assembly"
law sooner_deadline_comes_first:
  for +d1: Nat
  for extra: Nat
  for b1: Nat
  for b2: Nat
  {Q.row_comes_before(Q.QueueRow{d1, b1}, Q.QueueRow{Nat.add(d1, 1n+extra), b2}) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Queue Ordering and Assembly"
law later_deadline_comes_second:
  for +d1: Nat
  for extra: Nat
  for b1: Nat
  for b2: Nat
  {Q.row_comes_before(Q.QueueRow{Nat.add(d1, 1n+extra), b1}, Q.QueueRow{d1, b2}) == False{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Queue Ordering and Assembly"
law tie_deadline_larger_balance_first:
  for +d: Nat
  for +b2: Nat
  for extra: Nat
  {Q.row_comes_before(Q.QueueRow{d, Nat.add(b2, 1n+extra)}, Q.QueueRow{d, b2}) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Queue Ordering and Assembly"
law tie_deadline_smaller_balance_second:
  for +d: Nat
  for +b2: Nat
  for +extra: Nat
  {Q.row_comes_before(Q.QueueRow{d, b2}, Q.QueueRow{d, Nat.add(b2, 1n+extra)}) == False{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Queue Ordering and Assembly"
law sort_rows_is_sorted:
  for xs: List<&2, Q.QueueRow>
  {Q.is_sorted(Q.sort_rows(xs)) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Queue Ordering and Assembly"
law build_queue_is_sorted:
  for claims: List<&2, Q.Claim>
  for +as_of: Nat
  {Q.is_sorted(Q.build_queue(claims, as_of)) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Queue Ordering and Assembly"
law build_queue_includes_eligible:
  for +status: Q.ClaimStatus
  for +pt: Q.PayorType
  for +s: Nat
  for +lc: Maybe<&2, Nat>
  for +dl: Nat
  for +b: Nat
  for +p: Nat
  for +a: Nat
  for +as_of: Nat
  for e: {Q.should_include(Q.Claim{status, pt, s, lc, dl, b, p, a}, as_of) == True{} : Bool}
  {Q.build_queue([Q.Claim{status, pt, s, lc, dl, b, p, a}], as_of) == [Q.QueueRow{dl, Q.balance(b, p, a)}] : List<&2, Q.QueueRow>}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Queue Ordering and Assembly"
law build_queue_excludes_ineligible:
  for +c: Q.Claim
  for +as_of: Nat
  for e: {Q.should_include(c, as_of) == False{} : Bool}
  {Q.build_queue([c], as_of) == Nil{} : List<&2, Q.QueueRow>}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Laws"
law some_zero_or_overpaid_balance:
  exs billed: Nat
  exs paid: Nat
  exs adjusted: Nat
  {Nat.is_le(billed, Nat.add(paid, adjusted)) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Laws"
law some_not_due_before_window:
  exs pt: Q.PayorType
  exs s: Nat
  exs lc: Maybe<&2, Nat>
  exs as_of: Nat
  {Nat.is_lt(as_of, Nat.add(Q.last_activity(s, lc), Q.follow_up_days(pt))) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Laws"
law some_included_claim:
  exs c: Q.Claim
  exs as_of: Nat
  {Q.should_include(c, as_of) == True{} : Bool}

# docs/plans/2026-12-31-bill-142-follow-up-queue-design.md, "Laws"
law some_excluded_claim:
  exs c: Q.Claim
  exs as_of: Nat
  {Q.should_include(c, as_of) == False{} : Bool}
