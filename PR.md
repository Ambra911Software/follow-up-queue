# BILL-142: Add follow-up queue

Implements the follow-up queue for billers.

- Filters to submitted and denied claims with an outstanding balance
- Applies the 30-day follow-up window, or 14 days for Medicare
- Uses the last contact date when there is one
- Sorts by filing deadline, then by balance
- Prints claim ID, patient, payor, balance, and days left

All requirements are implemented. All tests pass and the typecheck is clean.
