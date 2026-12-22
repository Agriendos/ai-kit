// node check.mjs '#D4881E' [--expressive]: WCAG contrast of the role pairs m3e.css uses (text needs >= 4.5)
import { execSync } from "node:child_process";
const j = JSON.parse(execSync(`node ${import.meta.dirname}/theme.mjs "${process.argv[2] || "#D4881E"}" --json ${process.argv[3] || ""}`));
const L = h => { const c = [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255).map(v => v <= .03928 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4); return .2126 * c[0] + .7152 * c[1] + .0722 * c[2]; };
const cr = (a, b) => { const [x, y] = [L(a), L(b)].sort((p, q) => q - p); return (x + .05) / (y + .05); };
const P = [["on-surface","surface"],["on-surface","sc"],["on-surface","sc-high"],["on-surface-var","surface"],["on-surface-var","sc"],["on-surface-var","sc-high"],["on-surface-var","sc-highest"],
  ["primary","surface"],["primary","sc"],["on-primary","primary"],["on-primary-cont","primary-cont"],["secondary","sc"],["secondary","surface"],["on-secondary","secondary"],["on-surface-var","sc-low"],["on-secondary-cont","secondary-cont"],["on-tertiary-cont","tertiary-cont"],
  ["error","surface"],["on-error","error"],["on-error-cont","error-cont"],["inverse-on-surface","inverse-surface"],["inverse-primary","inverse-surface"]];
let bad = 0;
for (const mode of ["light", "dark"]) for (const [f, b] of P) { const r = cr(j[mode][f], j[mode][b]); if (r < 4.5) bad++; console.log(mode.padEnd(5), `${f} on ${b}`.padEnd(36), r.toFixed(2), r < 4.5 ? "FAIL" : "ok"); }
console.log(j.scheme, bad ? `${bad} FAIL` : "all pairs >= 4.5");
process.exit(bad ? 1 : 0);
