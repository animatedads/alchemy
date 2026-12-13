/* ood3d-web.js -- the page side of ood3d for ooDialog/WASM (window.__ood3d).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
 * Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.  CPL 1.0.
 *
 * One hidden WebGL2 canvas does all the drawing (one context, so one copy of
 * every mesh).  Each viewport is a 2D canvas laid over an ooDialog control;
 * present(vp) draws the scene into the hidden canvas at that viewport's size
 * and copies it across at once.  The overlay takes no pointer input: the
 * control under it gets the mouse, as any ooDialog control does.
 *
 * It finds a control's element through window.__ood (the ooDialog/WASM page
 * runtime): __ood.dialogs.get(key).ctrls.get(id).el.  That is read, never
 * changed, apart from making the element a positioning parent if it is static.
 *
 * Every function answers a string.  Faults are answered, never thrown:
 * "ERR <reason>".  Ood3dModule (the Emscripten factory) is defined after this
 * file in the same resource. */
(function () {
  'use strict';
  const W = window, D = document;
  if (W.__ood3d) return;
  const h = W.__ood3d = { version: '0.1.0', state: 'new', err: '', mod: null, glc: null, targets: new Map() };

  h.load = function () {
    if (h.state !== 'new') return h.state;
    if (typeof W.Ood3dModule !== 'function') { h.state = 'failed'; h.err = 'Ood3dModule is missing'; return h.state; }
    h.state = 'loading';
    const glc = h.glc = D.createElement('canvas');
    glc.id = 'ood3d-gl'; glc.width = 16; glc.height = 16;
    glc.style.cssText = 'position:fixed;left:-10000px;top:0;width:16px;height:16px;pointer-events:none';
    D.body.appendChild(glc);
    W.Ood3dModule({ canvas: glc, print: () => {}, printErr: (t) => { h.err = String(t); } }).then((m) => {
      h.mod = m;
      const ok = call('ood3d_web_init', '#ood3d-gl');
      if (ok === 1) h.state = 'ready';
      else { h.state = 'failed'; h.err = 'no WebGL2 context: ' + str(m._ood3d_lastlog()); }
    }).catch((e) => { h.state = 'failed'; h.err = String(e && e.message || e); });
    return h.state;
  };
  h.status = function () { return h.state + (h.err ? ' ' + h.err : ''); };

  /* A C function of the module with one string argument, given on the heap
     (a mesh can be far larger than the stack). */
  function call(name, s) {
    const m = h.mod, n = m.lengthBytesUTF8(s) + 1, p = m._malloc(n);
    m.stringToUTF8(s, p, n);
    try { return m['_' + name](p); } finally { m._free(p); }
  }
  function str(p) { return h.mod.UTF8ToString(p); }
  function ready() { return h.state === 'ready'; }

  function element(key, id) {
    const o = W.__ood;
    const dlg = o && o.dialogs.get(Number(key));
    const c = dlg && dlg.ctrls.get(Number(id));
    return c && c.el ? c.el : null;
  }

  /* Lay a viewport over control id of dialog key.  A viewport may be shown on
     several controls; a control shows one viewport. */
  h.attach = function (vp, key, id) {
    const el = element(key, id);
    if (!el) return 'ERR no control ' + id + ' in dialog ' + key;
    const name = key + '/' + id;
    h.detach(key, id);
    if (getComputedStyle(el).position === 'static') el.style.position = 'relative';
    const cv = D.createElement('canvas');
    cv.className = 'ood3d-view';
    cv.style.cssText = 'position:absolute;left:0;top:0;width:100%;height:100%;pointer-events:none;display:block';
    el.appendChild(cv);
    h.targets.set(name, { vp: Number(vp), el, cv, cx: cv.getContext('2d') });
    return '1';
  };
  h.detach = function (key, id) {
    const name = key + '/' + id, t = h.targets.get(name);
    if (!t) return '0';
    t.cv.remove(); h.targets.delete(name);
    return '1';
  };

  h.exec = function (batch) {
    if (!ready()) return 'ERR renderer ' + h.status();
    return str(call('ood3d_exec', String(batch)));
  };

  /* Draw viewport vp on every control that shows it.  Answers the count. */
  h.present = function (vp) {
    if (!ready()) return 'ERR renderer ' + h.status();
    const dpr = W.devicePixelRatio || 1;
    let n = 0;
    for (const [name, t] of h.targets) {
      if (t.vp !== Number(vp)) continue;
      if (!t.el.isConnected) {                  /* gone with its dialog: forget it; not shown yet: skip */
        const k = Number(name.split('/')[0]);
        if (!(W.__ood && W.__ood.dialogs.has(k))) h.targets.delete(name);
        continue;
      }
      const w = Math.max(1, Math.round(t.el.clientWidth * dpr)), ht = Math.max(1, Math.round(t.el.clientHeight * dpr));
      if (h.glc.width !== w || h.glc.height !== ht) { h.glc.width = w; h.glc.height = ht; }
      if (t.cv.width !== w || t.cv.height !== ht) { t.cv.width = w; t.cv.height = ht; }
      h.mod._ood3d_render(Number(vp), w, ht, 0);
      t.cx.clearRect(0, 0, w, ht);
      t.cx.drawImage(h.glc, 0, 0);
      n++;
    }
    return String(n);
  };

  /* One frame: the scene's changes, then each viewport named (blank-separated). */
  h.frame = function (batch, vps) {
    const e = batch ? h.exec(batch) : '';
    if (e.startsWith('ERR renderer')) return e;
    for (const vp of String(vps || '').split(/\s+/)) if (vp) h.present(vp);
    return e;
  };

  /* x, y in the control's client pixels; w, h its client size in the same units. */
  h.pick = function (vp, x, y, w, ht) {
    if (!ready()) return 'ERR renderer ' + h.status();
    const m = h.mod, p = m._ood3d_pick(Number(vp), Number(x), Number(y), Number(w), Number(ht));
    return str(p);
  };

  /* "r g b" of what control id of dialog key shows at its client x, y; "" if no view there. */
  h.pixel = function (key, id, x, y) {
    const t = h.targets.get(key + '/' + id);
    if (!t || !t.cv.width) return '';
    const dpr = W.devicePixelRatio || 1;
    const px = Math.min(t.cv.width - 1, Math.max(0, Math.round(Number(x) * dpr)));
    const py = Math.min(t.cv.height - 1, Math.max(0, Math.round(Number(y) * dpr)));
    const d = t.cx.getImageData(px, py, 1, 1).data;
    return d[0] + ' ' + d[1] + ' ' + d[2];
  };

  h.stats = function () { return ready() ? str(h.mod._ood3d_stats()) : 'ERR renderer ' + h.status(); };
})();
