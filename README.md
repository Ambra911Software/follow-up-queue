# Follow-up queue

Medical billers call insurance companies (payors) about unpaid claims. This tool lists the
claims they should call about today.

## Your task

An AI agent implemented the ticket in `TICKET.md`. Its summary is in `PR.md`. You own this
change now.

1. Decide whether the work matches the ticket.
2. Fix anything that doesn't, and update the tests.
3. Tell us whether you would merge it, and why.

Use any of the AI tools in this environment, as much as you like. Think out loud, and ask us
questions as you would ask a product manager. You should be able to explain any code you keep.

## Commands

```sh
npm install
npm start          # print the queue as of 2026-03-31
npm test
npm run typecheck
```

## Files

- `src/claims.ts`: sample claims
- `src/followUpQueue.ts`: builds and prints the queue
- `src/__tests__/followUpQueue.test.ts`: tests

All people and claims are made up.
