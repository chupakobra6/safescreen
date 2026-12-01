import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";

export class BlockedError extends Error {
  constructor(message, details = {}) {
    super(message);
    this.name = "BlockedError";
    this.details = details;
  }
}

export class Reporter {
  constructor() {
    this.startedAt = new Date();
    this.results = [];
    this.lines = [];
  }

  log(message) {
    const line = `[e2e] ${new Date().toISOString()} ${message}`;
    this.lines.push(line);
    console.log(line);
  }

  async step(name, fn) {
    const startedAt = Date.now();
    this.log(`start ${name}`);
    try {
      const details = await fn();
      const result = { name, status: "pass", durationMs: Date.now() - startedAt, details: details || {} };
      this.results.push(result);
      this.log(`pass ${name} ${result.durationMs}ms`);
      return result;
    } catch (error) {
      const status = error instanceof BlockedError ? "blocked" : "fail";
      const result = {
        name,
        status,
        durationMs: Date.now() - startedAt,
        error: error.message,
        details: error.details || {}
      };
      this.results.push(result);
      this.log(`${status} ${name} ${result.durationMs}ms ${error.message}`);
      return result;
    }
  }

  async writeReports({ repoRoot, logRoot }) {
    await mkdir(logRoot, { recursive: true });
    const stamp = this.startedAt.toISOString().replace(/[:.]/g, "-");
    const payload = {
      startedAt: this.startedAt.toISOString(),
      finishedAt: new Date().toISOString(),
      results: this.results
    };
    const jsonPath = path.join(logRoot, `e2e-${stamp}.json`);
    const logPath = path.join(logRoot, `e2e-${stamp}.log`);
    await writeFile(jsonPath, `${JSON.stringify(payload, null, 2)}\n`);
    await writeFile(logPath, `${this.lines.join("\n")}\n`);
    this.log(`wrote ${path.relative(repoRoot, jsonPath)}`);
    this.log(`wrote ${path.relative(repoRoot, logPath)}`);
    return { jsonPath, logPath };
  }

  exitCode() {
    if (this.results.length === 0 || this.results.some((result) => result.status === "fail")) {
      return 1;
    }
    return this.results.some((result) => result.status === "blocked") ? 2 : 0;
  }
}
