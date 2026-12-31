import Base
import ./laws/follow_up_queue.bend as Q
import ./LAWS.bend as Laws

# ---- Discriminators for contradictions ----

def bool_disc_t(b: Bool) -> Type:
  match b:
    case True{}:
      Unit
    case False{}:
      Empty

def cmp_disc_lt(c: Cmp) -> Type:
  match c:
    case LT{}:
      Unit
    case EQ{}:
      Empty
    case GT{}:
      Empty

def cmp_disc_eq(c: Cmp) -> Type:
  match c:
    case EQ{}:
      Unit
    case LT{}:
      Empty
    case GT{}:
      Empty

def cmp_disc_gt(c: Cmp) -> Type:
  match c:
    case GT{}:
      Unit
    case EQ{}:
      Empty
    case LT{}:
      Empty

def empty_elim(-A: Type, x: Empty) -> A:
  match x:

def absurd(-A: Type, e: {True{} == False{} : Bool}) -> A:
  empty_elim(A, (%e : bool_disc_t(_); Unit{}))

def absurd_lt(-A: Type, e: {LT{} == GT{} : Cmp}) -> A:
  empty_elim(A, (%e : cmp_disc_lt(_); Unit{}))

def absurd_eq_gt(-A: Type, e: {EQ{} == GT{} : Cmp}) -> A:
  empty_elim(A, (%e : cmp_disc_eq(_); Unit{}))

def absurd_lt_eq(-A: Type, e: {LT{} == EQ{} : Cmp}) -> A:
  empty_elim(A, (%e : cmp_disc_lt(_); Unit{}))

def absurd_gt_eq(-A: Type, e: {GT{} == EQ{} : Cmp}) -> A:
  empty_elim(A, (%e : cmp_disc_gt(_); Unit{}))

# ---- Generic Bool / Nat helpers ----

def bool_and_split(a: Bool, b: Bool, e: {Bool.and(a, b) == True{} : Bool}) -> {a == True{} : Bool} & {b == True{} : Bool}:
  match a:
    case True{}:
      ({==}, e)
    case False{}:
      absurd({False{} == True{} : Bool} & {b == True{} : Bool}, Equal.sym(Bool, False{}, True{}, e))

def nat_add_zero(a: Nat) -> {Nat.add(a, 0n) == a : Nat}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      %nat_add_zero(p) : {1n+Nat.add(p, 0n) == 1n+_ : Nat}
      {==}

def nat_sub_zero_r(a: Nat) -> {Nat.sub(a, 0n) == a : Nat}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      {==}

def nat_sub_add_cancel_l(a: Nat, b: Nat) -> {Nat.sub(Nat.add(a, b), a) == b : Nat}:
  match a:
    case 0n:
      nat_sub_zero_r(b)
    case 1n+p:
      nat_sub_add_cancel_l(p, b)

def nat_cmp_refl(a: Nat) -> {Nat.cmp(a, a) == EQ{} : Cmp}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      nat_cmp_refl(p)

def nat_eq_refl(a: Nat) -> {Nat.is_eq(a, a) == True{} : Bool}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      nat_eq_refl(p)

def nat_cmp_add_succ_r(a: Nat, b: Nat) -> {Nat.cmp(a, Nat.add(a, 1n+b)) == LT{} : Cmp}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      nat_cmp_add_succ_r(p, b)

def nat_cmp_add_succ_l(a: Nat, b: Nat) -> {Nat.cmp(Nat.add(a, 1n+b), a) == GT{} : Cmp}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      nat_cmp_add_succ_l(p, b)

def nat_is_lt_add_succ_r(+a: Nat, +b: Nat) -> {Nat.is_lt(a, Nat.add(a, 1n+b)) == True{} : Bool}:
  %Equal.sym(Cmp, Nat.cmp(a, Nat.add(a, 1n+b)), LT{}, nat_cmp_add_succ_r(a, b)) : {Cmp.is_lt(_) == True{} : Bool}
  {==}

def nat_sub_zero_of_le(a: Nat, b: Nat, e: {Nat.is_le(a, b) == True{} : Bool}) -> {Nat.sub(a, b) == 0n : Nat}:
  match a b:
    case 0n _:
      {==}
    case 1n+ap 0n:
      absurd({Nat.sub(1n+ap, 0n) == 0n : Nat}, Equal.sym(Bool, False{}, True{}, e))
    case 1n+ap 1n+bp:
      nat_sub_zero_of_le(ap, bp, e)

