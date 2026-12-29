# M3E guide

Credits (MIT / Apache-2.0; ideas and numbers, code rewritten): matraic/m3e (MIT: springs, durations, loading-indicator shape cycle), appoxy/material (Apache-2.0, fork of Google's material-web: button group / split button / FAB menu ideas), beercss (MIT: compact-CSS ideas). Roboto Flex is OFL.

## 1. Components (class -> HTML). Icons: `<svg><use href="#i-add"/></svg>` (sprite in starter.html)

**Buttons**
- `<button class="btn filled|tonal|outlined|elevated">Label</button>`; plain `.btn` = text button. Icon first inside it.
- Sizes: `.xs` 32, default 40, `.m` 56, `.l` 96, `.xl` 136. Press morphs the pill to a small corner; selected rests at a slightly larger one. `.sq` = square that becomes a pill when selected. `.danger` for destructive.
- Toggle: `aria-pressed="true|false"` on any `.btn` or `.icon-btn`; one line of JS flips it. Each style has its own selected colours (filled: primary, tonal: secondary, outlined: inverse-surface, plain icon button: primary icon). Leave `aria-pressed` off buttons that aren't toggles: an unselected filled toggle is grey.
- Icon button: `<button class="icon-btn [filled|tonal|outlined]" aria-label="..."><svg>..</svg></button>`; `aria-pressed` toggles it.
- Button group: `<div class="btns">` of `.btn` (pressed one widens). Segmented/connected: `<div class="bgroup" role="radiogroup"><button role="radio" aria-checked="true">..` (selected = pill + check icon); as tabs use `role="tablist"` + `aria-selected`. `.bgroup.stacked` = 64px with the icon over a short label, icons always shown; for independent on/off options give each button `aria-pressed` and drop the radio roles.
- Split: `<div class="split"><button class="btn filled">Save</button><button class="btn filled" aria-expanded="false" aria-label="More"><svg>chevron</svg></button></div>`.

**FAB**
- `<button class="fab dock" aria-label="Add"><svg/></button>`; extended = add `<span>Text</span>`; `.sm` `.m` `.lg` `.filled` `.tertiary`. `.dock` = fixed bottom-right and clears a `.navbar` by itself.
- FAB menu: `<div class="fabmenu"><div class="items"><button class="btn tonal m" style="--i:0">..</button>...</div><button class="fab filled" aria-expanded="false">..</button></div>`. JS: toggle `aria-expanded` on the fab; the items fan out by CSS.

**Chips and labels**: `<button class="chip" aria-pressed="false">` (filter), `<span class="chip tag">`, `<span class="label-pill">Chorus</span>` (asymmetric corners).

**Text field**: `<label class="tf [outlined] [bad]"><input placeholder=" "><span>Label</span><small>Helper</small></label>`. The `placeholder=" "` (a space) is required for the floating label. `<textarea>` works the same.

**Slider**: `<input type="range" class="slider">` (M3E: thick track, bar handle that narrows when held). Fill: m3e.js, or `style="--v:60%"`. On a non-surface background set `--slider-bg` to it.

**Selection**: `<input class="switch" type="checkbox" role="switch">`, `<input class="check" type="checkbox">`, `<input class="radio" type="radio" name="g">`. Row with label: `<label class="opt"><input class="check" type="checkbox"><span>Text</span></label>`.

**Progress**
- `<div class="bar" style="--p:60%"><i></i></div>`; `.ind` = indeterminate. On a card or dialog set `--bar-bg` to its colour (the 4px gap is drawn in it). Wavy (M3E signature): `<div class="bar wavy" style="--p:60%" role="progressbar"></div>`; m3e.js draws the wave as an SVG path (round ends, grows in from flat and flattens at the end, flat under reduced motion) and follows `--p`, so update the style, don't re-create the bar. Bars added after load: `m3e.wavy(bar)`. To creep smoothly between polls, animate `--p` yourself (rAF).
- `<div class="loader"></div>` = M3E loading indicator (morphs between 6 shapes while turning; `.sm`). `<div class="ring"></div>` = plain spinner. Use `.loader` for waits over ~1s.

**Navigation**
- `<nav class="navbar compact-only"><a class="navi" aria-current="page"><span class="ind"><svg/></span>Home</a>..</nav>` for phones; same markup as `<nav class="rail wide-only">` for >=600px. Selected = `aria-current`. The bar is 80px tall (`--nb`).
  - 3 to 5 main pages, each with its own URL hash (Back works) and its own big title. Theme, account, bug report and the like are rows on a Settings page, not buttons on the first screen. Hide it (`hidden`) only where a `.toolbar` or full-screen content needs the space; other pages with a Back arrow keep it, with their parent tab marked.
  - Fixed things of your own at the bottom: add `var(--nb,0px)` to their `bottom`. Tapping the current tab scrolls to the top; another tab opens at its top. Don't give an element the same id as a page's hash: the browser scrolls to it.
  - Give every tab a moving icon (`.anim`, section 2). A plain `<svg>` still bounces when tapped, but doesn't fill.
- Tabs: `<div class="tabs" role="tablist"><button role="tab" aria-selected="true">..`. App bar: `<header class="appbar"><h1>Title</h1><button class="icon-btn">..</header>`; add class `scrolled` on scroll for the tone shift. Big page title that moves into the bar: show the bar's title when `big.getBoundingClientRect().bottom <= appbar.offsetHeight`, not after a fixed distance (a short page may never scroll that far).

**Lists, cards, avatars**
- `<div class="list"><a class="li" style="--i:0"><span class="avatar shape-cookie">A</span><span class="txt"><b>Title</b><small>Sub</small></span></a>..</div>`. `--i` = stagger index (35ms each). `.quiet` on a parent disables the rise. Tappable rows round up on press; the open one gets `aria-current` (or `aria-selected`).
- Swipe row: `.swipe > .act.fav + .act.del + .li`; `m3e.swipe(row, {right, left})` (m3e.js). A gesture the browser cancels never acts. Delete with `m3e.remove(row)`: collapses + snackbar Undo.
- Reorder: put `<button class="grip">` (drag icon) last in each `.li`; `m3e.reorder(list, (from, to) => save())`. Drag, or Up/Down arrow keys on the grip. Rows can be any height; dragging near the top or bottom edge auto-scrolls the page (or the scrollable parent). Lifted row rounds + rises, others spring aside.
- Action cards, for a sheet or page of things to do: `<div class="tiles"><button class="tile main sl"><span class="avatar shape-cookie"><svg/></span><span><b>Play along</b><small>Hint</small></span></button><button class="tile sl">..</button><button class="tile t2 sl">..</button><button class="tile t3 sl">..</button></div>`: one `.main` across the top, then rows of three, each icon in its own shape. `--i` staggers them.
- Card: `.card [elevated|filled|outlined]` (as `<a>` it gets press morph). Group heading: `<div class="group">`. Divider `<hr>`.
- Avatar shapes: `.shape-cookie|clover|flower|pentagon|sunny|scallop`; hover morphs to `--shape-to` (default flower). Any element: `.shaped` + `--shape`. Art in a shape: `<div class="avatar" style="width:104px;height:104px"><img src=..></div>`.

**Overlays**
- Dialog: `<dialog id=d><h3>Title</h3><p>Text</p><form method="dialog" class="actions"><button class="btn">Cancel</button><button class="btn filled">OK</button></form></dialog>`; `d.showModal()`. With m3e.js it animates out however it closes, focus starts on the title and the title names it; to hold it open on Esc (unsaved text), `preventDefault()` its `cancel` event before the first `showModal()`. `.top` = near the top (use it when it has a text field: the keyboard never covers it). `.sheet` = bottom sheet (start with `<div class="handle">`; m3e.js closes it when pulled down or on a tap outside, no code of your own), `.full` = full screen.
- Menu: `<button popovertarget="m">` + `<div class="menu" id="m" popover><button role="menuitem">..</button></div>`. Pick-one: `role="menuitemradio"` + `aria-checked`. Delete goes last, after an `<hr>`.
- Snackbar: `m3e.snack("Saved", undoFn?)` (m3e.js makes the element; Undo shown when undoFn given). Every delete/move gets one. It shows above an open dialog too.
- Tooltip: `<span class="tip" data-tip="Text"><button..></span>`. Badge: `<span class="has-badge"><span class="badge">3</span></span>` (`.dot` for a plain dot).
- Floating toolbar: `.toolbar` (`.surface` for the quiet version) with `.icon-btn`, `.val`, `.vdiv` inside. Empty state: `.state > .blob + h3 + p + .row`; `.state.bad` for errors.
- Utilities: `.page`, `.stack` (column, 16px gap), `.row` (wrap row), `.grow`, `.muted`, `.err`, `.hero`, type classes, `.compact-only`, `.wide-only`, `[hidden]`.

## 2. Motion
Source: Compose Material 3 expressive MotionScheme (verified 2026-12-10 against AndroidX `material3/tokens/ExpressiveMotionTokens.kt`; durations not in that source, unverified). Durations via matraic/m3e (M3 motion spec "Convert springs to curves"). appoxy/material uses cubic-bezier approximations (`.22,1.25,.36,1` for spatial) instead.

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
- Things leaving (dialogs) use `--ease-exit` and are quicker than their entrance.
- Loader: 6 shapes x 650ms with one spring per step, a full turn every 4666ms (Compose has the same timing with 7 shapes).
- **Moving icons** (needs m3e.js): an outline that fills when selected and moves once when tapped, as in the Play Store. Use them for tabs and for toggles (`aria-pressed`, `aria-checked`), one per action, not for every icon on a page. The svg must be a direct child of the button, or of `.ind` in a `.navi`.
  - Any solid sprite icon, nothing to draw: `<svg class="anim"><use class="ln" href="#i-heart"/><use class="fill" href="#i-heart"/></svg>`: it fills from the middle and bounces.
  - With its own movement: draw the parts in place (copy music, list, clock and gear from starter.html). `.ln` = outline, `.fill` = the solid part that grows, `.flood` = fills in place (a shape with a hole), `.cut` = a line on top of the fill. Wrap or mark what moves: `.swing` (notes, bells, anything that hangs), `.draw` with `--i` (lines, lists, charts), `.turn` with `--from` (clocks, gears, refresh; a symmetrical shape starts a whole number of its steps back). `--o:10px 17px` on the svg = the pivot.
  - A `.cut` line takes the colour behind the icon: set `--cut` on the button when that isn't `--surface` (tabs do it themselves).
  - It plays on the tap that selects, never on load, on Back or when switching off. Outline to filled, the pill and the springs are Material's; the movements are our own (Google publishes no set).
- One-shot animation on click (a refresh icon's spin): add a class that runs a keyframe animation; to replay, remove it, read `el.offsetWidth`, add it again; remove it on `animationend`. A `:active` rotate only moves while the button is held and snaps back on release.
- Centre anything that pops in with `translate:-50%`, not `transform`: `pop` animates `transform`, so a transform-centred box slides in from the side. A sheet on a spring lifts off the edge for a moment; `.sheet` fills that gap with a solid shadow below it.
- Kill switch: `prefers-reduced-motion` removes every animation/transition (last rule in m3e.css).

## 3. Colour theming
- Roles used: surface, sc-low/sc/sc-high/sc-highest (surface containers), on-surface, on-surface-var, outline, outline-var, primary (+on, -cont, on-cont), secondary, tertiary (same set), error (same), inverse-surface/on-surface/primary. 28 CSS vars, short names (`-cont` = container, `sc` = surface-container, `-var` = variant).
- New scheme from a seed: `node scripts/theme.mjs '#2F6FD6'` prints `:root` + dark blocks. Default is SchemeTonalSpot (calm, always readable). `--expressive` uses SchemeExpressive (hue-shifted, livelier; check contrast). Library: `@material/material-color-utilities` **0.3.0**, auto-installed into `~/.cache/m3e-theme` on first run (0.4.0 fails to import on Node 24). `node scripts/check.mjs '#hex'` checks the 22 text/surface pairs (all >= 4.5 for the 7 presets in starter.html).
- Runtime switching (several themes): starter.html keeps `THEMES = {name:{seed,l:"hex,hex..",d:".."}}` + `ROLES` list in `<head>` (so a saved theme is there at the first paint) and sets the vars on `<html>` inline; `data-theme` forces light/dark, none = follow the OS. Generate the table with theme.mjs `--json`.
- User-picked colour: `m3color.js` (material-color-utilities 0.3.0 bundled, source `scripts/m3color.entry.js`) gives `scheme(seed, dark)` -> `{role: "#hex"}` (same Tonal Spot output as theme.mjs) and `hueSeed(h)`. Tonal Spot keeps only the seed's hue, so the picker is one `<input type=range class=hue min=0 max=359>`; an "Advanced" hex box (starter.html) passes `scheme(hex, dark, true)` instead, which uses SchemeFidelity so the exact colour survives; don't use `<input type=color>` (a poor preset list on Firefox Android, found in practice). starter.html: preview on `input`, redraw on `change`, cache the result in localStorage so start-up never loads the module. It's an ES module: a page opened from `file://` can't import it (serve over http), and a single-file artifact has to inline it.
- Pairing: any `X` role text sits on `X`'s own colour (`on-primary` on `primary`); body text on `surface`/`sc*` uses `on-surface`; secondary text `on-surface-var`. Accent text on plain surfaces: `primary` (checked >= 4.5). Don't put `primary` text on `primary-cont`; use `on-primary-cont`.
- Pick the seed from the app's mood; the default theme is Ocean `#2F6FD6`. Primary for the main action and hero titles, tertiary-cont for section tags, secondary-cont for chips/selected states.

## 4. Layout
- Window classes (M3): compact < 600, medium 600-839, expanded 840-1199, large 1200-1599, xl >= 1600. m3e.css uses breakpoints 600 (rail replaces bar) and 840 (two panes).
- Margins 16px on phones (24 from medium). Content `max-width: 1000px` centred (`.page`); reading text ~ 65ch; wide tools can use `max-width:none`.
- Canonical list-detail: `<div class="listdetail"><section class="list">..</section><section>detail</section></div>`: one pane < 840 (navigate between them), 360px list + detail from 840. Put `.page.with-rail` next to a `.rail`.
- Phone: `.appbar` top, `.navbar` bottom, one FAB (`.dock`) above it. `.page` reserves room for all of them.
- Wide screens, use the space (from a chord-sheet app's tablet and laptop layouts):
  - Short rows: `<div class="list two">` puts them two across from 700px. Not for a list you drag to reorder. Groups of uneven length (one heading per artist): CSS `columns:2` with `break-inside:avoid` on each group, and `padding-top`, not `margin-top`, on the group (a margin vanishes at the top of the second column only).
  - Keep the rail on detail pages too (mark the tab they belong to with `aria-current="true"`), and hide it in full-screen views.
  - A side pane that takes room from the main content needs a button to hide it (`aria-pressed`), remembered per device. Only show it where the main part keeps ~600px. Items in it use `location.replace`, so Back leaves the pair instead of stepping through every item.
  - Long text in columns: columns taller than the screen make people scroll back up. Split it into blocks no taller than the screen, each with its own columns, with a divider between. Column width in `em` of the text, so bigger text gets fewer columns.
  - Something of your own that is fixed and centred: `left:var(--mid,50%)`, the middle of the space beside the rail.
  - Portrait and landscape: go by width, not device. After re-laying out on `resize`, scroll the line being read back into view, and ignore resizes where `documentElement.clientWidth/clientHeight` didn't change (a phone's address bar sliding away).
- Safe areas: use `env(safe-area-inset-*)` on fixed bars; the viewport meta needs `viewport-fit=cover`. Use `100dvh`, not `100vh`. Dialogs with inputs: `.top`, and `interactive-widget=resizes-content` in the viewport meta, so the phone keyboard doesn't cover them.

## 5. Accessibility checklist
- Text contrast >= 4.5:1 (large text 3:1); `scripts/check.mjs` for a seed. UI parts that carry meaning (field outlines, switch edge) >= 3:1; button and chip outlines are decoration (`--outline-var`, as in the spec).
- Every icon-only control has `aria-label`; toggles use `aria-pressed`, segmented/radio use `role=radio` + `aria-checked`, tabs `role=tab` + `aria-selected`, current nav `aria-current`, menus `aria-haspopup` / `aria-expanded`.
- Targets >= 48px (checkbox/radio have 48px hit areas; buttons, icon buttons (40px, as in the spec), chips and the small FAB have an invisible 48px hit area: don't set `overflow:hidden` on them, and keep 16px between stacked rows of chips).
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
10. Icons that fill and move when their tab or toggle is tapped (`.anim`).
11. Big, bold, tinted headline over tonal surfaces: contrast of scale, not of decoration.

A grid of equal grey boxes is plain Material, not Expressive. Rank it: one big `.main` card in `primary`, a few colour cards with shaped icons, options as a joined group, whole modes as rows with a switch. Things you do and ways it looks get different parts.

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

## 9. On-purpose differences from the spec
Sizes, corners and colours were checked on 2026-12-22 against AndroidX `compose/material3/.../tokens/*.kt` (the readable source of truth for M3E numbers). These differ by choice, tested in a real app; don't "fix" them:
- Lists: filled rows (`--sc`) with 8px inner corners (spec: 4px on `surface`), titles weight 500, avatars 44px in `secondary-cont`.
- Navigation bar: 80px tall, 12px above the pill and 16px under the label (spec: 64px, 6px each; it felt cramped on a real phone).
- Connected group (`.bgroup`): 40px tall as in the spec, 12px inner corners, selected in `secondary-cont` (spec: 8px, primary).
- Type: heavier and wider than the spec's emphasized styles (`.hero`, `.group`, `.emph`).
- Dialog titles are centred with or without an icon; the shape set and loader use our own 48-point polygons.
