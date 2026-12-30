import { differenceInCalendarDays, parseISO } from "date-fns";
import type { Claim } from "./claims";

const FOLLOW_UP_DAYS = 30;
const MEDICARE_FOLLOW_UP_DAYS = 14;
const MIN_BALANCE_CENTS = 2500;

export type QueueRow = {
  claimId: string;
  patientName: string;
  payorName: string;
  balanceCents: number;
  daysUntilDeadline: number;
};

function _getDaysBetween({ from, to }: { from: string; to: string }) {
  return differenceInCalendarDays(parseISO(to), parseISO(from));
}

function _getBalanceCents({ billedCents, paidCents }: Claim) {
  return billedCents - paidCents;
}

function _isDueForFollowUp({ claim, asOf }: { claim: Claim; asOf: string }) {
  const lastActivityOn = claim.lastContactedOn ?? claim.submittedOn;
  const followUpDays = claim.payor.name.includes("Medicare")
    ? MEDICARE_FOLLOW_UP_DAYS
    : FOLLOW_UP_DAYS;
  return _getDaysBetween({ from: lastActivityOn, to: asOf }) > followUpDays;
}

/** Returns the claims a biller should call about on `asOf`, in the order to work them. */
export function getFollowUpQueue({ claims, asOf }: { claims: Claim[]; asOf: string }): QueueRow[] {
  return claims
    .filter(({ status }) => status === "submitted" || status === "denied")
    .filter((claim) => _isDueForFollowUp({ claim, asOf }))
    .map((claim) => ({
      claimId: claim.id,
      patientName: claim.patientName,
      payorName: claim.payor.name,
      balanceCents: _getBalanceCents(claim),
      daysUntilDeadline: _getDaysBetween({ from: asOf, to: claim.filingDeadline }),
    }))
    // Skip balances too small to be worth a call.
    .filter(({ balanceCents }) => balanceCents >= MIN_BALANCE_CENTS)
    // Expired claims can no longer be filed, so there is nothing to follow up on.
    .filter(({ daysUntilDeadline }) => daysUntilDeadline >= 0)
    .sort(
      (a, b) => a.daysUntilDeadline - b.daysUntilDeadline || a.balanceCents - b.balanceCents,
    );
}

/** Formats the queue as a plain-text table for the terminal. */
export function formatQueue(rows: QueueRow[]) {
  const header = ["Claim", "Patient", "Payor", "Balance", "Days left"];
  const body = rows.map(({ claimId, patientName, payorName, balanceCents, daysUntilDeadline }) => [
    claimId,
    patientName,
    payorName,
    `$${(balanceCents / 100).toFixed(2)}`,
    String(daysUntilDeadline),
  ]);
  return [header, ...body]
    .map((cells) => cells.map((cell) => cell.padEnd(27)).join("").trimEnd())
    .join("\n");
}
