import { expect, test } from "vitest";
import type { Claim } from "../claims";
import { getFollowUpQueue } from "../followUpQueue";

const claim: Claim = {
  id: "C-1",
  patientName: "Danny Dolphin",
  payor: { name: "Aetna", type: "commercial" },
  status: "submitted",
  submittedOn: "2026-01-01",
  lastContactedOn: null,
  filingDeadline: "2026-06-01",
  billedCents: 10000,
  paidCents: 0,
  adjustedCents: 0,
};
const asOf = "2026-03-31";

test("includes an unpaid claim after the follow-up window", () => {
  expect(getFollowUpQueue({ claims: [claim], asOf })).toEqual([
    {
      claimId: "C-1",
      patientName: "Danny Dolphin",
      payorName: "Aetna",
      balanceCents: 10000,
      daysUntilDeadline: 62,
    },
  ]);
});

test("excludes paid claims", () => {
  expect(getFollowUpQueue({ claims: [{ ...claim, status: "paid" }], asOf })).toEqual([]);
});

test("excludes a claim contacted recently", () => {
  expect(
    getFollowUpQueue({ claims: [{ ...claim, lastContactedOn: "2026-03-25" }], asOf }),
  ).toEqual([]);
});

test("uses a 14-day window for Medicare", () => {
  const medicareClaim: Claim = {
    ...claim,
    payor: { name: "Medicare", type: "medicare" },
    submittedOn: "2026-03-10",
  };
  expect(getFollowUpQueue({ claims: [medicareClaim], asOf })).toHaveLength(1);
});

test("excludes claims past their filing deadline", () => {
  expect(
    getFollowUpQueue({ claims: [{ ...claim, filingDeadline: "2026-03-15" }], asOf }),
  ).toEqual([]);
});

test("sorts by filing deadline", () => {
  const laterClaim: Claim = { ...claim, id: "C-2", filingDeadline: "2026-07-01" };
  const queue = getFollowUpQueue({ claims: [laterClaim, claim], asOf });
  expect(queue.map(({ claimId }) => claimId)).toEqual(["C-1", "C-2"]);
});
