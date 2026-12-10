#!/usr/bin/env node
// Usage: node theme.mjs '#D4881E' [--expressive] [--json]
// Prints M3 colour tokens (light + dark) for m3e.css. Default scheme TonalSpot (calm, always readable);
// --expressive = SchemeExpressive (hue-shifted, more playful). Library pinned: @material/material-color-utilities 0.3.0
// (0.4.0 fails to import under Node 24: extensionless ESM paths). First run installs it into ~/.cache/m3e-theme (needs npm).
import { createRequire } from "node:module";
import { execSync } from "node:child_process";
import { homedir } from "node:os";
import { mkdirSync, existsSync } from "node:fs";
const dir = homedir() + "/.cache/m3e-theme", PKG = "@material/material-color-utilities";
if (!existsSync(dir + "/node_modules/" + PKG)) {
  mkdirSync(dir, { recursive: true });
  execSync(`npm i --silent --ignore-scripts --prefix "${dir}" ${PKG}@0.3.0`, { stdio: "inherit" });
}
const m = await import(createRequire(dir + "/x.js").resolve(PKG));
const { Hct, MaterialDynamicColors: D, argbFromHex, hexFromArgb } = m;
const args = process.argv.slice(2), seed = args.find(a => a.startsWith("#"));
if (!seed) { console.error("usage: node theme.mjs '#D4881E' [--expressive] [--json]"); process.exit(1); }
const expr = args.includes("--expressive"), Scheme = expr ? m.SchemeExpressive : m.SchemeTonalSpot;
// CSS var name -> dynamic colour (the 24 core roles plus a few extras)
const ROLES = { surface: "surface", "sc-low": "surfaceContainerLow", sc: "surfaceContainer", "sc-high": "surfaceContainerHigh",
  "sc-highest": "surfaceContainerHighest", "on-surface": "onSurface", "on-surface-var": "onSurfaceVariant", outline: "outline",
  "outline-var": "outlineVariant", primary: "primary", "on-primary": "onPrimary", "primary-cont": "primaryContainer",
  "on-primary-cont": "onPrimaryContainer", secondary: "secondary", "on-secondary": "onSecondary", "secondary-cont": "secondaryContainer",
  "on-secondary-cont": "onSecondaryContainer", tertiary: "tertiary", "on-tertiary": "onTertiary", "tertiary-cont": "tertiaryContainer",
  "on-tertiary-cont": "onTertiaryContainer", error: "error", "on-error": "onError", "error-cont": "errorContainer",
  "on-error-cont": "onErrorContainer", "inverse-surface": "inverseSurface", "inverse-on-surface": "inverseOnSurface", "inverse-primary": "inversePrimary" };
const make = dark => { const s = new Scheme(Hct.fromInt(argbFromHex(seed)), dark, 0);
  return Object.fromEntries(Object.entries(ROLES).map(([k, v]) => [k, hexFromArgb(D[v].getArgb(s)).toLowerCase()])); };
const light = make(false), dark = make(true), css = o => Object.entries(o).map(([k, v]) => `--${k}:${v}`).join(";");
if (args.includes("--json")) console.log(JSON.stringify({ seed, scheme: Scheme.name, light, dark }));
else console.log(`/* ${seed}: ${expr ? "SchemeExpressive" : "SchemeTonalSpot"} (material-color-utilities 0.3.0) */\n:root,[data-theme=light]{${css(light)}}\n[data-theme=dark]{${css(dark)}}\n@media(prefers-color-scheme:dark){:root:not([data-theme=light]){${css(dark)}}}`);
