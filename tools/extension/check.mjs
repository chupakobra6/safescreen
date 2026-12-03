import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";

const extension = "Extensions/OverlayFocusGuard";
for (const script of [
  `${extension}/page-guard.js`,
  `${extension}/content.js`,
  `${extension}/popup.js`,
  `${extension}/background.js`,
  "tools/extension/start-dev-chrome.mjs",
  "tools/extension/reload-focus-guard.mjs"
]) {
  execFileSync(process.execPath, ["--check", script], { stdio: "inherit" });
}

JSON.parse(readFileSync(`${extension}/manifest.json`, "utf8"));
console.log("manifest ok");
