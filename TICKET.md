# BILL-142: Show billers which claims to follow up on

Billers track unpaid claims in a spreadsheet and miss some. Give them one list of every claim
that needs a call today.

## Requirements

1. Include claims with status `submitted` or `denied` that still have a balance. The balance is
   the billed amount minus payments and adjustments.
2. A claim needs follow-up once 30 days have passed since it was submitted or since we last
   contacted the payor, whichever is later. For Medicare, use 14 days. A claim is due on the
   30th (or 14th) day itself.
3. Keep claims that are past their filing deadline on the list. Show `EXPIRED` instead of the
   days left, so a supervisor can review them. A claim is not expired on the deadline day itself.
4. Sort by filing deadline, soonest first. When deadlines match, put the largest balance first.
5. Show the claim ID, patient, payor, balance in dollars, and days until the filing deadline.

Billers must be able to trust that a claim missing from this list does not need a call.
