// m3e.js: optional behaviours for m3e.css (no dependencies). Load with a script tag (src="m3e.js") or paste it inline.
//   every <dialog>                      animates out (close(), Esc, form method=dialog), starts on its title, is named by it. To keep one
//                                       open on Esc (unsaved text), preventDefault() its "cancel" event before the first showModal()
//   <dialog class="sheet">              also closes when pulled down (finger: anywhere it isn't scrolled; mouse: handle and title) or on a tap outside it
//   m3e.snack(text, undoFn?)            snackbar; with undoFn it shows Undo and stays 6 s. Sits above an open dialog
//   m3e.swipe(row, {right, left})       .swipe row: drag .li sideways past 35% (or flick) to run right()/left()
//   m3e.remove(row, text?)              collapse a row away, snackbar with Undo that puts it back
//   <svg class="anim">                  moving icon: plays once when tapped; plain icons in a .navi bounce
//   .slider inputs: fill (--v) kept in sync automatically
//   .bar.wavy progress: drawn automatically; bars added later: m3e.wavy(bar). Set its style --p and the wave follows
//   m3e.reorder(list, onMove?)          drag rows (any height) by their .grip, with auto-scroll (or Up/Down on it); onMove(from, to)
const m3e = (() => {
  const calm = () => matchMedia("(prefers-reduced-motion: reduce)").matches;
  const buzz = () => navigator.vibrate?.(10);

  let sn, snT;
  function snack(text, undo) {
    if (!sn) { sn = document.createElement("div"); sn.className = "snack"; sn.setAttribute("role", "status"); sn.popover = "manual"; document.body.append(sn); }
    const t = document.createElement("span"); t.textContent = text; sn.replaceChildren(t);
    const hide = () => { sn.hidden = true; };
    if (undo) { const b = document.createElement("button"); b.className = "btn"; b.type = "button"; b.textContent = "Undo"; b.onclick = () => { hide(); undo(); }; sn.append(b); }
    sn.hidden = false;
    if (sn.showPopover) {   // top layer, above any open dialog; moved inside that dialog, or the modal would make Undo untappable
      if (sn.matches(":popover-open")) sn.hidePopover();
      const host = [...document.querySelectorAll("dialog:modal:not(.closing)")].pop() || document.body; if (sn.parentNode !== host) host.append(sn);
      sn.showPopover();
    }
    sn.style.animation = "none"; void sn.offsetWidth; sn.style.animation = "";  // replay the pop on every call
    clearTimeout(snT); snT = setTimeout(hide, undo ? 6000 : 4000);
  }

  // Bottom sheets: pull down or tap outside to close. Asks through "cancel", so a sheet held open on Esc is held open here too.
  function pull(d) {
    let y0 = null, t0 = 0, dy = 0, on = false;
    const at = e => e.clientY - d.getBoundingClientRect().top, leave = () => { d.dispatchEvent(new Event("cancel", { cancelable: true })); return !d.open || !!d._out; };
    d.addEventListener("pointerdown", e => { on = false; dy = 0; const y = at(e); y0 = e.isPrimary && !e.button && y >= 0 && d.scrollTop <= 0 && !e.target.closest("input,textarea,select") && (y < 56 || e.pointerType !== "mouse") ? e.clientY : null; });
    d.addEventListener("pointermove", e => {
      if (y0 == null) return;
      if (!on) {
        if (Math.abs(e.clientY - y0) < 8) return;
        if (e.clientY < y0) { y0 = null; return; }   // upwards: that's scrolling
        on = true; y0 = e.clientY; t0 = e.timeStamp; d.setPointerCapture(e.pointerId); d.style.transition = "none";   // re-anchor: no 8px jump
      }
      dy = Math.max(0, e.clientY - y0); d.style.translate = `0 ${dy}px`;   // translate, not transform: the closing animation then carries on from here
    });
    const end = e => {
      if (y0 == null) return; y0 = null; if (!on) return;
      setTimeout(() => on = false, 50);   // the click that ends a pull isn't a tap
      if (e.type === "pointerup" && (dy > Math.min(120, d.offsetHeight * .3) || dy > 40 && dy / Math.max(1, e.timeStamp - t0) > .5) && leave()) return;
      d.style.transition = "translate var(--effects)"; d.style.translate = "";
    };
    addEventListener("pointerup", end); addEventListener("pointercancel", end);
    d.addEventListener("touchmove", e => { if (on) e.preventDefault(); }, { passive: false });
    d.addEventListener("click", e => { if (on) { e.stopPropagation(); e.preventDefault(); } else if (e.target === d && at(e) < 0) leave(); }, true);   // by position: a tap on the sheet's own padding has the same target as the scrim
    d.addEventListener("close", () => { d.style.translate = ""; });
  }

  // Dialogs animate out: close() plays .closing first, then really closes (Firefox lacks CSS overlay exit transitions)
  { const P = HTMLDialogElement.prototype, close = P.close, show = P.showModal, ready = new WeakSet();
    P.close = function (...v) {   // v: the optional return value
      if (!this.open || this._out) return; if (calm()) return close.apply(this, v);
      this.classList.add("closing");
      const end = e => e.target === this && done(), done = () => {
        this.removeEventListener("animationend", end); if (this._out !== done) return; this._out = null; this.classList.remove("closing"); close.apply(this, v); };
      this._out = done; this.addEventListener("animationend", end); setTimeout(done, 400);   // fallback if no animation runs
    };
    P.showModal = function () {
      if (this._out) { this._out = null; this.classList.remove("closing"); return; }   // reopened mid-close: stay open
      const h = this.querySelector("h3,h4");
      if (!ready.has(this)) { ready.add(this);
        this.addEventListener("cancel", e => { if (e.target === this && !e.defaultPrevented) { e.preventDefault(); this.close(); } });
        this.addEventListener("submit", e => { if ((e.submitter?.getAttribute("formmethod") || e.target.getAttribute("method"))?.toLowerCase() === "dialog" && !e.defaultPrevented) { e.preventDefault(); this.close(...(e.submitter?.hasAttribute("value") ? [e.submitter.value] : [])); } });
        if (this.matches(".sheet")) pull(this);
        if (h && !this.matches("[aria-label],[aria-labelledby]")) { h.id ||= "dlg-" + Math.random().toString(36).slice(2); this.setAttribute("aria-labelledby", h.id); }
      }
      show.call(this);
      if (h && document.activeElement?.tagName === "BUTTON" && !document.activeElement.autofocus) { h.tabIndex = -1; h.focus(); }   // start on the title, not a ringed first button
    };
  }

  function remove(row, text = "Deleted") {
    const parent = row.parentNode, next = row.nextSibling, h = row.offsetHeight;
    const gone = () => { row.remove(); row.style.height = row.style.transition = ""; };
    if (calm()) gone(); else {
      row.style.height = h + "px"; row.style.overflow = "hidden"; void row.offsetHeight;
      row.style.transition = "height 250ms cubic-bezier(.2,0,0,1), opacity 200ms"; row.style.height = "0px"; row.style.opacity = "0";
      setTimeout(gone, 260);
    }
    snack(text, () => { row.style.opacity = row.style.overflow = ""; const li = row.querySelector(".li") || row; li.style.transform = "";
      parent.insertBefore(row, next && next.parentNode === parent ? next : null); li.style.animation = "none"; void li.offsetWidth; li.style.animation = "rise var(--spatial) both"; });
  }

  function swipe(row, { right, left } = {}) {
    const li = row.querySelector(".li"), fav = row.querySelector(".fav"), del = row.querySelector(".del");
    let sx, sy, st, dx = 0, mode = null, armed = false;
    li.addEventListener("pointerdown", e => { if (e.target.closest(".grip")) return; sx = e.clientX; sy = e.clientY; st = e.timeStamp; dx = 0; mode = "?"; li.classList.remove("snap"); });
    li.addEventListener("pointermove", e => {
      if (!mode) return; const mx = e.clientX - sx, my = e.clientY - sy;
      if (mode === "?" && Math.hypot(mx, my) > 8) { mode = Math.abs(mx) > Math.abs(my) && (mx > 0 ? right : left) ? "h" : null; if (mode) { li.setPointerCapture(e.pointerId); sx = e.clientX; st = e.timeStamp; } }   // re-anchor: no 8px jump
      if (mode !== "h") return;
      dx = e.clientX - sx; if ((dx > 0 && !right) || (dx < 0 && !left)) dx = 0;
      li.style.transform = `translateX(${dx}px)`; if (fav) fav.style.opacity = dx > 0 ? 1 : 0; if (del) del.style.opacity = dx < 0 ? 1 : 0;
      const now = Math.abs(dx) > row.clientWidth * .35; if (now !== armed) { armed = now; (dx > 0 ? fav : del)?.classList.toggle("armed", armed); if (armed) buzz(); }
    });
    const end = e => {
      if (mode === "h") {
        const flick = Math.abs(dx) > 48 && Math.abs(dx) / Math.max(1, e.timeStamp - st) > .6, go = e.type === "pointerup" && (armed || flick),   // pointercancel = the browser took over: put it back, never act
          dir = dx > 0 ? right : left;
        const stop = ev => ev.preventDefault(); li.addEventListener("click", stop, { once: true, capture: true });
        setTimeout(() => li.removeEventListener("click", stop, true), 50);  // eat only the click this swipe makes, not the next real tap
        li.classList.add("snap");
        if (go && dir === left) { li.style.transform = "translateX(-100%)"; setTimeout(() => left(row), calm() ? 0 : 200); }
        else { li.style.transform = ""; if (go) dir(row); }
        setTimeout(() => { if (fav) fav.style.opacity = 0; if (del) del.style.opacity = 0; fav?.classList.remove("armed"); del?.classList.remove("armed"); }, 300);
        armed = false;
      }
      mode = null;
    };
    li.addEventListener("pointerup", end); li.addEventListener("pointercancel", end);
    li.addEventListener("touchmove", e => { if (mode === "h") e.preventDefault(); }, { passive: false });   // a sideways swipe owns the finger: vertical drift can't start a scroll
  }

  // Rows may differ in height. Drag auto-scrolls the page (or the nearest scrollable parent) near the top/bottom edge.
  function reorder(list, onMove) {
    const rows = () => [...list.children];
    const scroller = () => { for (let p = list.parentElement; p && p !== document.body; p = p.parentElement) if (/auto|scroll/.test(getComputedStyle(p).overflowY) && p.scrollHeight > p.clientHeight) return p; return document.scrollingElement; };
    // FLIP: remember where every row is, run the DOM change, then spring each row that moved from its old spot to its new one
    const flip = change => {
      const rs = rows(), before = rs.map(r => r.getBoundingClientRect().top);
      change();
      if (calm()) return;
      rs.forEach((r, i) => {
        const d = before[i] - r.getBoundingClientRect().top; if (!d) return;
        r.style.transform = `translateY(${d}px)`; void r.offsetWidth;
        r.classList.add("settle"); r.style.transform = "";
        setTimeout(() => r.classList.remove("settle"), 500);
      });
    };
    const move = (row, from, to) => { const rs = rows(); list.insertBefore(row, to > from ? rs[to].nextSibling : rs[to]); onMove?.(from, to); };
    list.addEventListener("pointerdown", e => {
      const g = e.target.closest(".grip"); if (!g || !list.contains(g)) return;
      e.preventDefault(); e.stopPropagation(); try { g.setPointerCapture(e.pointerId); } catch {}
      const rs = rows(), row = rs.find(r => r.contains(g)), from = rs.indexOf(row), sc = scroller(), s0 = sc.scrollTop, sy = e.clientY;
      rs.forEach(r => { r.classList.remove("settle"); r.style.transition = "none"; r.style.transform = ""; r.style.animation = "none"; });   // grabbed mid-settle: end it so rows measure true; the entrance must not replay after the move
      const box = rs.map(r => { const b = r.getBoundingClientRect(); return { top: b.top + s0, h: b.height }; });   // page coordinates at drag start
      const gap = rs.length > 1 ? Math.abs(box[1].top - box[0].top) - box[0].h : 0, me = box[from];
      rs.forEach(r => r.style.transition = "");
      let cy = sy, to = from, dy = 0, raf;
      list.classList.add("sorting"); row.classList.add("dragging"); buzz();
      const place = () => {
        const lo = box[0].top - me.top, hi = box[box.length - 1].top + box[box.length - 1].h - me.h - me.top, raw = cy - sy + sc.scrollTop - s0;
        dy = Math.max(lo, Math.min(hi, raw));
        row.style.transform = `translateY(${dy}px)`;
        const mid = me.top + dy + me.h / 2; let t = from;   // target slot: the dragged row's centre against the other rows' midpoints
        box.forEach((b, i) => { const m = b.top + b.h / 2; if (i > from && mid > m) t = Math.max(t, i); if (i < from && mid < m) t = Math.min(t, i); });
        if (raw <= lo) t = 0; else if (raw >= hi) t = box.length - 1;   // dragged past either end of the list
        if (t !== to) { to = t; buzz(); }
        const shift = me.h + gap;
        rs.forEach((r, i) => { if (r !== row) r.style.transform = from < i && i <= to ? `translateY(${-shift}px)` : to <= i && i < from ? `translateY(${shift}px)` : ""; });
      };
      // a sticky/fixed bar over the top (app bar, tabs) hides rows: the scroll zone starts below it (measured once per drag)
      const barH = Math.max(0, ...document.elementsFromPoint(innerWidth / 2, 1).filter(el => !el.contains(list) && /sticky|fixed/.test(getComputedStyle(el).position)).map(el => el.getBoundingClientRect().bottom));
      const tick = () => {   // auto-scroll when the pointer is within 64px of the visible top (below any top bar) or bottom of the scroll area
        const r = sc === document.scrollingElement ? { top: barH, bottom: innerHeight } : sc.getBoundingClientRect();
        const top = Math.max(0, r.top), bottom = Math.min(innerHeight, r.bottom);
        const v = cy < top + 64 ? -(top + 64 - cy) : cy > bottom - 64 ? cy - (bottom - 64) : 0;
        if (v) sc.scrollTop += Math.max(-20, Math.min(20, v / 3));
        place(); raf = requestAnimationFrame(tick);
      };
      const mv = ev => { cy = ev.clientY; place(); };
      const up = () => {
        g.removeEventListener("pointermove", mv); g.removeEventListener("pointerup", up); g.removeEventListener("pointercancel", up); cancelAnimationFrame(raf);
        flip(() => {
          list.classList.remove("sorting"); rs.forEach(r => r.style.transform = ""); row.classList.remove("dragging");
          if (to !== from) move(row, from, to);
        });
      };
      g.addEventListener("pointermove", mv); g.addEventListener("pointerup", up); g.addEventListener("pointercancel", up);
      place(); raf = requestAnimationFrame(tick);
    });
    list.addEventListener("keydown", e => {   // keyboard: Up/Down on a focused grip
      const g = e.target.closest(".grip"); if (!g || !/^Arrow(Up|Down)$/.test(e.key)) return;
      e.preventDefault(); const rs = rows(), row = rs.find(r => r.contains(g)), from = rs.indexOf(row), to = from + (e.key === "ArrowUp" ? -1 : 1);
      if (to < 0 || to >= rs.length) return;
      flip(() => move(row, from, to)); g.focus();
    });
  }

  // M3E wavy progress as an SVG path: 40px wavelength, 3px amplitude ramping in over the first 10% and out over the last 5%, travels right, round ends.
  // Reads the bar's inline --p every frame; stops once the bar has been out of the page for a second.
  function wavy(b) {
    if (b._wavy) return; b._wavy = true;
    const s = document.createElementNS("http://www.w3.org/2000/svg", "svg"), path = document.createElementNS(s.namespaceURI, "path");
    s.setAttribute("aria-hidden", "true"); s.append(path); b.append(s);
    let gone = 0;
    const frame = now => {
      if (!b.isConnected) { gone ||= now; if (now - gone > 1000) { b._wavy = false; s.remove(); return; } } else gone = 0;
      const q = Math.min(1, Math.max(0, parseFloat(b.style.getPropertyValue("--p")) / 100 || 0)), still = calm();
      const w = b.clientWidth * q, amp = still ? 0 : 3 * Math.min(1, q / .1, (1 - q) / .05), ph = still ? 0 : now / 1000 * 2 * Math.PI;
      const y = x => (5 + amp * Math.sin(x / 40 * 2 * Math.PI - ph)).toFixed(2), end = Math.max(2, w - 2);
      let d = "M2 " + y(2); for (let x = 4; x < end; x += 2) d += "L" + x + " " + y(x);
      path.setAttribute("d", w < 4 ? "" : d + "L" + end.toFixed(1) + " " + y(end));
      requestAnimationFrame(frame);
    };
    requestAnimationFrame(frame);
  }

  // moving icons: a tap that selects a tab or toggle (or any tap on a plain button) plays its icon once. Capture phase: before the app changes what is selected
  document.addEventListener("click", e => {
    const b = e.target.closest?.(".navi,button,a"); if (!b || !b.matches(".navi,:has(>.anim)")) return;
    if (b.matches("[aria-current],[aria-pressed=true],[aria-checked=true],[aria-selected=true]")) return;
    b.classList.remove("go"); void b.offsetWidth; b.classList.add("go");
    clearTimeout(b._go); b._go = setTimeout(() => b.classList.remove("go"), 900);   // off again, or a bar that was hidden replays it when it comes back
  }, true);

  // .slider fill: --v follows the value (also for sliders added later, on first input)
  const fill = s => s.style.setProperty("--v", (s.value - (s.min || 0)) / ((s.max || 100) - (s.min || 0)) * 100 + "%");
  document.addEventListener("input", e => { if (e.target.matches?.(".slider")) fill(e.target); });
  const init = () => { document.querySelectorAll(".slider").forEach(fill); document.querySelectorAll(".bar.wavy").forEach(wavy); };
  document.readyState === "loading" ? document.addEventListener("DOMContentLoaded", init) : init();

  return { snack, swipe, remove, reorder, wavy };
})();
