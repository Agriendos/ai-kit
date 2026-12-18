// Source of ../m3color.js (browser-side palette from any seed colour). Rebuild (run theme.mjs once first, it installs the library):
//   npx esbuild scripts/m3color.entry.js --bundle --minify --format=esm --outfile=m3color.js \
//     --alias:@material/material-color-utilities=$HOME/.cache/m3e-theme/node_modules/@material/material-color-utilities
import { Hct, SchemeTonalSpot, SchemeFidelity, MaterialDynamicColors as D, argbFromHex, hexFromArgb } from "@material/material-color-utilities";
// CSS var name (no --) -> dynamic colour; same 28 roles as theme.mjs and m3e.css
const ROLES = { surface: "surface", "sc-low": "surfaceContainerLow", sc: "surfaceContainer", "sc-high": "surfaceContainerHigh",
  "sc-highest": "surfaceContainerHighest", "on-surface": "onSurface", "on-surface-var": "onSurfaceVariant", outline: "outline",
  "outline-var": "outlineVariant", primary: "primary", "on-primary": "onPrimary", "primary-cont": "primaryContainer",
  "on-primary-cont": "onPrimaryContainer", secondary: "secondary", "on-secondary": "onSecondary", "secondary-cont": "secondaryContainer",
  "on-secondary-cont": "onSecondaryContainer", tertiary: "tertiary", "on-tertiary": "onTertiary", "tertiary-cont": "tertiaryContainer",
  "on-tertiary-cont": "onTertiaryContainer", error: "error", "on-error": "onError", "error-cont": "errorContainer",
  "on-error-cont": "onErrorContainer", "inverse-surface": "inverseSurface", "inverse-on-surface": "inverseOnSurface", "inverse-primary": "inversePrimary" };
// scheme("#D4881E", dark) -> { surface: "#fff8f4", ... } (SchemeTonalSpot, contrast 0: same as theme.mjs)
// scheme(hex, dark, true) -> SchemeFidelity: keeps the seed's own colour (for a typed hex code, where Tonal Spot would keep only its hue)
export const scheme = (seed, dark, exact) => { const s = new (exact ? SchemeFidelity : SchemeTonalSpot)(Hct.fromInt(argbFromHex(seed)), dark, 0);
  return Object.fromEntries(Object.entries(ROLES).map(([k, v]) => [k, hexFromArgb(D[v].getArgb(s)).toLowerCase()])); };
// hue 0-359 -> a seed hex (HSL 70%/50%). Tonal Spot keeps only the seed's hue, so a hue slider is the whole picker.
export const hueSeed = h => "#" + [0, 8, 4].map(n => { const k = (n + h / 30) % 12;
  return Math.round((.5 - .35 * Math.max(-1, Math.min(k - 3, 9 - k, 1))) * 255).toString(16).padStart(2, "0"); }).join("");