def nat_is_ge_add_r(a: Nat, b: Nat) -> {Nat.is_ge(Nat.add(a, b), a) == True{} : Bool}:
  match a:
    case 0n:
      match b:
        case 0n:
          {==}
        case 1n+bp:
          {==}
    case 1n+p:
      nat_is_ge_add_r(p, b)

def nat_is_ge_false_of_lt(a: Nat, b: Nat, e: {Nat.is_lt(a, b) == True{} : Bool}) -> {Nat.is_ge(a, b) == False{} : Bool}:
  match a b:
    case 0n 0n:
      absurd({Nat.is_ge(0n, 0n) == False{} : Bool}, Equal.sym(Bool, False{}, True{}, e))
    case 0n 1n+bp:
      {==}
    case 1n+ap 0n:
      absurd({Nat.is_ge(1n+ap, 0n) == False{} : Bool}, Equal.sym(Bool, False{}, True{}, e))
    case 1n+ap 1n+bp:
      nat_is_ge_false_of_lt(ap, bp, e)

def nat_max_eq_or(+a: Nat, +b: Nat) -> {Bool.or(Nat.is_eq(Nat.max(a, b), a), Nat.is_eq(Nat.max(a, b), b)) == True{} : Bool}:
  match a b:
    case 0n 0n:
      {==}
    case 0n 1n+bp:
      %Equal.sym(Bool, Nat.is_eq(bp, bp), True{}, nat_eq_refl(bp)) : {Bool.or(False{}, _) == True{} : Bool}
      {==}
    case 1n+ap 0n:
      %Equal.sym(Bool, Nat.is_eq(ap, ap), True{}, nat_eq_refl(ap)) : {Bool.or(_, False{}) == True{} : Bool}
      {==}
    case 1n+ap 1n+bp:
      nat_max_eq_or(ap, bp)

def nat_cmp_lt_of_gt(a: Nat, b: Nat, e: {Nat.cmp(a, b) == GT{} : Cmp}) -> {Nat.cmp(b, a) == LT{} : Cmp}:
  match a b:
    case 0n 0n:
      absurd_eq_gt({Nat.cmp(0n, 0n) == LT{} : Cmp}, e)
    case 0n 1n+bp:
      absurd_lt({Nat.cmp(1n+bp, 0n) == LT{} : Cmp}, e)
    case 1n+ap 0n:
      {==}
    case 1n+ap 1n+bp:
      nat_cmp_lt_of_gt(ap, bp, e)

def nat_cmp_eq_sym(a: Nat, b: Nat, e: {Nat.cmp(a, b) == EQ{} : Cmp}) -> {Nat.cmp(b, a) == EQ{} : Cmp}:
  match a b:
    case 0n 0n:
      {==}
    case 0n 1n+bp:
      absurd_lt_eq({Nat.cmp(1n+bp, 0n) == EQ{} : Cmp}, e)
    case 1n+ap 0n:
      absurd_gt_eq({Nat.cmp(0n, 1n+ap) == EQ{} : Cmp}, e)
    case 1n+ap 1n+bp:
      nat_cmp_eq_sym(ap, bp, e)

def nat_ge_total(a: Nat, b: Nat, e: {Nat.is_ge(a, b) == False{} : Bool}) -> {Nat.is_ge(b, a) == True{} : Bool}:
  match a b:
    case 0n 0n:
      absurd({Nat.is_ge(0n, 0n) == True{} : Bool}, e)
    case 0n 1n+bp:
      {==}
    case 1n+ap 0n:
      absurd({Nat.is_ge(0n, 1n+ap) == True{} : Bool}, e)
    case 1n+ap 1n+bp:
      nat_ge_total(ap, bp, e)

# ---- Row ordering & insertion sort helpers ----

