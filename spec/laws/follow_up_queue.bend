import Base

type PayorType is Data:
  Commercial{}
  Medicare{}
  MedicareAdvantage{}

type ClaimStatus is Data:
  Submitted{}
  Denied{}
  Paid{}

type DaysLeft is Data:
  Expired{}
  Days{n: Nat}

type Claim is Data:
  Claim{
    status: ClaimStatus,
    payor_type: PayorType,
    submitted_on: Nat,
    last_contacted_on: Maybe<&2, Nat>,
    filing_deadline: Nat,
    billed: Nat,
    paid: Nat,
    adjusted: Nat,
  }

type QueueRow is Data:
  QueueRow{filing_deadline: Nat, balance: Nat}

def status_eligible(status: ClaimStatus) -> Bool:
  match status:
    case Submitted{}:
      True{}
    case Denied{}:
      True{}
    case Paid{}:
      False{}

def balance(billed: Nat, paid: Nat, adjusted: Nat) -> Nat:
  Nat.sub(billed, Nat.add(paid, adjusted))

def has_balance(billed: Nat, paid: Nat, adjusted: Nat) -> Bool:
  Nat.is_gt(balance(billed, paid, adjusted), 0n)

def follow_up_days(payor_type: PayorType) -> Nat:
  match payor_type:
    case Medicare{}:
      14n
    case Commercial{}:
      30n
    case MedicareAdvantage{}:
      30n

def last_activity(+submitted_on: Nat, last_contacted_on: Maybe<&2, Nat>) -> Nat:
  match last_contacted_on:
    case None{}:
      submitted_on
    case Some{+c}:
      Nat.max(submitted_on, c)

def is_due(payor_type: PayorType, +submitted_on: Nat, last_contacted_on: Maybe<&2, Nat>, as_of: Nat) -> Bool:
  Nat.is_ge(as_of, Nat.add(last_activity(submitted_on, last_contacted_on), follow_up_days(payor_type)))

def should_include(claim: Claim, as_of: Nat) -> Bool:
  match claim:
    case Claim{status, payor_type, submitted_on, last_contacted_on, filing_deadline, billed, paid, adjusted}:
      Bool.and(
        status_eligible(status),
        Bool.and(
          has_balance(billed, paid, adjusted),
          is_due(payor_type, submitted_on, last_contacted_on, as_of),
        ),
      )

def days_left.go(c: Cmp, as_of: Nat, filing_deadline: Nat) -> DaysLeft:
  match c:
    case GT{}:
      Expired{}
    case EQ{}:
      Days{0n}
    case LT{}:
      Days{Nat.sub(filing_deadline, as_of)}

def days_left(+as_of: Nat, +filing_deadline: Nat) -> DaysLeft:
  days_left.go(Nat.cmp(as_of, filing_deadline), as_of, filing_deadline)

def row_comes_before.go(c: Cmp, a_bal: Nat, b_bal: Nat) -> Bool:
  match c:
    case LT{}:
      True{}
    case GT{}:
      False{}
    case EQ{}:
      Nat.is_ge(a_bal, b_bal)

def row_comes_before(a: QueueRow, b: QueueRow) -> Bool:
  match a b:
    case QueueRow{a_dl, a_bal} QueueRow{b_dl, b_bal}:
      row_comes_before.go(Nat.cmp(a_dl, b_dl), a_bal, b_bal)

def pick_insert(le: Bool, x: QueueRow, h: QueueRow, t: List<&2, QueueRow>, rec: List<&2, QueueRow>) -> List<&2, QueueRow>:
  match le:
    case True{}:
      x <> (h <> t)
    case False{}:
      h <> rec

def insert_row(+x: QueueRow, xs: List<&2, QueueRow>) -> List<&2, QueueRow>:
  match xs:
    case Nil{}:
      [x]
    case Con{+h, +t}:
      pick_insert(row_comes_before(x, h), x, h, t, insert_row(x, t))

def sort_rows(xs: List<&2, QueueRow>) -> List<&2, QueueRow>:
  match xs:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      insert_row(h, sort_rows(t))

def is_sorted_with(xs: List<&2, QueueRow>, +prev: QueueRow) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case Con{+h, t}:
      Bool.and(row_comes_before(prev, h), is_sorted_with(t, h))

def is_sorted(xs: List<&2, QueueRow>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case Con{h, t}:
      is_sorted_with(t, h)

def cons_if(keep: Bool, row: QueueRow, rest: List<&2, QueueRow>) -> List<&2, QueueRow>:
  match keep:
    case True{}:
      row <> rest
    case False{}:
      rest

def claim_to_row(c: Claim) -> QueueRow:
  match c:
    case Claim{status, payor_type, submitted_on, last_contacted_on, filing_deadline, billed, paid, adjusted}:
      QueueRow{filing_deadline, balance(billed, paid, adjusted)}

def filter_claims(claims: List<&2, Claim>, +as_of: Nat) -> List<&2, QueueRow>:
  match claims:
    case Nil{}:
      Nil{}
    case Con{+h, t}:
      cons_if(should_include(h, as_of), claim_to_row(h), filter_claims(t, as_of))

def build_queue(claims: List<&2, Claim>, +as_of: Nat) -> List<&2, QueueRow>:
  sort_rows(filter_claims(claims, as_of))
