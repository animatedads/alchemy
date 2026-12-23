/* Cornerman Teach: Teach Terminal page script. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19-21 Dec 2026.
 * The launch token is in the URL fragment (never sent to the server on page load) and is
 * presented once, on the WebSocket. No logic here: the client app decides what is recorded;
 * the page shows what the app reports, already masked by the app's rules. */
(function () {
  'use strict';
  const token = new URLSearchParams(location.hash.slice(1)).get('t') || '';
  history.replaceState(null, '', '/');
  const $ = (id) => document.getElementById(id);
  const FONT = '"Atkinson Hyperlegible Mono", ui-monospace, monospace';
  const SIZE = 14;
  const term = new Terminal({
    cursorBlink: true, convertEol: false, fontSize: SIZE, fontFamily: FONT, lineHeight: 1.15,
    theme: {
      background: '#191e23', foreground: '#dde3e8', cursor: '#84abcc', cursorAccent: '#191e23', selectionBackground: '#3b4f63',
      black: '#20262c', red: '#e06c64', green: '#7fbf8e', yellow: '#d9b45f', blue: '#84abcc', magenta: '#c873a3', cyan: '#5fb3ad', white: '#dde3e8',
      brightBlack: '#5d6872', brightRed: '#f08a82', brightGreen: '#9ad3a8', brightYellow: '#ecc979', brightBlue: '#a6c4de', brightMagenta: '#dc93bd', brightCyan: '#82cbc6', brightWhite: '#ffffff'
    }
  });
  let teaching = false, ws = null, lastCount = 0;
  const send = (o) => { if (ws && ws.readyState === 1) ws.send(JSON.stringify(o)); };

  function fit() {
    const el = $('term');
    const ctx = document.createElement('canvas').getContext('2d');
    ctx.font = SIZE + 'px ' + FONT;
    const cw = ctx.measureText('W').width || 8.4, ch = Math.ceil(SIZE * 1.15 * 1.2);
    const cs = getComputedStyle(el);
    const w = el.clientWidth - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight) - 14; // room for the scrollbar
    const h = el.clientHeight - parseFloat(cs.paddingTop) - parseFloat(cs.paddingBottom);
    const cols = Math.max(20, Math.floor(w / cw));
    const rows = Math.max(5, Math.floor(h / ch));
    term.resize(cols, rows);
    send({ type: 'resize', cols, rows });
  }

  function conn(text, cls) { const s = $('status'); s.textContent = text; s.className = 'conn ' + (cls || ''); }

  function stepLine(s) {
    if (s.kind === 'LOCATION' || s.kind === 'AVOID') return s.path || '';
    if (s.form === 'JOB' && Array.isArray(s.argv)) return s.argv.map((a) => a.arg).join(' ');
    return s.text || '';
  }

  function recorded(list) {
    const ol = $('recorded');
    ol.textContent = '';
    (list || []).forEach((s, i) => {
      const li = document.createElement('li');
      if (lastCount && i >= lastCount) li.className = 'fresh';
      if (s.kind === 'AVOID') li.classList.add('avoid');
      const cmd = document.createElement('span');
      cmd.className = 'cmd';
      cmd.textContent = stepLine(s);
      li.appendChild(cmd);
      const meta = document.createElement('span');
      meta.className = 'meta';
      const add = (text, cls) => { const e = document.createElement('span'); e.className = cls; e.textContent = text; meta.appendChild(e); };
      if (s.kind === 'AVOID') add(s.note ? s.note : 'agents keep out of this folder', 'what');
      else if (s.kind === 'LOCATION') add(s.note ? 'Location: ' + s.note : 'Location', 'what');
      else if (s.cwd) add('in ' + s.cwd + (s.cwdAfter ? ', moves to ' + s.cwdAfter : ''), 'where');
      if (s.leftOut) add(s.leftOut === 1 ? '1 command in here is left out of the lesson' : s.leftOut + ' commands in here are left out of the lesson', 'what');
      if (s.exit !== undefined && s.exit !== 0 && s.exit !== '0') add(s.exit === 'UNKNOWN' ? 'exit unknown' : 'exit ' + s.exit, 'chip exit-bad');
      if (s.class === 'CONFIRM') add('needs your yes', 'chip c-CONFIRM');
      if (s.class === 'NEVER' && s.kind !== 'AVOID') add('secret, never kept', 'chip c-NEVER');
      if (s.form === 'REFERENCE') add('needs a shell', 'chip c-ASK');
      (s.flags || []).forEach((f) => { if (f === 'rehearse-first') add('rehearse first', 'chip c-CONFIRM'); });
      if (meta.childNodes.length) li.appendChild(meta);
      ol.appendChild(li);
    });
    lastCount = (list || []).length;
    $('empty').hidden = lastCount > 0;
    ol.scrollTop = ol.scrollHeight; // the list only: scrollIntoView would also scroll the page under the bar
  }

  let editing = 0;
  function notes(list) {
    $('notecount').textContent = list.length ? String(list.length) : '';
    if (editing && list.some((n) => n.id === editing)) return; // do not pull the line out from under the user
    editing = 0;
    const ul = $('notes');
    ul.textContent = '';
    const btn = (text, cls, fn) => { const b = document.createElement('button'); b.type = 'button'; b.className = cls; b.textContent = text; b.onclick = fn; return b; };
    list.forEach((n) => {
      const li = document.createElement('li');
      const t = document.createElement('span');
      t.className = 'said';
      t.textContent = n.spoken ? '\u201c' + n.text + '\u201d' : n.text;
      const meta = document.createElement('span');
      meta.className = 'meta';
      meta.textContent = (n.after > 0 ? 'After step ' + n.after : 'Before the first step') + (n.heardAs ? ', heard as \u201c' + n.heardAs + '\u201d' : '');
      const row = document.createElement('span');
      row.className = 'locbtns';
      if (n.maybe) row.appendChild(btn('Change to \u201c' + n.maybe + '\u201d', 'maybe', () => { send({ type: 'noteEdit', id: n.id, text: n.maybe }); term.focus(); }));
      row.appendChild(btn('Edit', 'quiet', () => {
        editing = n.id;
        const f = document.createElement('form');
        f.className = 'noteedit';
        const i = document.createElement('input');
        i.value = n.text; i.maxLength = 500; i.setAttribute('aria-label', 'Correct this note');
        const ok = document.createElement('button');
        ok.type = 'submit'; ok.textContent = 'Save';
        f.append(i, ok);
        const done = (text) => { editing = 0; send({ type: 'noteEdit', id: n.id, text }); term.focus(); };
        f.onsubmit = (e) => { e.preventDefault(); done(i.value.trim() || n.text); };
        i.onkeydown = (e) => { if (e.key === 'Escape') { e.stopPropagation(); f.replaceWith(t); editing = 0; row.hidden = false; term.focus(); } };
        t.replaceWith(f); row.hidden = true; i.focus();
      }));
      row.appendChild(btn('Remove', 'quiet', () => { send({ type: 'noteEdit', id: n.id, text: '' }); term.focus(); }));
      li.append(t, meta, row);
      ul.appendChild(li);
    });
    ul.scrollTop = ul.scrollHeight;
  }

  function state(m) {
    if (Array.isArray(m.notes)) notes(m.notes);
    teaching = !!m.teaching;
    document.body.classList.toggle('teaching', teaching);
    $('teach').classList.toggle('on', teaching);
    $('teach').setAttribute('aria-pressed', String(teaching));
    $('teachlabel').textContent = teaching ? 'Stop teaching' : 'Start teaching';
    document.title = (teaching ? 'Recording - ' : '') + 'Teach Terminal - Cornerman';
    $('steps').textContent = m.steps === 1 ? '1 step' : m.steps + ' steps';
    $('railcount').textContent = m.steps ? String(m.steps) : '';
    if (Array.isArray(m.recorded)) recorded(m.recorded);
    // dev9: say why commands that ran were not recorded (hook replaced, history off, recording off)
    $('why').textContent = m.why || '';
    $('cwdnote').textContent = m.cwd ? 'The terminal is in ' + m.cwd : '';
    $('speech').checked = !!m.speech;
    $('openmic').disabled = !m.speech; $('openmic').checked = !!m.openMic;
    $('ptt').disabled = !m.speech || !!m.openMic;
    $('ptt').textContent = m.muted ? 'Muted: click to unmute' : (m.openMic ? 'Listening' : 'Hold to talk');
    $('ptt').classList.toggle('live', !!m.openMic && !m.muted);
    if (m.speechNote) $('heard').textContent = m.speechNote;
    else if (!m.speech && $('heard').dataset.said !== '1') $('heard').textContent = 'Speech is off. Switch it on to talk the task through; hold the button or F8 while you speak.';
    else if (m.speech && $('heard').dataset.said !== '1') $('heard').textContent = 'Listening when you hold the button or F8.';
    // dev9: speech is kept even with recording off; say so, so talking is not mistaken for recording
    $('speechblock').classList.toggle('offrec', !!m.speech && !teaching);
    $('offrec').hidden = !(m.speech && !teaching);
  }

  function heard(prefix, text) { const h = $('heard'); h.dataset.said = '1'; h.textContent = prefix + text; }

  function start() {
    term.open($('term'));
    ws = new WebSocket('ws://' + location.host + '/ws?t=' + encodeURIComponent(token));
    ws.onopen = () => { conn('Connected', 'ok'); fit(); term.focus(); };
    ws.onclose = () => { conn('Stopped. Close this tab and start Teach Terminal again.', 'lost'); };
    ws.onmessage = (ev) => {
      const m = JSON.parse(ev.data);
      if (m.type === 'out') term.write(m.data);
      else if (m.type === 'state') state(m);
      else if (m.type === 'heard') heard('\u201c', m.text + '\u201d');
      else if (m.type === 'command') heard('Did: ', m.text);
      else if (m.type === 'suggest') {
        $('suggesttext').textContent = 'That sounded like a rule. Never go into ' + m.path + '?';
        $('suggest').dataset.path = m.path; $('suggest').dataset.note = m.text;
        $('suggest').hidden = false;
      }
      else if (m.type === 'notsaved') {
        $('saved').textContent = 'Not saved. ' + m.reason;
        $('saved').className = 'msg warn';
      }
      else if (m.type === 'saved') {
        $('saved').className = 'msg' + (m.why ? ' warn' : '');
        $('saved').textContent = 'Saved ' + m.steps + (m.steps === 1 ? ' step' : ' steps') + ' for review as ' + String(m.file).split(/[\\/]/).pop() + '. Open the Library to check and approve it.';
        if (m.leftOut) $('saved').textContent += ' ' + (m.leftOut === 1 ? '1 command' : m.leftOut + ' commands') + ' in a folder agents keep out of ' + (m.leftOut === 1 ? 'was' : 'were') + ' left out.';
        if (m.why) $('saved').textContent += ' ' + m.why;
        $('saved').title = m.file;
      }
    };
  }
  // the terminal measures its cells once, so wait for the bundled mono font
  (document.fonts && document.fonts.load ? document.fonts.load(SIZE + 'px "Atkinson Hyperlegible Mono"').catch(() => null) : Promise.resolve()).then(start);

  // dev11: Ctrl+Enter moves between the terminal and the note line; everything typed there stays out of the shell
  const addNote = () => { const t = $('notetext').value.trim(); if (t) send({ type: 'note', text: t }); $('notetext').value = ''; };
  $('noteform').onsubmit = (e) => { e.preventDefault(); addNote(); term.focus(); };
  $('notetext').onkeydown = (e) => { if (e.key === 'Escape' || (e.key === 'Enter' && e.ctrlKey)) { e.preventDefault(); if (e.key === 'Enter') addNote(); term.focus(); } };
  term.attachCustomKeyEventHandler((e) => {
    if (e.key !== 'Enter' || !e.ctrlKey) return true;
    if (e.type === 'keydown') { e.preventDefault(); $('notetext').focus(); }
    return false;
  });
  term.onData((d) => send({ type: 'input', data: d }));
  window.addEventListener('resize', fit);
  $('teach').onclick = () => send({ type: 'teach', on: !teaching });
  $('railbtn').onclick = () => { const open = document.body.classList.toggle('railopen'); $('railbtn').setAttribute('aria-expanded', String(open)); if (!open) term.focus(); };
  window.addEventListener('keydown', (e) => { if (e.key === 'Escape' && document.body.classList.contains('railopen')) { document.body.classList.remove('railopen'); $('railbtn').setAttribute('aria-expanded', 'false'); term.focus(); } });
  $('keep').onchange = (e) => send({ type: 'keepOutput', on: e.target.checked });
  $('locform').onsubmit = (e) => {
    e.preventDefault();
    if ($('locpath').value.trim()) send({ type: 'location', path: $('locpath').value.trim(), note: $('locnote').value.trim() });
    $('locpath').value = ''; $('locnote').value = '';
    term.focus();
  };
  $('avoid').onclick = () => { send({ type: 'avoid', path: $('locpath').value.trim(), note: $('locnote').value.trim() }); $('locpath').value = ''; $('locnote').value = ''; term.focus(); };
  $('suggestyes').onclick = () => { send({ type: 'avoid', path: $('suggest').dataset.path, note: $('suggest').dataset.note }); $('suggest').hidden = true; term.focus(); };
  $('suggestno').onclick = () => { $('suggest').hidden = true; term.focus(); };
  $('speech').onchange = (e) => send({ type: 'speech', on: e.target.checked, openMic: $('openmic').checked });
  $('openmic').onchange = (e) => send({ type: 'speech', on: $('speech').checked, openMic: e.target.checked });
  const ptt = (down) => { $('ptt').classList.toggle('live', down); send({ type: 'ptt', down }); };
  $('ptt').onmousedown = () => { if ($('ptt').textContent.startsWith('Muted')) send({ type: 'speech', on: true, openMic: false }); else ptt(true); };
  $('ptt').onmouseup = () => ptt(false);
  $('ptt').onmouseleave = () => { if ($('ptt').classList.contains('live') && !$('openmic').checked) ptt(false); };
  let f8 = false;
  window.addEventListener('keydown', (e) => { if (e.key === 'F8') { e.preventDefault(); e.stopPropagation(); if (!f8) { f8 = true; ptt(true); } } }, true);
  window.addEventListener('keyup', (e) => { if (e.key === 'F8') { e.preventDefault(); e.stopPropagation(); f8 = false; ptt(false); } }, true);
  $('saveform').onsubmit = (e) => { e.preventDefault(); addNote(); send({ type: 'save', title: $('title').value.trim() }); };
})();
