import { claims } from "./claims";
import { formatQueue, getFollowUpQueue } from "./followUpQueue";

const asOf = process.argv[2];
if (asOf === undefined) {
  throw new Error("Usage: tsx src/main.ts <YYYY-MM-DD>");
}

process.stdout.write(`${formatQueue(getFollowUpQueue({ claims, asOf }))}\n`);