def rcb_total_go(c: Cmp, +d1: Nat, b1: Nat, +d2: Nat, b2: Nat, ce: {Nat.cmp(d1, d2) == c : Cmp}, e: {Q.row_comes_before.go(c, b1, b2) == False{} : Bool}) -> {Q.row_comes_before.go(Nat.cmp(d2, d1), b2, b1) == True{} : Bool}:
  match c:
    case LT{}:
      absurd({Q.row_comes_before.go(Nat.cmp(d2, d1), b2, b1) == True{} : Bool}, e)
    case GT{}:
      %Equal.sym(Cmp, Nat.cmp(d2, d1), LT{}, nat_cmp_lt_of_gt(d1, d2, ce)) : {Q.row_comes_before.go(_, b2, b1) == True{} : Bool}
      {==}
    case EQ{}:
      %Equal.sym(Cmp, Nat.cmp(d2, d1), EQ{}, nat_cmp_eq_sym(d1, d2, ce)) : {Q.row_comes_before.go(_, b2, b1) == True{} : Bool}
      nat_ge_total(b1, b2, e)

def rcb_total(a: Q.QueueRow, b: Q.QueueRow, e: {Q.row_comes_before(a, b) == False{} : Bool}) -> {Q.row_comes_before(b, a) == True{} : Bool}:
  match a b:
    case Q.QueueRow{+d1, b1} Q.QueueRow{+d2, b2}:
      rcb_total_go(Nat.cmp(d1, d2), d1, b1, d2, b2, {==}, e)

def pick_insert_sorted_with(
  le: Bool,
  +prev: Q.QueueRow,
  +x: Q.QueueRow,
  +h: Q.QueueRow,
  +t: List<&2, Q.QueueRow>,
  px: {Q.row_comes_before(prev, x) == True{} : Bool},
  ph: {Q.row_comes_before(prev, h) == True{} : Bool},
  le_eq: {Q.row_comes_before(x, h) == le : Bool},
  st: {Q.is_sorted_with(t, h) == True{} : Bool},
  ih: {Q.row_comes_before(h, x) == True{} : Bool} -> {Q.is_sorted_with(t, h) == True{} : Bool} -> {Q.is_sorted_with(Q.insert_row(x, t), h) == True{} : Bool},
) -> {Q.is_sorted_with(Q.pick_insert(le, x, h, t, Q.insert_row(x, t)), prev) == True{} : Bool}:
  match le:
    case True{}:
      %Equal.sym(Bool, Q.row_comes_before(prev, x), True{}, px) : {Bool.and(_, Bool.and(Q.row_comes_before(x, h), Q.is_sorted_with(t, h))) == True{} : Bool}
      %Equal.sym(Bool, Q.row_comes_before(x, h), True{}, le_eq) : {Bool.and(_, Q.is_sorted_with(t, h)) == True{} : Bool}
      st
    case False{}:
      %Equal.sym(Bool, Q.row_comes_before(prev, h), True{}, ph) : {Bool.and(_, Q.is_sorted_with(Q.insert_row(x, t), h)) == True{} : Bool}
      ih(rcb_total(x, h, le_eq), st)

def insert_row_sorted_with_step(
  +prev: Q.QueueRow,
  +x: Q.QueueRow,
  +h: Q.QueueRow,
  +t: List<&2, Q.QueueRow>,
  ps: {Q.row_comes_before(prev, h) == True{} : Bool} & {Q.is_sorted_with(t, h) == True{} : Bool},
  px: {Q.row_comes_before(prev, x) == True{} : Bool},
  ih: {Q.row_comes_before(h, x) == True{} : Bool} -> {Q.is_sorted_with(t, h) == True{} : Bool} -> {Q.is_sorted_with(Q.insert_row(x, t), h) == True{} : Bool},
) -> {Q.is_sorted_with(Q.insert_row(x, h <> t), prev) == True{} : Bool}:
  match ps:
    case Tuple{ph, st}:
      pick_insert_sorted_with(Q.row_comes_before(x, h), prev, x, h, t, px, ph, {==}, st, ih)

def insert_row_sorted_with(
  xs: List<&2, Q.QueueRow>,
  +prev: Q.QueueRow,
  +x: Q.QueueRow,
  px: {Q.row_comes_before(prev, x) == True{} : Bool},
  sxs: {Q.is_sorted_with(xs, prev) == True{} : Bool},
) -> {Q.is_sorted_with(Q.insert_row(x, xs), prev) == True{} : Bool}:
  match xs:
    case Nil{}:
      %Equal.sym(Bool, Q.row_comes_before(prev, x), True{}, px) : {Bool.and(_, True{}) == True{} : Bool}
      {==}
    case Con{+h, +t}:
      insert_row_sorted_with_step(
        prev,
        x,
        h,
        t,
        bool_and_split(Q.row_comes_before(prev, h), Q.is_sorted_with(t, h), sxs),
        px,
        hx => st_in => insert_row_sorted_with(t, h, x, hx, st_in),
      )

