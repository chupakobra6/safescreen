import assert from "node:assert/strict";
import { test } from "node:test";
import { BlockedError, Reporter } from "./report.mjs";

const outcomes = {
  pass: () => ({}),
  blocked: () => { throw new BlockedError("fixture permission missing"); },
  fail: () => { throw new Error("fixture required check failed"); },
};

for (const [statuses, expected] of [
  [[], 1],
  [["pass"], 0],
  [["blocked"], 2],
  [["pass", "blocked"], 2],
  [["blocked", "fail", "pass"], 1],
]) {
  test(`E2E exit ${expected} for ${statuses.join(", ") || "no checks"}`, async () => {
    const reporter = new Reporter();
    for (const status of statuses) await reporter.step(status, outcomes[status]);
    assert.deepEqual(reporter.results.map(result => result.status), statuses);
    assert.equal(reporter.exitCode(), expected);
  });
}
