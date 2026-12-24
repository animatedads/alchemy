/* Cornerman Teach: the Teach panel injected into each page of the teach window.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026; dev8 look and pick highlight 21 Dec 2026;
 * dev14 notes Claude (Fable 5.2), 23 Dec 2026.
 * Runs in an isolated world ("cornermanTeach"): the page's own scripts can neither see this
 * code nor call the binding, so a page cannot forge capture events. It never reads the value
 * of a password, one-time-code or card field, and sends free text only when the user presses
 * "Keep last value". The Java client applies the same rules again. */
(() => {
  if (window.top !== window || window.__cmTeachLoaded) return;
  window.__cmTeachLoaded = true;
  const send = (o) => { try { cornermanTeach(JSON.stringify(o)); } catch (e) { /* binding absent */ } };
  let teaching = false, pick = null, lastField = null, host = null, ui = {};
  let root = null, notesData = [], speechOn = false, editing = 0;

  // dev14 (WN05): what is typed in the panel's own text boxes stays in the panel. These listeners are added before
  // any script of the page runs, so they come first; the page's listeners and keyboard shortcuts get nothing.
  // Enter and Esc are acted on here, because the event goes no further. F8 (hold to talk) passes.
  const typingInPanel = () => root && root.activeElement && root.activeElement.tagName === 'INPUT' && root.activeElement.type !== 'checkbox';
  const shield = (e) => {
    if (!host || e.target !== host || !typingInPanel() || e.key === 'F8') return;
    if (e.type === 'keydown') {
      const a = root.activeElement;
      if (e.key === 'Enter' && a._enter) { e.preventDefault(); a._enter(); }
      else if (e.key === 'Escape' && a._esc) { e.preventDefault(); a._esc(); }
    }
    e.stopImmediatePropagation();
  };
  ['keydown', 'keyup', 'keypress', 'beforeinput', 'input', 'textInput', 'compositionstart', 'compositionupdate', 'compositionend', 'paste', 'copy', 'cut']
    .forEach((t) => window.addEventListener(t, shield, true));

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

  // The look of the desktop app: a dark head with the mark, paper below. Its own colours, whatever the page's scheme is.
  const PANEL_CSS = ':host{all:initial}'
    + '.p,.mini{position:fixed;z-index:2147483647;right:16px;bottom:16px;font:14px/1.4 "Atkinson Hyperlegible Next",system-ui,sans-serif;color:#1e252b;'
    + 'background:#fff;border:1px solid #cdd5dc;border-radius:11px;box-shadow:0 10px 34px rgba(16,24,32,.28);-webkit-font-smoothing:antialiased}'
    + '.p{width:346px;display:flex;flex-direction:column;box-sizing:border-box;max-height:calc(100vh - 32px);overflow:hidden;color-scheme:light}'
    + '.p.on{border-color:#d42e24}'
    + '.top{flex:none;display:flex;align-items:center;gap:10px;padding:10px 8px 10px 14px;background:#20262c;color:#dde3e8}'
    + '.top svg{width:20px;height:20px;flex:none}.body{display:flex;flex-direction:column;gap:10px;padding:12px 14px 14px;overflow-y:auto;scrollbar-width:thin}.body>*{flex:none}'
    + 'button{font:inherit;font-size:13.5px;font-weight:600;color:#1e252b;background:#fff;border:1px solid #cdd5dc;border-radius:7px;padding:7px 10px;cursor:pointer;line-height:1.2}'
    + 'button:hover:not(:disabled){background:#e4eef6}button:disabled{color:#5d6872;background:#e3e8ec;border-color:#e3e8ec;cursor:default}button:focus-visible{outline:2px solid #2f6a99;outline-offset:2px}'
    + '.tally{flex:1;display:inline-flex;align-items:center;gap:10px;border-radius:999px;padding:7px 14px 7px 10px;font-size:14px;font-weight:700}'
    + '.top button{color:#dde3e8;background:#313a43;border-color:#3b454f}.top button:hover:not(:disabled){background:#3b454f}.top button:focus-visible{outline-color:#84abcc}'
    + '.lamp{width:12px;height:12px;border-radius:50%;background:#4a2422;box-shadow:inset 0 0 0 1px #6b3330;flex:none}'
    + '.top .tally.on{background:#d42e24;border-color:#d42e24;color:#fff}.tally.on .lamp{background:#fff;box-shadow:0 0 0 3px rgba(255,255,255,.25),0 0 10px 2px rgba(255,255,255,.6)}'
    + '.top .min{background:transparent;border-color:transparent;padding:4px 9px;font-size:18px;line-height:1}'
    + '.hint{font-size:13px;color:#5d6872;margin:0}'
    + '.marks{display:grid;grid-template-columns:1fr 1fr;gap:6px}.marks button{text-align:left}.marks button[data-k=AVOID]{color:#a3437a}.marks button.pick{background:#2f6a99;border-color:#2f6a99;color:#fff}'
    + '#keep{width:100%}'
    + '.sp{display:flex;align-items:center;gap:10px;padding-top:10px;border-top:1px solid #cdd5dc}.sp label{display:inline-flex;align-items:center;gap:8px;cursor:pointer;flex:1}'
    + '.sp input{appearance:none;width:32px;height:18px;border-radius:9px;background:#e3e8ec;border:1px solid #cdd5dc;position:relative;margin:0;cursor:pointer}.sp input:focus-visible{outline:2px solid #2f6a99;outline-offset:2px}'
    + '.sp input::after{content:"";position:absolute;top:2px;left:2px;width:12px;height:12px;border-radius:50%;background:#5d6872;transition:transform .15s}'
    + '.sp input:checked{background:#2f6a99;border-color:#2f6a99}.sp input:checked::after{transform:translateX(14px);background:#fff}'
    + '.notes{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:6px;max-height:210px;overflow-y:auto;scrollbar-width:thin}.notes:empty{display:none}'
    + '.notes li{background:#eef1f3;border-radius:7px;padding:8px 10px;display:flex;flex-direction:column;gap:6px}.notes .tx{font-size:13.5px;overflow-wrap:anywhere}'
    + '.notes .row{display:flex;flex-wrap:wrap;gap:4px}.notes button{padding:3px 8px;font-size:12.5px;text-align:left}.notes button.maybe{border-color:#2f6a99;color:#2f6a99}'
    + '.nb{display:flex;gap:6px}.nb input{flex:1;min-width:0;font:inherit;font-size:13.5px;color:#1e252b;background:#fff;border:1px solid #cdd5dc;border-radius:7px;padding:6px 8px}'
    + '.nb input::placeholder{color:#5d6872;opacity:1}.nb input:focus-visible{outline:2px solid #2f6a99;outline-offset:1px}'
    + '#s{font-size:13px;color:#5d6872}#s.go{color:#1e252b}#h{font-size:13.5px}#h:empty{display:none}'
    + '.mini{display:flex;align-items:center;gap:8px;padding:8px 14px 8px 10px;border-radius:999px;cursor:pointer;font-weight:700;font-size:13.5px;color:#dde3e8;background:#20262c;border-color:#3b454f}.mini:focus-visible{outline:2px solid #84abcc;outline-offset:2px}'
    + '.mini.on{background:#d42e24;border-color:#d42e24;color:#fff}.mini.on .lamp{background:#fff}'
    + '.frame{position:fixed;inset:0;border:3px solid #d42e24;pointer-events:none;z-index:2147483646;display:none}.frame.on{display:block}'
    + '.hl{position:fixed;pointer-events:none;z-index:2147483645;border:2px solid #2f6a99;background:rgba(47,106,153,.12);border-radius:3px;display:none}'
    + '[hidden]{display:none!important}@media (prefers-reduced-motion:reduce){*{transition:none!important}}';
  const LABEL = { INTEREST: 'Interested in this', CHECK: 'Check this', SUMMARY: 'Summarise this', AVOID: 'Never do this here' };
  let hl = null;
  function build() {
    if (host || !document.documentElement) return;
    if (document.querySelector('meta[name="cornerman-teach-page"]')) return; // Cornerman's own pages carry their own controls
    host = document.createElement('cornerman-teach');
    root = host.attachShadow({ mode: 'closed' });
    root.innerHTML = '<style>' + PANEL_CSS + '</style><div class="frame"></div><div class="hl"></div>'
      + '<div class="p" role="region" aria-label="Cornerman Teach"><div class="top">'
      + '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 6l18-4M5 12l18-4M5 18l18-4" stroke="#84abcc" stroke-width="1.6" fill="none"/><rect x="2" y="1" width="5" height="22" fill="#dde3e8"/></svg>'
      + '<button id="t" class="tally" type="button" aria-pressed="false"><span class="lamp" aria-hidden="true"></span><span id="tl">Start teaching</span></button>'
      + '<button class="min" id="min" type="button" title="Make the panel small" aria-label="Make the panel small">\u2013</button></div><div class="body">'
      + '<p class="hint">Select text, or press a mark and click the part of the page.</p><div class="marks">'
      + Object.keys(LABEL).map((k) => '<button type="button" data-k="' + k + '">' + LABEL[k] + '</button>').join('') + '</div>'
      + '<button id="keep" type="button" disabled title="Keeps what you typed in the last field you changed, for you to review">Keep last value</button>'
      + '<div class="sp"><label title="Speech-to-text runs on this computer. No audio is kept or sent."><input id="sp" type="checkbox"><span>Speech</span></label>'
      + '<button id="ptt" type="button" disabled title="Hold the button, or hold F8, while you speak">Hold to talk</button></div>'
      + '<ul id="nl" class="notes" aria-label="Notes"></ul>'
      + '<div class="nb"><input id="ni" maxlength="500" placeholder="Type a note for the agent" aria-label="Note for the agent" autocomplete="off">'
      + '<button id="na" type="button">Add note</button></div>'
      + '<span id="s" role="status">Not recording</span><span id="h"></span></div></div>'
      + '<div class="mini" hidden role="button" tabindex="0" aria-label="Open the Cornerman Teach panel"><span class="lamp"></span><span>Teach</span></div>';
    ui = { p: root.querySelector('.p'), t: root.querySelector('#t'), tl: root.querySelector('#tl'), keep: root.querySelector('#keep'), s: root.querySelector('#s'),
      sp: root.querySelector('#sp'), ptt: root.querySelector('#ptt'), h: root.querySelector('#h'), frame: root.querySelector('.frame'),
      mini: root.querySelector('.mini'), min: root.querySelector('#min'), marks: root.querySelectorAll('button[data-k]'),
      nl: root.querySelector('#nl'), ni: root.querySelector('#ni'), na: root.querySelector('#na') };
    hl = root.querySelector('.hl');
    ui.sp.onchange = () => { speechOn = ui.sp.checked; send({ t: 'speech', on: speechOn }); ui.ptt.disabled = !speechOn; };
    ui.ptt.onmousedown = () => send({ t: 'ptt', down: true });
    ui.ptt.onmouseup = () => send({ t: 'ptt', down: false });
    ui.ptt.onmouseleave = () => send({ t: 'ptt', down: false });
    ui.t.onclick = () => { setTeaching(!teaching); send({ t: 'teach', on: teaching, url: location.href }); };
    ui.min.onclick = () => { ui.p.hidden = true; ui.mini.hidden = false; };
    const open = () => { ui.mini.hidden = true; ui.p.hidden = false; ui.t.focus(); };
    ui.mini.onclick = open;
    ui.mini.onkeydown = (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); open(); } };
    ui.marks.forEach((b) => {
      b.onclick = () => {
        const sel = trim(String(window.getSelection() || ''), 2000);
        if (sel) { send({ t: 'mark', kind: b.dataset.k, el: describe(window.getSelection().anchorNode.parentElement || document.body), text: sel }); status('Marked the selection: ' + LABEL[b.dataset.k], true); return; }
        if (pick === b.dataset.k) { endPick('Cancelled'); return; }
        pick = b.dataset.k;
        ui.marks.forEach((x) => x.classList.toggle('pick', x === b));
        status('Click the part of the page: ' + LABEL[pick] + '. Esc cancels.', true);
      };
    });
    ui.keep.onclick = () => {
      if (lastField && !secret(lastField)) { send({ t: 'keep', el: describe(lastField), value: lastField.value }); status('Value kept for you to review', true); }
      ui.keep.disabled = true;
    };
    const addNote = () => { const t = ui.ni.value.trim(); if (t) send({ t: 'note', text: t }); ui.ni.value = ''; };
    ui.na.onclick = addNote;
    ui.ni._enter = addNote;
    ui.ni._esc = () => { ui.ni.value = ''; ui.ni.blur(); };
    ui.sp.checked = speechOn;
    ui.ptt.disabled = !speechOn;
    document.documentElement.appendChild(host);
    setTeaching(teaching);
    renderNotes();
  }
  // dev14 (WN01-WN04): the session's notes. The list comes from the client each time; this only draws it.
  function renderNotes() {
    if (!ui.nl) return;
    if (editing && notesData.some((n) => n.id === editing)) return; // do not pull the line out from under the user
    editing = 0;
    const mk = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; };
    ui.nl.textContent = '';
    notesData.forEach((n) => {
      const li = mk('li');
      const tx = mk('span', 'tx', n.spoken ? '\u201c' + n.text + '\u201d' : n.text);
      const row = mk('span', 'row');
      const btn = (label, cls, fn) => { const b = mk('button', cls, label); b.type = 'button'; b.onclick = fn; row.appendChild(b); return b; };
      if (n.maybe) btn('Change to \u201c' + n.maybe + '\u201d', 'maybe', () => send({ t: 'noteEdit', id: n.id, text: n.maybe }));
      btn('Edit', 'edit', () => {
        editing = n.id;
        const box = mk('span', 'nb');
        const inp = mk('input');
        inp.value = n.text; inp.maxLength = 500; inp.setAttribute('aria-label', 'Correct this note');
        const done = () => { editing = 0; send({ t: 'noteEdit', id: n.id, text: inp.value.trim() || n.text }); };
        inp._enter = done;
        inp._esc = () => { editing = 0; renderNotes(); };
        const ok = mk('button', 'save', 'Save'); ok.type = 'button'; ok.onclick = done;
        box.append(inp, ok);
        tx.replaceWith(box); row.hidden = true; inp.focus(); inp.select();
      });
      btn('Remove', 'remove', () => send({ t: 'noteEdit', id: n.id, text: '' }));
      li.append(tx, row);
      ui.nl.appendChild(li);
    });
    ui.nl.scrollTop = ui.nl.scrollHeight;
  }
  function endPick(msg) {
    pick = null;
    if (ui.marks) ui.marks.forEach((x) => x.classList.remove('pick'));
    if (hl) hl.style.display = 'none';
    status(msg || (teaching ? 'Recording: fields, clicks and marks on this page' : 'Not recording'), !!msg);
  }
  const status = (m, go) => { if (ui.s) { ui.s.textContent = m; ui.s.className = go || teaching ? 'go' : ''; } };
  function setTeaching(on) {
    teaching = !!on;
    if (!ui.p) return;
    ui.p.classList.toggle('on', teaching);
    ui.mini.classList.toggle('on', teaching);
    ui.frame.classList.toggle('on', teaching);
    ui.tl.textContent = teaching ? 'Stop teaching' : 'Start teaching';
    ui.t.classList.toggle('on', teaching);
    ui.t.setAttribute('aria-pressed', String(teaching));
    status(teaching ? 'Recording: fields, clicks and marks on this page' : 'Not recording');
  }
  document.addEventListener('mouseover', (ev) => {
    if (!pick || !hl || ours(ev.target) || !ev.target.closest) return;
    const t = ev.target.closest('p,li,td,tr,section,article,div,span,a,label,h1,h2,h3,h4,h5,h6,button,input,select,textarea') || ev.target;
    const r = t.getBoundingClientRect();
    Object.assign(hl.style, { display: 'block', left: (r.left - 3) + 'px', top: (r.top - 3) + 'px', width: (r.width + 6) + 'px', height: (r.height + 6) + 'px' });
  }, true);
  window.addEventListener('keydown', (e) => { if (e.key === 'Escape' && pick) { e.preventDefault(); endPick('Cancelled'); } }, true);
  window.__cmTeachState = (on) => { setTeaching(on); return teaching; };
  window.__cmHeard = (text) => { if (ui.h) ui.h.textContent = '\u201c' + text + '\u201d'; return 1; };
  window.__cmSpeechState = (on) => { speechOn = !!on; if (ui.sp) { ui.sp.checked = speechOn; ui.ptt.disabled = !speechOn; } return 1; };
  window.__cmNotes = (list) => { notesData = Array.isArray(list) ? list : []; renderNotes(); return notesData.length; };
  window.__cmPanelRoot = () => root; // test harness; this world is not the page's, so the page cannot call it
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
      const k = pick;
      const target = el.closest('p,li,td,tr,section,article,div,span,a,label,h1,h2,h3,h4,h5,h6,button,input,select,textarea') || el;
      send({ t: 'mark', kind: k, el: describe(target), text: secret(target) ? '' : trim(target.innerText || target.value, 2000) });
      endPick('Marked: ' + LABEL[k]);
      return;
    }
    if (!teaching) return;
    const c = el.closest('button,a,input[type=submit],input[type=button],input[type=image],[role=button]');
    if (c) send({ t: 'click', el: Object.assign(describe(c), { value: c.tagName === 'INPUT' && !secret(c) ? c.value : '' }) });
  }, true);

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', build); else build();
})();