def pick_insert_sorted(
  le: Bool,
  +x: Q.QueueRow,
  +h: Q.QueueRow,
  +t: List<&2, Q.QueueRow>,
  le_eq: {Q.row_comes_before(x, h) == le : Bool},
  st: {Q.is_sorted_with(t, h) == True{} : Bool},
) -> {Q.is_sorted(Q.pick_insert(le, x, h, t, Q.insert_row(x, t))) == True{} : Bool}:
  match le:
    case True{}:
      %Equal.sym(Bool, Q.row_comes_before(x, h), True{}, le_eq) : {Bool.and(_, Q.is_sorted_with(t, h)) == True{} : Bool}
      st
    case False{}:
      insert_row_sorted_with(t, h, x, rcb_total(x, h, le_eq), st)

def insert_row_sorted(+x: Q.QueueRow, xs: List<&2, Q.QueueRow>, sxs: {Q.is_sorted(xs) == True{} : Bool}) -> {Q.is_sorted(Q.insert_row(x, xs)) == True{} : Bool}:
  match xs:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      pick_insert_sorted(Q.row_comes_before(x, h), x, h, t, {==}, sxs)

# ---- Law proofs ----

def Laws.submitted_eligible():
  {==}

def Laws.denied_eligible():
  {==}

def Laws.paid_claims_excluded(pt, s, lc, dl, b, p, a, as_of):
  {==}

def Laws.balance_subtracts_paid_and_adjusted(billed, paid, adjusted):
  {==}

def Laws.zero_or_overpaid_balance_excluded(billed, paid, adjusted, e):
  %Equal.sym(Nat, Nat.sub(billed, Nat.add(paid, adjusted)), 0n, nat_sub_zero_of_le(billed, Nat.add(paid, adjusted), e)) : {Nat.is_gt(_, 0n) == False{} : Bool}
  {==}

def Laws.every_positive_balance_included(extra, paid, adjusted):
  %Equal.sym(Nat, Nat.sub(Nat.add(Nat.add(paid, adjusted), 1n+extra), Nat.add(paid, adjusted)), 1n+extra, nat_sub_add_cancel_l(Nat.add(paid, adjusted), 1n+extra)) : {Nat.is_gt(_, 0n) == True{} : Bool}
  {==}

def Laws.traditional_medicare_uses_14_days():
  {==}

def Laws.commercial_uses_30_days():
  {==}

def Laws.medicare_advantage_uses_30_days():
  {==}

def Laws.last_activity_without_contact(s):
  {==}

def Laws.last_activity_ge_submitted(s, c):
  Nat.max_ge_l(s, c)

def Laws.last_activity_ge_contacted(s, c):
  Nat.max_ge_r(s, c)

def Laws.last_activity_is_submitted_or_contacted(s, c):
  nat_max_eq_or(s, c)

def Laws.due_on_exact_window_day(pt, s, lc):
  Nat.ge_refl(Nat.add(Q.last_activity(s, lc), Q.follow_up_days(pt)))

def Laws.due_after_window_day(pt, s, lc, extra):
  nat_is_ge_add_r(Nat.add(Q.last_activity(s, lc), Q.follow_up_days(pt)), extra)

def Laws.not_due_before_window_day(pt, s, lc, as_of, e):
  nat_is_ge_false_of_lt(as_of, Nat.add(Q.last_activity(s, lc), Q.follow_up_days(pt)), e)

def Laws.expired_claims_kept(status, pt, s, lc, d1, d2, b, p, a, as_of):
  {==}

def Laws.not_expired_on_deadline_day(d):
  %Equal.sym(Cmp, Nat.cmp(d, d), EQ{}, nat_cmp_refl(d)) : {Q.days_left.go(_, d, d) == Q.Days{0n} : Q.DaysLeft}
  {==}

def Laws.expired_past_deadline(d, extra):
  %Equal.sym(Cmp, Nat.cmp(Nat.add(d, 1n+extra), d), GT{}, nat_cmp_add_succ_l(d, extra)) : {Q.days_left.go(_, Nat.add(d, 1n+extra), d) == Q.Expired{} : Q.DaysLeft}
  {==}

