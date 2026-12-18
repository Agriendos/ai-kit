# M3E guide

Credits (MIT / Apache-2.0; ideas and numbers, code rewritten): matraic/m3e (MIT: springs, durations, loading-indicator shape cycle), appoxy/material (Apache-2.0, fork of Google's material-web: button group / split button / FAB menu ideas), beercss (MIT: compact-CSS ideas). Roboto Flex is OFL.

## 1. Components (class -> HTML). Icons: `<svg><use href="#i-add"/></svg>` (sprite in starter.html)

**Buttons**
- `<button class="btn filled|tonal|outlined|elevated">Label</button>`; plain `.btn` = text button. Icon first inside it.
- Sizes: `.xs` 32, default 40, `.m` 56, `.l` 96, `.xl` 136. Press morphs pill -> rounded square. `.sq` = square that morphs to pill. `.danger` for destructive.
- Toggle: `<button class="btn outlined" aria-pressed="true">` (pressed = square). Wire with 1 line of JS toggling `aria-pressed`.
- Icon button: `<button class="icon-btn [filled|tonal|outlined]" aria-label="..."><svg>..</svg></button>`; `aria-pressed` toggles it.
- Button group: `<div class="btns">` of `.btn` (pressed one widens). Segmented/connected: `<div class="bgroup" role="radiogroup"><button role="radio" aria-checked="true">..` (selected = pill + check icon).
- Split: `<div class="split"><button class="btn filled">Save</button><button class="btn filled" aria-expanded="false" aria-label="More"><svg>chevron</svg></button></div>`.

**FAB**
- `<button class="fab dock" aria-label="Add"><svg/></button>`; extended = add `<span>Text</span>`; `.sm` `.lg` `.filled` `.tertiary`. `.dock` = fixed bottom-right (add `style="bottom:96px"` above a navbar).
- FAB menu: `<div class="fabmenu"><div class="items"><button class="btn tonal m" style="--i:0">..</button>...</div><button class="fab filled" aria-expanded="false">..</button></div>`. JS: toggle `aria-expanded` on the fab; the items fan out by CSS.

**Chips and labels**: `<button class="chip" aria-pressed="false">` (filter), `<span class="chip tag">`, `<span class="label-pill">Chorus</span>` (asymmetric corners).

**Text field**: `<label class="tf [outlined] [bad]"><input placeholder=" "><span>Label</span><small>Helper</small></label>`. The `placeholder=" "` (a space) is required for the floating label. `<textarea>` works the same.

**Slider**: `<input type="range" class="slider">` (M3E: thick track, bar handle that narrows when held). Fill: m3e.js, or `style="--v:60%"`. On a non-surface background set `--slider-bg` to it.

**Selection**: `<input class="switch" type="checkbox" role="switch">`, `<input class="check" type="checkbox">`, `<input class="radio" type="radio" name="g">`. Row with label: `<label class="opt"><input class="check" type="checkbox"><span>Text</span></label>`. Slider: plain `<input type="range">` (tinted by `accent-color`).

**Progress**
- `<div class="bar" style="--p:60%"><i></i></div>`; `.ind` = indeterminate. Wavy (M3E signature): `<div class="bar wavy" style="--p:60%" role="progressbar"></div>`; m3e.js draws the wave as an SVG path (round ends, grows in from flat, flat under reduced motion) and follows `--p`, so update the style, don't re-create the bar. Bars added after load: `m3e.wavy(bar)`. To creep smoothly between polls, animate `--p` yourself (rAF).
- `<div class="loader"></div>` = M3E loading indicator (morphs between 6 shapes while turning; `.sm`). `<div class="ring"></div>` = plain spinner. Use `.loader` for waits over ~1s.

**Navigation**
- `<nav class="navbar compact-only"><a class="navi" aria-current="page"><span class="ind"><svg/></span>Home</a>..</nav>` for phones; same markup as `<nav class="rail wide-only">` for >=600px. Selected = `aria-current`.
- Tabs: `<div class="tabs" role="tablist"><button role="tab" aria-selected="true">..`. App bar: `<header class="appbar"><h1>Title</h1><button class="icon-btn">..</header>`; add class `scrolled` on scroll for the tone shift.

**Lists, cards, avatars**
- `<div class="list"><a class="li" style="--i:0"><span class="avatar shape-cookie">A</span><span class="txt"><b>Title</b><small>Sub</small></span></a>..</div>`. `--i` = stagger index (35ms each). `.quiet` on a parent disables the rise.
- Swipe row: `.swipe > .act.fav + .act.del + .li`; `m3e.swipe(row, {right, left})` (m3e.js). Delete with `m3e.remove(row)`: collapses + snackbar Undo.
- Reorder: put `<button class="grip">` (drag icon) last in each `.li`; `m3e.reorder(list, (from, to) => save())`. Drag, or Up/Down arrow keys on the grip. Rows can be any height; dragging near the top or bottom edge auto-scrolls the page (or the scrollable parent). Lifted row rounds + rises, others spring aside.
- Card: `.card [elevated|filled|outlined]` (as `<a>` it gets press morph). Group heading: `<div class="group">`. Divider `<hr>`.
- Avatar shapes: `.shape-cookie|clover|flower|pentagon|sunny|scallop`; hover morphs to `--shape-to` (default flower). Any element: `.shaped` + `--shape`. Art in a shape: `<div class="avatar" style="width:104px;height:104px"><img src=..></div>`.

**Overlays**
- Dialog: `<dialog id=d><h3>Title</h3><p>Text</p><form method="dialog" class="actions"><button class="btn">Cancel</button><button class="btn filled">OK</button></form></dialog>`; `d.showModal()`. `.sheet` = bottom sheet (start with `<div class="handle">`), `.full` = full screen.
- Menu: `<button popovertarget="m">` + `<div class="menu" id="m" popover><button role="menuitem">..</button></div>`.
- Snackbar: `m3e.snack("Saved", undoFn?)` (m3e.js makes the element; Undo shown when undoFn given). Every delete/move gets one.
- Tooltip: `<span class="tip" data-tip="Text"><button..></span>`. Badge: `<span class="has-badge"><span class="badge">3</span></span>` (`.dot` for a plain dot).
- Floating toolbar: `.toolbar` (`.surface` for the quiet version) with `.icon-btn`, `.val`, `.vdiv` inside. Empty state: `.state > .blob + h3 + p + .row`; `.state.bad` for errors.
- Utilities: `.page`, `.stack` (column, 16px gap), `.row` (wrap row), `.grow`, `.muted`, `.err`, `.hero`, type classes, `.compact-only`, `.wide-only`, `[hidden]`.

## 2. Motion
Source: Compose Material 3 expressive MotionScheme (verified 2026-12-10 against AndroidX `material3/tokens/ExpressiveMotionTokens.kt`; durations not in that source, unverified) as listed in matraic/m3e (`MotionSchemeSprings.ts`: damping, stiffness for unit mass; durations from the M3 motion spec "Convert springs to curves"). I did not find an official Android/Compose file on this machine to cross-check; the m3e comments say they are copied from Compose `ExpressiveMotionTokens`. appoxy/material uses cubic-bezier approximations (`.22,1.25,.36,1` for spatial) instead.

| token (m3e.css) | use for | damping | stiffness | duration |
|---|---|---|---|---|
| `--spatial-fast` | small things: buttons, switches, chips, icons | .6 | 800 | 350ms |
| `--spatial` | medium: list rise, avatars, sheets, menus | .8 | 380 | 500ms |
| `--spatial-slow` | full-screen / large moves | .8 | 200 | 650ms |
| `--effects-fast` / `--effects` / `--effects-slow` | colour, opacity, state layers | 1 | 3800 / 1600 / 800 | 150 / 200 / 300ms |

Rules: spatial = movement, size, shape (may overshoot). Effects = colour, opacity (never overshoot). Slides that must not bounce (swipe snap, content sliding under a bar) use `--ease` (`cubic-bezier(.2,0,0,1)`).
- Conversion: sample x(t) = 1 - e^(-z*w*t) * (cos(wd*t) + (z*w/wd) * sin(wd*t)), w = sqrt(k), wd = w*sqrt(1-z^2) (for z=1: 1-(1+w*t)e^(-w*t)), at 12-22 evenly spaced times over the duration, write as `linear(0,.084,...,1)`; use with the duration: `transition: border-radius 350ms linear(...)`. Values above 1 are the overshoot. Needs Chrome 113 / Safari 17.2 / Firefox 112; older browsers just skip the transition.
- Shape morph by radius: transition `border-radius` between two concrete lengths. Pill = `calc(var(--h)/2)`, not 999px: a 999px -> 12px transition spends nearly all its time clamped at the pill, then snaps at the end.
- Shape morph by clip-path: polygons with the **same number of points** interpolate. `r(t) = 1 + a*cos(n*t)`, scaled so max = 46%: `x = 50 + r*cos(t)`, `y = 50 + r*sin(t)` (48 points). Cookie n9 a.07, clover n4 a.16, flower n8 a.10, pentagon n5 a.12, sunny n12 a.05, scallop n6 a.09 (already in m3e.css as `--shape-*`). Make more with 10 lines of JS or node; keep 48 points. Transition `clip-path var(--spatial)`.
- Only the outline turns: put clip-path on the avatar box and keep text upright (don't rotate the box).
- Stagger entrance: `animation: rise var(--spatial) both; animation-delay: calc(var(--i) * 35ms)` with `--i` = index (set inline). Cap at ~12 items, then no delay.
- Press = shape morph + `scale(.9)` style squash only for tiny targets (swatches). Don't animate layout properties of big containers.
- Loader: 6 shapes x 650ms with one spring per step, one full turn per cycle (m3e uses 7 shapes, 4.55s).
- One-shot animation on click (a refresh icon's spin): add a class that runs a keyframe animation; to replay, remove it, read `el.offsetWidth`, add it again; remove it on `animationend`. A `:active` rotate only moves while the button is held and snaps back on release.
- Kill switch: `prefers-reduced-motion` removes every animation/transition (last rule in m3e.css).

## 3. Colour theming
- Roles used: surface, sc-low/sc/sc-high/sc-highest (surface containers), on-surface, on-surface-var, outline, outline-var, primary (+on, -cont, on-cont), secondary, tertiary (same set), error (same), inverse-surface/on-surface/primary. 27 CSS vars, short names (`-cont` = container, `sc` = surface-container, `-var` = variant).
- New scheme from a seed: `node scripts/theme.mjs '#2F6FD6'` prints `:root` + dark blocks. Default is SchemeTonalSpot (calm, always readable). `--expressive` uses SchemeExpressive (hue-shifted, livelier; check contrast). Library: `@material/material-color-utilities` **0.3.0**, auto-installed into `~/.cache/m3e-theme` on first run (0.4.0 fails to import on Node 24). `node scripts/check.mjs '#hex'` checks the 18 text/surface pairs (all >= 4.5 for the 5 seeds tried: amber, coral, plum, ocean, teal).
- Runtime switching (several themes): starter.html keeps `THEMES = {name:{seed,l:"hex,hex..",d:".."}}` + `ROLES` list and sets the vars on `<html>` inline; `data-theme` forces light/dark, none = follow the OS. Generate the table with theme.mjs `--json`.
- User-picked colour: `m3color.js` (material-color-utilities 0.3.0 bundled, source `scripts/m3color.entry.js`) gives `scheme(seed, dark)` -> `{role: "#hex"}` (same Tonal Spot output as theme.mjs) and `hueSeed(h)`. Tonal Spot keeps only the seed's hue, so the picker is one `<input type=range class=hue min=0 max=359>`; an "Advanced" hex box (starter.html) passes `scheme(hex, dark, true)` instead, which uses SchemeFidelity so the exact colour survives; don't use `<input type=color>` (a poor preset list on Firefox Android, found in practice). starter.html: preview on `input`, redraw on `change`, cache the result in localStorage so start-up never loads the module. It's an ES module: a page opened from `file://` can't import it (serve over http), and a single-file artifact has to inline it.
- Pairing: any `X` role text sits on `X`'s own colour (`on-primary` on `primary`); body text on `surface`/`sc*` uses `on-surface`; secondary text `on-surface-var`. Accent text on plain surfaces: `primary` (checked >= 4.5). Don't put `primary` text on `primary-cont`; use `on-primary-cont`.
- Pick the seed from the app's mood; the default theme uses amber `#D4881E`. Primary for the main action and hero titles, tertiary-cont for section tags, secondary-cont for chips/selected states.

## 4. Layout
- Window classes (M3): compact < 600, medium 600-839, expanded 840-1199, large 1200-1599, xl >= 1600. m3e.css uses breakpoints 600 (rail replaces bar) and 840 (two panes).
- Margins 16px on phones (24 from medium). Content `max-width: 1000px` centred (`.page`); reading text ~ 65ch; wide tools can use `max-width:none`.
- Canonical list-detail: `<div class="listdetail"><section class="list">..</section><section>detail</section></div>`: one pane < 840 (navigate between them), 360px list + detail from 840. Put `.page.with-rail` next to a `.rail`.
- Phone: `.appbar` top, `.navbar` bottom, one FAB (`.dock`) above it. Reserve `padding-bottom` ~120px for floating bars (`.page` does).
- Safe areas: use `env(safe-area-inset-*)` on fixed bars; the viewport meta needs `viewport-fit=cover`. Use `100dvh`, not `100vh`. Dialogs near inputs: top-aligned so the phone keyboard doesn't cover them.

## 5. Accessibility checklist
- Text contrast >= 4.5:1 (large text 3:1); `scripts/check.mjs` for a seed. UI parts (outlines, switch edge) >= 3:1.
- Every icon-only control has `aria-label`; toggles use `aria-pressed`, segmented/radio use `role=radio` + `aria-checked`, tabs `role=tab` + `aria-selected`, current nav `aria-current`, menus `aria-haspopup` / `aria-expanded`.
- Targets >= 48px (checkbox/radio have 48px hit areas; chips are 32px tall: give them spacing).
- Visible `:focus-visible` ring (global rule: 3px primary). Keyboard: native `<button>`, `<a>`, `<dialog>` (Esc closes) and `popover` already work; don't use clickable `<div>`.
- Never colour alone for state (selected also changes shape/check; errors also have text).
- `prefers-reduced-motion` honoured; no flashing; loader is decorative: add `role="status" aria-label="Loading"` when it stands alone.
- Zoom: don't disable pinch zoom; use rem/px that survive 200% text.

## 6. M3E signature moves (use at least three per app)
1. Shape morph on press and on select (buttons, chips, swatches, FAB, cards).
2. Springy overshoot on spatial motion (`--spatial*`), calm fades for colour.
3. Emphasized type: one `.hero` (800 weight, 125% width) per page, `.emph` titles, `.group` headings 750/115%.
4. Expressive polygon shapes for avatars, album art, empty-state blobs; morph on hover.
5. Wavy progress and the morphing loader instead of a grey spinner.
6. Asymmetric corners (list ends 16 / inner 8; section tags 12/28) and 2px gaps between connected items.
7. Staggered rise-in of list rows; icon pop when a swipe action arms.
8. Vibrant containers: FAB, toolbar and selected states in `primary-cont` / `secondary-cont`, filled primary for the one main action.
9. Floating toolbar and FAB menu rather than static button rows.
10. Big, bold, tinted headline over tonal surfaces: contrast of scale, not of decoration.

## 7. Restyling an existing app (through its custom CSS/JS hook)
- Recolour through the app's own palette variables (map them to role tokens) rather than restyling each element. Raise specificity with an attribute selector (`html[class]`) instead of `!important`.
- Target the app's stable hooks (semantic classes, ids). Utility classes (Tailwind) change between releases.
- Tailwind's reset sets `<dialog>` margin to 0, so a dialog sits top-left: add `dialog{margin:auto}`.
- A tooltip inside an `overflow:hidden` panel is clipped: put it below the target (`top:calc(100% + 4px);bottom:auto`).
- When a card grows extra content (stats, chips), the whole card opens the link, not just its title; clicks on the card's own buttons don't.
- A CDN in front (e.g. Cloudflare) caches `.js`/`.css`: bypass the cache for that host or version the URLs, or edits never show.

## 8. Icons and caching
- Long-cached files (icons, scripts): put a content hash in the link (`icon.png?v=<sha1 first 8>`), worked out at build or start-up, so a new file shows at once. A fixed link keeps the old icon for the whole cache time.
- An https page blocks `http://` images. An icon that must show while its own app is down (launchers, dashboards) or on https: embed it, `data:image/png;base64,...` (a 128px PNG cut to 32-64 colours is about 2-3 KB).
- App icon in M3E: keep the app's own logo, put it on an expressive shape (cookie, scallop) in `primary-cont` with the logo in `on-primary-cont`; show folds and overlaps with a deeper tone of the same hue, not outlines. SVG `clipPath` takes shapes only (no `<g>`): put the transform on the path.
