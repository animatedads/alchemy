/* oodbridge.js -- between ooDialog's page runtime and native ooRexx on Android.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
 * Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.
 * This program and the accompanying materials are made available under the terms of the
 * Common Public License v1.0. A copy is at https://www.oorexx.org/license.html
 *
 * ooDialog/WASM's page runtime (oodialog-web.js, window.__ood) is used as it is: oodWeb.cls
 * carries it and hands it over the first time a dialog is made (load).  Rexx is not in this
 * page: js.cls sends each call as one line of JavaScript (call), and the page's events go to
 * the app (window.AndroidOod.event) or, where there is no app (a test in a browser), wait in
 * a list that the test takes them from (take).
 */
(function (W) {
  'use strict';
  if (W.__oodAndroid) return;
  const waiting = [];
  let names = null;                       // upper-case name -> the runtime's own spelling
  const A = W.__oodAndroid = {
    version: '0.1',
    // the runtime's source, from oodWeb.cls: evaluated in the page's own scope, once
    load(source) {
      if (!W.__ood) (0, eval)(String(source));
      A.hook();
      return W.__ood ? '1' : '0';
    },
    // the runtime's events come here, one record each: key, kind, id, code, extra (1F between;
    // the extra keeps its own separators)
    hook() {
      if (!W.__ood || A.hooked) return;
      A.hooked = true;
      names = null;
      W.__ood.setHandler(function (key, kind, id, code, extra) {
        A.post([key, kind, id, code, extra].join('\x1f'));
      });
    },
    post(record) {
      if (W.AndroidOod && W.AndroidOod.event) W.AndroidOod.event(record);
      else waiting.push(record);
    },
    take() { return waiting.length ? waiting.shift() : null; },
    // Rexx message names arrive in upper case: find the runtime's member whatever its case.
    // The runtime's members can come and go (a host may add dropPath, a test does), so a
    // name that is not in the list, or is in it but gone, is looked for afresh once.
    resolve(name) {
      if (!W.__ood) return null;
      if (Object.prototype.hasOwnProperty.call(W.__ood, name)) return name;
      const upper = String(name).toUpperCase();
      const list = () => {
        names = new Map();
        for (const key of Object.keys(W.__ood)) names.set(key.toUpperCase(), key);
      };
      if (names === null) list();
      let found = names.get(upper);
      if (found === undefined || !(found in W.__ood)) { list(); found = names.get(upper); }
      return found === undefined ? null : found;
    },
    kind(name) {
      const key = A.resolve(name);
      return key === null ? 'undefined' : typeof W.__ood[key];
    },
    // one call of the runtime.  The answer is text; an error is \x01 and its message.
    call(name, args) {
      try {
        const key = A.resolve(name);
        if (key === null || typeof W.__ood[key] !== 'function') return '\x01' + 'the page runtime has no function ' + name;
        const value = W.__ood[key].apply(W.__ood, args);
        return value === undefined || value === null ? '' : String(value);
      } catch (e) {
        return '\x01' + (e && e.message ? e.message : String(e));
      }
    },
    dialogs() { return W.__ood ? W.__ood.dialogs.size : 0; }
  };
})(window);

// A double tap is a double click.  A web view on a phone often sends two clicks and no
// dblclick; ooDialog programs wait for the dblclick (a list's row, a file dialog's folder).
// Two clicks on the same spot within 450 ms make one, unless the browser sent its own.
(function () {
  var last = { time: 0, x: 0, y: 0, target: null }, native = 0;
  document.addEventListener('dblclick', function (e) { if (e.isTrusted) native = Date.now(); }, true);
  document.addEventListener('click', function (e) {
    if (!e.isTrusted) return;
    var now = Date.now();
    var same = now - last.time < 450 && Math.abs(e.clientX - last.x) < 24 && Math.abs(e.clientY - last.y) < 24;
    if (same) {
      var target = e.target, x = e.clientX, y = e.clientY, sx = e.screenX, sy = e.screenY;
      last.time = 0;
      setTimeout(function () {
        if (Date.now() - native < 300) return;
        target.dispatchEvent(new MouseEvent('dblclick', { bubbles: true, cancelable: true, view: window, detail: 2,
          clientX: x, clientY: y, screenX: sx, screenY: sy, button: 0 }));
      }, 60);
    } else {
      last = { time: now, x: e.clientX, y: e.clientY, target: e.target };
    }
  }, true);
})();