def Laws.days_left_before_deadline(as_of, extra):
  match extra:
    case 0n:
      %Equal.sym(Nat, Nat.add(as_of, 0n), as_of, nat_add_zero(as_of)) : {Q.days_left(as_of, _) == Q.Days{0n} : Q.DaysLeft}
      %Equal.sym(Cmp, Nat.cmp(as_of, as_of), EQ{}, nat_cmp_refl(as_of)) : {Q.days_left.go(_, as_of, as_of) == Q.Days{0n} : Q.DaysLeft}
      {==}
    case 1n+p:
      %Equal.sym(Cmp, Nat.cmp(as_of, Nat.add(as_of, 1n+p)), LT{}, nat_cmp_add_succ_r(as_of, p)) : {Q.days_left.go(_, as_of, Nat.add(as_of, 1n+p)) == Q.Days{1n+p} : Q.DaysLeft}
      %Equal.sym(Nat, Nat.sub(Nat.add(as_of, 1n+p), as_of), 1n+p, nat_sub_add_cancel_l(as_of, 1n+p)) : {Q.Days{_} == Q.Days{1n+p} : Q.DaysLeft}
      {==}

def Laws.sooner_deadline_comes_first(d1, extra, b1, b2):
  %Equal.sym(Cmp, Nat.cmp(d1, Nat.add(d1, 1n+extra)), LT{}, nat_cmp_add_succ_r(d1, extra)) : {Q.row_comes_before.go(_, b1, b2) == True{} : Bool}
  {==}

def Laws.later_deadline_comes_second(d1, extra, b1, b2):
  %Equal.sym(Cmp, Nat.cmp(Nat.add(d1, 1n+extra), d1), GT{}, nat_cmp_add_succ_l(d1, extra)) : {Q.row_comes_before.go(_, b1, b2) == False{} : Bool}
  {==}

def Laws.tie_deadline_larger_balance_first(d, b2, extra):
  %Equal.sym(Cmp, Nat.cmp(d, d), EQ{}, nat_cmp_refl(d)) : {Q.row_comes_before.go(_, Nat.add(b2, 1n+extra), b2) == True{} : Bool}
  nat_is_ge_add_r(b2, 1n+extra)

def Laws.tie_deadline_smaller_balance_second(d, b2, extra):
  %Equal.sym(Cmp, Nat.cmp(d, d), EQ{}, nat_cmp_refl(d)) : {Q.row_comes_before.go(_, b2, Nat.add(b2, 1n+extra)) == False{} : Bool}
  nat_is_ge_false_of_lt(b2, Nat.add(b2, 1n+extra), nat_is_lt_add_succ_r(b2, extra))

def Laws.sort_rows_is_sorted(xs):
  match xs:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      insert_row_sorted(h, Q.sort_rows(t), Laws.sort_rows_is_sorted(t))

def Laws.build_queue_is_sorted(claims, as_of):
  Laws.sort_rows_is_sorted(Q.filter_claims(claims, as_of))

def Laws.build_queue_includes_eligible(status, pt, s, lc, dl, b, p, a, as_of, e):
  %Equal.sym(Bool, Q.should_include(Q.Claim{status, pt, s, lc, dl, b, p, a}, as_of), True{}, e) : {Q.sort_rows(Q.cons_if(_, Q.QueueRow{dl, Q.balance(b, p, a)}, Nil{})) == [Q.QueueRow{dl, Q.balance(b, p, a)}] : List<&2, Q.QueueRow>}
  {==}

def Laws.build_queue_excludes_ineligible(c, as_of, e):
  %Equal.sym(Bool, Q.should_include(c, as_of), False{}, e) : {Q.sort_rows(Q.cons_if(_, Q.claim_to_row(c), Nil{})) == Nil{} : List<&2, Q.QueueRow>}
  {==}

def Laws.some_zero_or_overpaid_balance():
  (5n, (3n, (2n, {==})))

def Laws.some_not_due_before_window():
  (Q.Commercial{}, (10n, (None{}, (20n, {==}))))

def Laws.some_included_claim():
  (Q.Claim{Q.Submitted{}, Q.Medicare{}, 10n, None{}, 5n, 100n, 0n, 0n}, (24n, {==}))

def Laws.some_excluded_claim():
  (Q.Claim{Q.Paid{}, Q.Medicare{}, 10n, None{}, 50n, 100n, 100n, 0n}, (40n, {==}))
