#!/usr/bin/env node

import { spawn } from "node:child_process";
import { constants, access, mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const repoRoot = path.resolve(__dirname, "../..");
const extensionRoot = path.join(repoRoot, "Extensions", "OverlayFocusGuard");
const stateRoot = path.join(repoRoot, ".state", "extension-dev-chrome");
const markerPath = path.join(repoRoot, ".state", "extension-dev-chrome.json");

function argValue(name, fallback) {
  const index = process.argv.indexOf(name);
  return index >= 0 ? process.argv[index + 1] || fallback : fallback;
}

function hasArg(name) {
  return process.argv.includes(name);
}

async function chromeExecutablePath() {
  const executable = process.env.CHROME_PATH || (await import("playwright")).chromium.executablePath();
  try {
    await access(executable, constants.X_OK);
  } catch {
    const hint = process.env.CHROME_PATH ? "Check CHROME_PATH." : "Run npm run playwright:install.";
    throw new Error(`Cannot run ${executable}. ${hint}`);
  }
  return executable;
}

function log(event, fields = {}) {
  const parts = [
    "tool=start-dev-chrome",
    `event=${event}`,
    ...Object.entries(fields).map(([key, value]) => `${key}=${quote(String(value))}`)
  ];
  console.log(`[OverlayFocusGuardTools] ${parts.join(" ")}`);
}

function quote(value) {
  return /\s|"/.test(value) ? `"${value.replaceAll("\\", "\\\\").replaceAll("\"", "\\\"")}"` : value;
}

async function probeCDP(port, timeoutMs = 500) {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const response = await fetch(`http://127.0.0.1:${port}/json/version`, {
      signal: controller.signal
    });
    return response.ok ? await response.json() : null;
  } catch (_) {
    return null;
  } finally {
    clearTimeout(timeout);
  }
}

async function waitForCDP(port, timeoutMs = 6000) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    const version = await probeCDP(port);
    if (version?.webSocketDebuggerUrl) {
      return version;
    }
    await new Promise((resolve) => setTimeout(resolve, 150));
  }
  throw new Error(`Chrome DevTools endpoint did not become ready on 127.0.0.1:${port}`);
}

async function main() {
  if (hasArg("--help")) {
    console.log(`Usage: node tools/extension/start-dev-chrome.mjs [--port 9222] [--url https://example.com]`);
    return;
  }

  const port = Number(argValue("--port", process.env.OVERLAY_FOCUS_GUARD_CDP_PORT || "9222"));
  const url = argValue("--url", "about:blank");
  const existing = await probeCDP(port);
  if (existing?.webSocketDebuggerUrl) {
    log("already-running", { port, endpoint: existing.webSocketDebuggerUrl });
    return;
  }

  await mkdir(stateRoot, { recursive: true });
  await mkdir(path.dirname(markerPath), { recursive: true });

  const args = [
    `--remote-debugging-port=${port}`,
    `--user-data-dir=${stateRoot}`,
    `--disable-extensions-except=${extensionRoot}`,
    `--load-extension=${extensionRoot}`,
    "--disable-features=DisableLoadExtensionCommandLineSwitch",
    "--disable-component-extensions-with-background-pages",
    "--no-first-run",
    "--no-default-browser-check",
    url
  ];

  const executablePath = await chromeExecutablePath();
  const child = spawn(executablePath, args, {
    detached: true,
    stdio: "ignore",
    windowsHide: true
  });
  child.unref();

  await waitForCDP(port);
  const marker = {
    pid: child.pid,
    port,
    executablePath,
    profile: stateRoot,
    extension: extensionRoot,
    startedAt: new Date().toISOString()
  };
  await writeFile(markerPath, `${JSON.stringify(marker, null, 2)}\n`);
  log("started", marker);
}

main().catch((error) => {
  console.error(`[OverlayFocusGuardTools] tool=start-dev-chrome event=failed message=${quote(error.message)}`);
  process.exitCode = 1;
});
