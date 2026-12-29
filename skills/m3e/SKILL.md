---
name: m3e
description: Build or restyle any web app, page or artifact UI in Material 3 / Material 3 Expressive (M3E) style. Use when the user asks for an M3 or "Expressive" look, a polished modern UI, or a themed colour scheme from a seed colour. Gives a vanilla CSS kit (m3e.css), a demo/template page (starter.html), a theme generator and a guide.
---

# M3E web kit (vanilla CSS, no build, no JS dependency)

Files (all in this skill's folder):
- `m3e.css`: tokens (colour light+dark, shape, type, spacing, elevation, spring motion) + ~35 components. ~40 KB: **copy it, don't read it**. Look up class names in GUIDE.md or `grep -n "^/\* " m3e.css`.
- `starter.html`: working page with every component, theme picker, dark mode, swipe row. Copy it as the new app's `index.html` and delete what you don't need. Needs `m3e.css` and `roboto-flex.woff2` next to it (or inline the CSS in a `<style>` for a single-file artifact; the font is optional).
- `m3e.js` (optional, ~190 lines, no deps): dialogs that animate out, `m3e.snack`, `m3e.swipe`, `m3e.remove` (with Undo), `m3e.reorder` (drag handle). Copy it next to the page.
- `GUIDE.md`: cheat-sheet (class -> HTML), motion, theming, layout, accessibility. Read the section you need, not all of it.
- `m3color.js` (optional, ~50 KB, loaded only when used): makes a palette in the browser from any colour, for a "Yours" swatch + `.hue` slider (starter.html has one). Copy it next to the page.
- `scripts/theme.mjs '#seed'`: prints colour tokens for any seed colour. `scripts/check.mjs '#seed'`: contrast check.

## Starting a new page
1. `cp <skill folder>/{m3e.css,m3e.js,roboto-flex.woff2,starter.html} <project>/` (rename starter to index.html).
2. Keep the `<meta viewport ... viewport-fit=cover, interactive-widget=resizes-content>`, and the `THEMES`/`paint()` script in `<head>` (a saved theme shows at the first paint) plus `apply()` if the app has a theme picker; otherwise paste one `theme.mjs` block into the CSS.
3. Build with the classes in GUIDE.md section 1. Add page CSS after the link, using tokens (`var(--primary)`), never raw hex.
4. Inlining m3e.js for a single-file page? Test the inlined file, not the source: a literal `</script>` anywhere in inlined JS (even a comment) ends the script early.
5. Open it in headless Chrome and look at a light + a dark screenshot before saying it's done.

## Rules that matter
1. Colour only from role tokens (`--surface`, `--sc*`, `--primary`, `--primary-cont`, `--on-*`...). Text on a role uses its `on-` partner. Never raw hex. Dark mode is free (OS preference, or `data-theme=light|dark`).
2. Surfaces: page = `--surface`; list rows/cards = `--sc` / `--sc-low`; raised or nested = `--sc-high` / `--sc-highest`. Don't use shadows for hierarchy; use tone.
3. Shapes are the expressive part: pills for buttons, 28px for dialogs/sheets, 16px for cards and list ends, 8px for inner list rows, expressive polygons (`.shape-cookie`...) for avatars and empty-state art.
4. Press and select **morph the shape** (round -> square or back) on a spring. Animate `border-radius` between real values: pill = `height/2`, never 999px (it snaps).
5. Motion: spatial things (position, size, shape) use `--spatial*` (overshoots a little); colour and opacity use `--effects*` (no overshoot). Stagger entrances with `--i`. All of it dies under `prefers-reduced-motion`.
   Tabs and toggles get moving icons (`<svg class="anim">`: fills when selected, moves once when tapped; GUIDE.md section 2), including any new icon you add.
6. Type: Roboto Flex; use the scale classes (`.title-m`, `.body-l`...); add `.emph` for emphasized (heavier, wider). One big expressive title per page (`.hero`), group headings `.group`.
7. Hover/focus/press = state layers (already on every component; add `.sl` to custom ones). Keep `:focus-visible` outlines.
8. Touch targets >= 48px, text contrast >= 4.5:1, one primary action per screen (FAB or filled button).
9. Layout: `.page` (max 1000px, safe-area aware); phones get `.navbar`, >=600px `.rail`; two panes (`.listdetail`) from 840px.
10. Undo beats asking: do reversible things at once with Undo in the snackbar; a dialog only where nothing can bring it back; never `alert()`/`confirm()`. Never fail silently: "Couldn't ..." and why. Empty and error states get a `.state` with a blob; empty says what to do next, error has Retry.
11. New seed colour: `node scripts/theme.mjs '#hex'`, paste into the CSS (or the THEMES table), run `scripts/check.mjs`.
12. One way to do each thing: before adding a class, helper or value, look for the existing one. In a bigger app, keep a short table in its DESIGN.md ("for X use Y").

## Don'ts
No Tailwind/Bootstrap mixed in, no box-shadow-heavy cards, no `transition: all`, no 999px radius on animated shapes, no icon fonts (inline SVG `<symbol>` sprite as in starter.html).

See GUIDE.md for: 1 components, 2 motion, 3 theming, 4 layout, 5 accessibility, 6 signature moves, 7 restyling an existing app, 8 icons and caching, 9 on-purpose differences from the spec (don't "fix" those).
