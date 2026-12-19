/* Cornerman Teach: the Teach panel injected into each page of the teach window.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026.
 * Runs in an isolated world ("cornermanTeach"): the page's own scripts can neither see this
 * code nor call the binding, so a page cannot forge capture events. It never reads the value
 * of a password, one-time-code or card field, and sends free text only when the user presses
 * "Keep last value". The Java client applies the same rules again. */
(() => {
  if (window.top !== window || window.__cmTeachLoaded) return;
  window.__cmTeachLoaded = true;
  const send = (o) => { try { cornermanTeach(JSON.stringify(o)); } catch (e) { /* binding absent */ } };
  let teaching = false, pick = null, lastField = null, host = null, ui = {};

  const secret = (el) => {
    const t = (el.type || '').toLowerCase();
    const ac = (el.getAttribute && el.getAttribute('autocomplete') || '').toLowerCase();
    return t === 'password' || ac.includes('one-time-code') || /(^|\s)cc-/.test(ac)
      || ac.includes('current-password') || ac.includes('new-password');
  };
  const trim = (s, n) => (s || '').replace(/\s+/g, ' ').trim().slice(0, n);
  const labelText = (el) => {
    if (el.labels && el.labels.length) return trim(el.labels[0].innerText, 200);
    const by = el.getAttribute('aria-labelledby');
    if (by) { const l = document.getElementById(by); if (l) return trim(l.innerText, 200); }
    return trim(el.getAttribute('aria-label') || el.getAttribute('placeholder') || el.getAttribute('title') || '', 200);
  };
  const heading = (el) => {
    const fs = el.closest && el.closest('fieldset');
    if (fs) { const lg = fs.querySelector('legend'); if (lg) return trim(lg.innerText, 200); }
    let best = '';
    for (const h of document.querySelectorAll('h1,h2,h3,h4,h5,h6')) {
      if (h.compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING) best = h.innerText; else break;
    }
    return trim(best, 200);
  };
  const cssPath = (el) => {
    const parts = [];
    for (let n = el; n && n.nodeType === 1 && parts.length < 8; n = n.parentElement) {
      if (n.id) { parts.unshift('#' + CSS.escape(n.id)); break; }
      let i = 1; for (let s = n.previousElementSibling; s; s = s.previousElementSibling) if (s.tagName === n.tagName) i++;
      parts.unshift(n.tagName.toLowerCase() + ':nth-of-type(' + i + ')');
    }
    return parts.join(' > ');
  };
  const formName = (el) => {
    const f = el.form || (el.closest && el.closest('form'));
    if (!f) return '';
    let action = '';
    try { action = new URL(f.action, location.href).pathname; } catch (e) { /* no action */ }
    return trim(f.getAttribute('name') || f.id || action, 200);
  };
  const describe = (el) => ({
    tag: el.tagName.toLowerCase(), type: (el.getAttribute('type') || '').toLowerCase(),
    autocomplete: (el.getAttribute('autocomplete') || '').toLowerCase(), name: el.getAttribute('name') || '',
    id: el.id || '', role: el.getAttribute('role') || '', label: labelText(el), heading: heading(el),
    form: formName(el), css: cssPath(el), inForm: !!(el.form || (el.closest && el.closest('form'))),
    text: el.tagName === 'INPUT' ? '' : trim(el.innerText, 200), value: ''
  });
  const ours = (el) => host && (el === host || host.contains(el));

  function build() {
    if (host || !document.documentElement) return;
    if (document.querySelector('meta[name="cornerman-teach-page"]')) return; // Cornerman's own pages carry their own controls
    host = document.createElement('cornerman-teach');
    const root = host.attachShadow({ mode: 'closed' });
    root.innerHTML = '<style>.p{position:fixed;z-index:2147483647;right:12px;bottom:12px;font:13px system-ui,sans-serif;'
      + 'background:#1d1d1d;color:#eee;border:2px solid #555;border-radius:8px;padding:8px;display:flex;flex-wrap:wrap;gap:6px;max-width:440px}'
      + '.p.on{border-color:#d33}button{font:inherit;padding:3px 8px}button.on{background:#d33;color:#fff}#s{width:100%;color:#aaa}</style>'
      + '<div class="p"><b>Cornerman Teach</b><button id="t">Start teaching</button>'
      + '<button data-k="INTEREST">Interested in this</button><button data-k="CHECK">Check this</button>'
      + '<button data-k="SUMMARY">Summarise this</button><button data-k="AVOID">Never do this here</button>'
      + '<button id="keep" disabled>Keep last value</button>'
      + '<label><input id="sp" type="checkbox"> speech</label><button id="ptt" disabled>Hold to talk</button>'
      + '<span id="s">Not recording</span><span id="h"></span></div>';
    ui = { p: root.querySelector('.p'), t: root.querySelector('#t'), keep: root.querySelector('#keep'), s: root.querySelector('#s'),
      sp: root.querySelector('#sp'), ptt: root.querySelector('#ptt'), h: root.querySelector('#h') };
    ui.sp.onchange = () => { send({ t: 'speech', on: ui.sp.checked }); ui.ptt.disabled = !ui.sp.checked; };
    ui.ptt.onmousedown = () => send({ t: 'ptt', down: true });
    ui.ptt.onmouseup = () => send({ t: 'ptt', down: false });
    ui.ptt.onmouseleave = () => send({ t: 'ptt', down: false });
    ui.t.onclick = () => { setTeaching(!teaching); send({ t: 'teach', on: teaching }); };
    root.querySelectorAll('button[data-k]').forEach((b) => {
      b.onclick = () => {
        const sel = trim(String(window.getSelection() || ''), 2000);
        if (sel) { send({ t: 'mark', kind: b.dataset.k, el: describe(window.getSelection().anchorNode.parentElement || document.body), text: sel }); status('Marked: ' + b.textContent); return; }
        pick = b.dataset.k; status('Click the part of the page for: ' + b.textContent);
      };
    });
    ui.keep.onclick = () => {
      if (lastField && !secret(lastField)) { send({ t: 'keep', el: describe(lastField), value: lastField.value }); status('Value kept for review'); }
      ui.keep.disabled = true;
    };
    document.documentElement.appendChild(host);
    setTeaching(teaching);
  }
  const status = (m) => { if (ui.s) ui.s.textContent = m; };
  function setTeaching(on) {
    teaching = !!on;
    if (!ui.p) return;
    ui.p.classList.toggle('on', teaching);
    ui.t.textContent = teaching ? 'Stop teaching' : 'Start teaching';
    ui.t.classList.toggle('on', teaching);
    status(teaching ? 'Recording: fields, clicks and marks on this page' : 'Not recording');
  }
  window.__cmTeachState = (on) => { setTeaching(on); return teaching; };
  window.__cmHeard = (text) => { if (ui.h) ui.h.textContent = ' ' + text; return 1; };
  window.__cmSpeechState = (on) => { if (ui.sp) { ui.sp.checked = !!on; ui.ptt.disabled = !on; } return 1; };
  let lastClicked = null;
  /** A spoken mark (check this, interested in this, ...): the selection, else the focused element, else the last thing clicked. */
  window.__cmSpokenMark = (kind) => {
    const sel = trim(String(window.getSelection() || ''), 2000);
    if (sel) { send({ t: 'mark', kind, el: describe(window.getSelection().anchorNode.parentElement || document.body), text: sel, via: 'SPOKEN' }); return 'selection'; }
    const el = (document.activeElement && document.activeElement !== document.body && !ours(document.activeElement)) ? document.activeElement : lastClicked;
    if (!el) return 'nothing';
    send({ t: 'mark', kind, el: describe(el), text: secret(el) ? '' : trim(el.innerText || el.value, 2000), via: 'SPOKEN' });
    return 'element';
  };
  // the microphone mutes while a secret field has focus (TT24)
  document.addEventListener('focusin', (ev) => { if (!ours(ev.target)) send({ t: 'focus', secret: secret(ev.target) }); }, true);
  document.addEventListener('focusout', () => send({ t: 'focus', secret: false }), true);
  let f8 = false;
  window.addEventListener('keydown', (e) => { if (e.key === 'F8' && ui.sp && ui.sp.checked) { e.preventDefault(); if (!f8) { f8 = true; send({ t: 'ptt', down: true }); } } }, true);
  window.addEventListener('keyup', (e) => { if (e.key === 'F8' && f8) { e.preventDefault(); f8 = false; send({ t: 'ptt', down: false }); } }, true);

  document.addEventListener('change', (ev) => {
    const el = ev.target;
    if (!teaching || ours(el) || !el.tagName) return;
    const tag = el.tagName.toLowerCase();
    if (!['input', 'select', 'textarea'].includes(tag)) return;
    const d = describe(el);
    let value;
    if (secret(el)) value = undefined;
    else if (tag === 'select') value = el.options[el.selectedIndex] ? el.options[el.selectedIndex].text : '';
    else if (d.type === 'radio' || d.type === 'checkbox') value = el.checked ? (el.value || 'on') : 'off';
    else { value = undefined; lastField = el; if (ui.keep) ui.keep.disabled = false; }
    send({ t: 'field', el: d, value: value });
  }, true);

  document.addEventListener('click', (ev) => {
    const el = ev.target;
    if (ours(el) || !el.closest) return;
    lastClicked = el;
    if (pick) {
      ev.preventDefault(); ev.stopPropagation();
      const k = pick; pick = null;
      const target = el.closest('p,li,td,tr,section,article,div,span,a,label,h1,h2,h3,h4,h5,h6,button,input,select,textarea') || el;
      send({ t: 'mark', kind: k, el: describe(target), text: secret(target) ? '' : trim(target.innerText || target.value, 2000) });
      status('Marked');
      return;
    }
    if (!teaching) return;
    const c = el.closest('button,a,input[type=submit],input[type=button],input[type=image],[role=button]');
    if (c) send({ t: 'click', el: Object.assign(describe(c), { value: c.tagName === 'INPUT' && !secret(c) ? c.value : '' }) });
  }, true);

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', build); else build();
})();
