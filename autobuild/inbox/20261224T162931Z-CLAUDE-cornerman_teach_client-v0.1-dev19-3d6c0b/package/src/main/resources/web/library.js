/* Cornerman Teach: offline Library page. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19-21 Dec 2026;
 * what needs the person, and the look of the desktop app: Claude (Opus 5.6), 24 Dec 2026.
 * No logic here: the client app decides what an edit may do (a secret-shaped field never becomes CONSTANT).
 * The page shows plain words for states and step kinds and keeps the exact code beside them. */
(function () {
  'use strict';
  const token = new URLSearchParams(location.hash.slice(1)).get('t') || '';
  history.replaceState(null, '', '/library.html');
  const $ = (id) => document.getElementById(id);
  const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text !== undefined) e.textContent = text; return e; };
  const ws = new WebSocket('ws://' + location.host + '/ws?t=' + encodeURIComponent(token));
  const send = (o) => { if (ws.readyState === 1) ws.send(JSON.stringify(o)); };
  let current = null, lastExport = null;

  const STATE = {
    CAPTURED: 'Not reviewed', DRAFT: 'Draft', QUEUED: 'Approved, waiting to sync', UPLOADED: 'Sent, not sealed yet',
    SEALED: 'Sealed by Cornerman', REFUSED: 'Refused by Cornerman', CONFLICT: 'Changed on another device'
  };
  const SHORT = { CAPTURED: 'Not reviewed', DRAFT: 'Draft', QUEUED: 'Approved', UPLOADED: 'Sent', SEALED: 'Sealed', REFUSED: 'Refused', CONFLICT: 'Conflict' };
  // why Cornerman said no, in words; an unknown code is shown as it is
  const REASON = {
    PURPOSE_FORBIDDEN: 'A rule of your company forbids this kind of lesson.',
    BAD_SIGNATURE: 'The signature of this computer did not fit. Approve the lesson again.',
    DIGEST_MISMATCH: 'What arrived was not what was signed. Approve the lesson again.', BODY_MISMATCH: 'What arrived was not what was signed. Approve the lesson again.',
    NO_SUCH_DEVICE: 'Cornerman does not know this computer any more. Pair it again.', DEVICE_MISMATCH: 'Cornerman does not know this computer any more. Pair it again.',
    TOO_LARGE: 'The lesson is too long for Cornerman.'
  };
  const plain = (r) => { const code = String(r || '').split(/[: ]/)[0]; return REASON[code] ? REASON[code] + ' (' + r + ')' : String(r || ''); };
  const KIND = { BROWSER: 'Web', TERMINAL: 'Terminal' };
  const VERB = {
    NAVIGATE: 'Go to', FIELD: 'Fill in', CLICK: 'Click', INTEREST: 'Interested in', CHECK: 'Check', SUMMARY: 'Summarise',
    AVOID: 'Never do this here', COMMAND: 'Run', LOCATION: 'Location', DIALOGUE: 'Protocol dialogue', SEND: 'Send', EXPECT: 'Expect'
  };
  const NO_CLASS = ['NAVIGATE', 'INTEREST', 'CHECK', 'SUMMARY', 'AVOID', 'LOCATION'];
  const CLASSES = ['CONSTANT', 'PROFILE', 'ASK', 'CONFIRM', 'NEVER'];
  const CLASS_WORD = { CONSTANT: 'Constant', PROFILE: 'Profile', ASK: 'Ask', CONFIRM: 'Confirm', NEVER: 'Never' };
  const FLAG = { SECRET: 'secret', CARD: 'card', CREDENTIAL: 'credential', CREDENTIAL_SHAPED: 'looks like a credential', PRIVILEGE: 'needs privilege',
    'rehearse-first': 'rehearse first', DESTRUCTIVE: 'destructive', PAYMENT: 'payment' };

  function status(text, cls) { const s = $('status'); s.textContent = text; s.className = 'conn ' + (cls || ''); }
  function say(text, warn) { $('out').textContent = text; $('out').className = 'msg' + (warn ? ' warn' : ''); }
  ws.onopen = () => status('Ready, also offline', 'ok');
  ws.onclose = () => status('Stopped. Close this tab and open the Library again.', 'lost');
  ws.onmessage = (ev) => {
    const m = JSON.parse(ev.data);
    if (m.type === 'list') { list(m); learned(m.learned || {}); connect(m.connect || {}); }
    else if (m.type === 'lesson') show(m);
    else if (m.type === 'error') { say('Not changed: ' + m.text, true); if (current) send({ type: 'open', id: current }); }
    else if (m.type === 'export') { lastExport = JSON.stringify(m.export, null, 1); $('exportpre').textContent = lastExport; $('exportbox').hidden = false; say('Export ready below.'); }
    else if (m.type === 'sync') say(syncText(m), m.status !== 'DONE');
  };

  function syncText(m) {
    if (m.status === 'NOT_PAIRED') return 'This device is not paired with Cornerman, so nothing was sent. Pair it with: teach pair, and the code from your Cornerman page. (NOT_PAIRED)';
    if (m.held) return 'Held back: ' + m.held + (m.held === 1 ? ' lesson goes' : ' lessons go') + ' into a folder it says never to enter. Open it and take those steps out. (KEEP_OUT_BROKEN)';
    if (m.status === 'DONE') return 'Sync done: ' + (m.sent || 0) + ' sent, ' + (m.queued || 0) + ' still waiting. (DONE)';
    return 'Sync incomplete: ' + (m.sent || 0) + ' sent, ' + (m.uncertain || 0) + ' not confirmed; they stay queued and go next time. (' + m.status + ')';
  }

  function badge(state, short) {
    const b = el('span', 'badge s-' + state, (short ? SHORT : STATE)[state] || state);
    b.title = state;
    return b;
  }

  function list(m) {
    $('device').textContent = 'This device: ' + String(m.device || '').slice(0, 8);
    $('device').title = 'Device id ' + m.device;
    $('queued').textContent = m.queued ? m.queued + ' waiting to sync' : 'Nothing waiting to sync';
    $('sync').disabled = false;
    const rows = $('rows');
    rows.textContent = '';
    m.lessons.forEach((l) => {
      const tr = el('tr');
      tr.dataset.id = l.id;
      tr.tabIndex = 0;
      if (l.id === current) tr.className = 'sel';
      const a = el('td');
      a.appendChild(el('span', 'lt' + (l.title ? '' : ' untitled'), l.title || 'Untitled lesson'));
      const meta = el('span', 'lm');
      meta.appendChild(el('span', '', KIND[l.kind] || l.kind));
      meta.appendChild(el('span', '', l.profile === 'work' ? 'Work' : 'Personal'));
      meta.appendChild(el('span', '', l.steps === 1 ? '1 step' : l.steps + ' steps'));
      meta.appendChild(el('span', '', l.ageDays === 0 ? 'today' : l.ageDays === 1 ? 'yesterday' : l.ageDays + ' days ago'));
      a.appendChild(meta);
      meta.prepend(l.withheld ? withheldBadge() : badge(l.state, true));
      tr.append(a);
      tr.onclick = () => open(l.id);
      tr.onkeydown = (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); open(l.id); } };
      rows.appendChild(tr);
    });
    $('count').textContent = m.lessons.length ? String(m.lessons.length) : '';
    $('none').hidden = m.lessons.length > 0;
    if (current && !m.lessons.some((l) => l.id === current)) home();
    overview(m.lessons);
  }

  function withheldBadge() { const b = el('span', 'badge s-WITHHELD', 'Look again'); b.title = 'An agent could not find a step'; return b; }
  function open(id) { current = id; say(''); send({ type: 'open', id: id }); }
  function home() {
    current = null;
    $('detail').hidden = true; $('pick').hidden = false; $('lessonacts').hidden = true;
    $('home').setAttribute('aria-current', 'page');
    document.body.classList.remove('reading');
    document.querySelectorAll('#rows tr').forEach((tr) => tr.classList.remove('sel'));
  }
  $('home').onclick = () => { say(''); home(); };

  /* with no lesson open: what needs the person, why, and one button for each */
  function need(l) {
    if (l.withheld) return ['amber', 'An agent could not find a step of it. Agents do not get this lesson until you have looked.', 'Look at it'];
    if (l.state === 'CONFLICT') return ['amber', 'It was changed on another device too. Open it to keep your version.', 'Open it'];
    if (l.state === 'REFUSED') return ['amber', 'Cornerman did not take it. ' + plain(l.reason), 'Open it'];
    if (l.state === 'CAPTURED') return ['', 'You taught it ' + (l.ageDays === 0 ? 'today' : l.ageDays === 1 ? 'yesterday' : l.ageDays + ' days ago') + '. No agent gets it until you have checked it.', 'Check it'];
    if (l.state === 'DRAFT') return ['', 'You changed it. No agent gets this version until you approve it.', 'Check it'];
    return null;
  }
  function overview(lessons) {
    const p = $('pick');
    p.textContent = '';
    const todo = lessons.filter(need);
    if (!lessons.length) {
      p.append(el('h1', '', 'Teach your first task'), el('p', '', 'Do it once and Cornerman writes down the steps. They come here for you to check. No agent gets them before you approve.'));
      [['On a web page', 'cornerman-teach browse'], ['In a terminal', 'cornerman-teach terminal']].forEach((x) => {
        const c = el('div', 'card need'); const d = el('p', '', 'Run '); d.appendChild(el('code', '', x[1]));
        c.append(el('h3', '', x[0]), d); p.appendChild(c);
      });
      return;
    }
    const ready = lessons.length - todo.length;
    const readyText = ready === 0 ? 'No lesson is ready yet.' : ready === 1 ? 'One lesson is approved.' : ready + ' lessons are approved.';
    p.append(el('h1', '', !todo.length ? 'Nothing needs you' : todo.length === 1 ? 'One lesson needs you' : todo.length + ' lessons need you'), el('p', '', readyText));
    todo.sort((a, b) => (need(b)[0] === 'amber') - (need(a)[0] === 'amber')).forEach((l) => {
      const n = need(l), c = el('div', 'card need ' + n[0]), b = el('button', n[0] ? '' : 'primary', n[2]);
      b.type = 'button'; b.dataset.open = l.id;
      b.setAttribute('aria-label', n[2] + ': ' + (l.title || 'Untitled lesson'));
      b.onclick = () => open(l.id);
      c.append(el('h3', '', l.title || 'Untitled lesson'), el('p', '', n[1]), b);
      p.appendChild(c);
    });
    p.appendChild(el('p', 'note', 'Everything here works offline. Lessons are kept encrypted on this computer. Approving signs a version with this computer\u2019s key; Cornerman seals it when you next sync.'));
  }

  function stepParts(s) {
    const loc = s.locator || {};
    if (s.kind === 'COMMAND') return { code: s.form === 'JOB' ? (s.argv || []).map((a) => a.arg).join(' ') : s.text, extra: s.cwd ? 'in ' + s.cwd + (s.cwdAfter ? ', moves to ' + s.cwdAfter : '') : '' };
    if (s.kind === 'NAVIGATE') return { code: s.url };
    if (s.kind === 'LOCATION') return { code: s.path, extra: s.note || '' };
    if (s.kind === 'AVOID' && s.path) return { code: s.path, extra: s.note || 'agents keep out of this folder' };
    const name = loc.label || loc.name || loc.tag || 'this part of the page';
    return { text: name, val: s.value !== undefined && s.value !== '' ? s.value : '', page: s.pageText ? s.pageText.text : '' };
  }

  function show(m) {
    current = m.id;
    const l = m.lesson, st = m.state;
    $('detail').hidden = false;
    $('pick').hidden = true;
    $('lessonacts').hidden = false;
    $('home').removeAttribute('aria-current');
    document.body.classList.add('reading');
    document.querySelectorAll('#rows tr').forEach((tr) => tr.classList.toggle('sel', tr.dataset.id === current));
    if (document.activeElement !== $('title')) $('title').value = l.title || '';
    $('what').value = l.whatThisDoes || '';
    $('profile').value = l.profile || 'personal';

    const ds = $('dstate');
    ds.textContent = '';
    ds.appendChild(badge(st.state, false));
    ds.appendChild(el('code', '', st.state));
    ds.appendChild(el('span', '', 'Version ' + st.head));
    ds.appendChild(el('span', '', KIND[l.kind] || l.kind || ''));
    if (l.host && l.host.name) ds.appendChild(el('span', '', 'Host ' + l.host.name));
    const sha = el('code', '', String(st.headSha256 || '').slice(0, 12));
    sha.title = 'SHA-256 ' + st.headSha256;
    ds.appendChild(sha);
    if (st.reason) ds.appendChild(el('span', 'why', plain(st.reason)));

    $('rebase').hidden = st.state !== 'CONFLICT';
    $('approve').disabled = st.state === 'QUEUED' || st.state === 'SEALED' || st.state === 'UPLOADED';
    $('approve').textContent = st.state === 'SEALED' ? 'Sealed' : st.state === 'QUEUED' || st.state === 'UPLOADED' ? 'Approved' : 'Approve on this device';

    $('keepout').hidden = !m.keepOut;
    $('keepouttext').textContent = (m.keepOut === 1 ? '1 step goes' : m.keepOut + ' steps go') + ' into a folder this lesson says never to enter. Until they are taken out, this lesson cannot be approved, exported or sent.';
    if (m.keepOut) { $('approve').disabled = true; $('exportbox').hidden = true; }
    $('export').disabled = !!m.keepOut;
    report(m.report);

    const ol = $('steps');
    ol.textContent = '';
    (l.steps || []).forEach((s, i) => {
      const cls = s.class || '';
      const li = el('li', cls ? 'c-' + cls : '');
      const body = el('div', 'body');
      body.appendChild(el('span', 'verb', s.kind === 'AVOID' && s.path ? 'Never go into' : (VERB[s.kind] || s.kind)));
      const p = stepParts(s);
      const what = el('span', 'what');
      if (p.code !== undefined) what.appendChild(el('code', '', p.code));
      else {
        what.appendChild(document.createTextNode(p.text));
        if (p.val) { what.appendChild(document.createTextNode(' ')); what.appendChild(el('span', 'val', '= ' + p.val)); }
        if (p.page) { what.appendChild(document.createTextNode(' ')); what.appendChild(el('span', 'page', '\u201c' + p.page + '\u201d')); }
      }
      body.appendChild(what);
      if (p.extra) body.appendChild(el('span', 'verb', p.extra));
      const flags = (s.flags || []);
      if (flags.length) {
        const f = el('div', 'flags');
        flags.forEach((x) => f.appendChild(el('span', 'flag', FLAG[x] || x.toLowerCase().replace(/_/g, ' '))));
        body.appendChild(f);
      }
      if (s.userNote) body.appendChild(el('div', 'unote', s.userNote));
      const side = el('div', 'side');
      const sel = el('select');
      if ((NO_CLASS.includes(s.kind) && !cls) || (s.kind === 'AVOID' && s.path)) sel.hidden = true; // a keep-out rule is always Never
      sel.dataset.step = String(i);
      sel.setAttribute('aria-label', 'How the agent treats step ' + (i + 1));
      const none = el('option', '', 'Choose how...');
      none.value = '';
      sel.appendChild(none);
      CLASSES.forEach((c) => { const o = el('option', '', CLASS_WORD[c]); o.value = c; if (c === cls) o.selected = true; sel.appendChild(o); });
      sel.onchange = () => { if (sel.value) send({ type: 'edit', id: current, ops: { setClass: { step: i, cls: sel.value } } }); };
      side.appendChild(sel);
      const row = el('div', 'row');
      const nb = el('button', 'quiet', s.userNote ? 'Edit note' : 'Add note');
      nb.type = 'button';
      nb.dataset.note = String(i);
      nb.onclick = () => noteEditor(body, i, s.userNote || '');
      const rb = el('button', 'quiet', 'Remove');
      rb.type = 'button';
      rb.dataset.del = String(i);
      rb.onclick = () => send({ type: 'edit', id: current, ops: { deleteStep: i } });
      row.append(nb, rb);
      side.appendChild(row);
      li.append(body, side);
      ol.appendChild(li);
    });

    const nar = l.narration || [];
    $('narrationblock').hidden = nar.length === 0;
    const ul = $('narration');
    ul.textContent = '';
    nar.forEach((n, i) => {
      const li = el('li');
      li.appendChild(el('span', 'when', Number(n.afterStep) > 0 ? 'After step ' + n.afterStep + ': ' : 'Before the first step: '));
      li.appendChild(document.createTextNode(n.kind === 'NARRATION' ? '\u201c' + n.text + '\u201d' : 'a spoken mark (' + String(n.kind).toLowerCase() + ')'));
      if (n.heardAs) li.appendChild(el('span', 'when', ' heard as \u201c' + n.heardAs + '\u201d'));
      const tools = el('span', 'ntools');
      if (n.kind === 'NARRATION') { const e = el('button', 'quiet', 'Edit'); e.type = 'button'; e.dataset.nedit = String(i); e.onclick = () => noteEditor(li, i, n.text, true); tools.appendChild(e); }
      const r = el('button', 'quiet', 'Remove'); r.type = 'button'; r.dataset.ndel = String(i); r.onclick = () => send({ type: 'edit', id: current, ops: { narrationDelete: i } }); tools.appendChild(r);
      li.appendChild(tools);
      ul.appendChild(li);
    });
  }

  // dev13: what corrections have taught, and a way to take it back
  function learned(pairs) {
    const keys = Object.keys(pairs).reverse();
    $('learned').hidden = !keys.length;
    $('learnedcount').textContent = keys.length ? String(keys.length) : '';
    const ul = $('learnedlist');
    ul.textContent = '';
    keys.forEach((k) => {
      const li = el('li');
      li.appendChild(el('span', '', pairs[k] === k ? '\u201c' + k + '\u201d is left as heard' : '\u201c' + k + '\u201d may be \u201c' + pairs[k] + '\u201d'));
      const b = el('button', 'quiet', 'Forget');
      b.type = 'button';
      b.setAttribute('aria-label', 'Forget ' + k);
      b.onclick = () => send({ type: 'forget', heard: k });
      li.appendChild(b);
      ul.appendChild(li);
    });
  }
  // dev15: how an agent on this computer reads the lessons, and what it said about them
  function connect(c) {
    $('connect').hidden = !c.path;
    if (!c.path) return;
    $('concmd').textContent = c.command;
    $('conjson').textContent = JSON.stringify(c.json, null, 1);
  }
  function report(r) {
    $('report').hidden = !r;
    if (!r) return;
    const list = (a) => (a.length === 1 ? 'step ' : 'steps ') + a.join(', ');
    const when = new Date(r.at).toLocaleString([], { dateStyle: 'medium', timeStyle: 'short' });
    const parts = [];
    if (r.notFound.length) parts.push('could not find ' + list(r.notFound));
    if (r.failed.length) parts.push((r.notFound.length ? 'and ' : '') + list(r.failed) + ' failed');
    $('reporttext').textContent = parts.length
      ? 'An agent (' + r.by + ') used this lesson on ' + when + ': ' + parts.join(' ') + '.' + (r.notFound.length ? ' Agents do not get its steps until you change the lesson or say it is right.' : '')
      : 'An agent (' + r.by + ') used this lesson on ' + when + ' and every step it reported worked.';
    $('report').classList.toggle('good', !parts.length);
    $('reportok').textContent = parts.length ? 'The lesson is right' : 'Clear';
  }
  $('reportok').onclick = () => { send({ type: 'reportOk', id: current }); };
  $('forgetall').onclick = () => send({ type: 'forgetAll' });

  function noteEditor(body, i, text, spoken) {
    if (body.querySelector('.noteedit')) return;
    const box = el('form', 'noteedit');
    const inp = el('input');
    inp.value = text;
    inp.placeholder = 'What the agent should know about this step';
    const ok = el('button', '', 'Save note');
    ok.type = 'submit';
    const no = el('button', 'quiet', 'Cancel');
    no.type = 'button';
    box.append(inp, ok, no);
    box.onsubmit = (e) => { e.preventDefault(); send({ type: 'edit', id: current, ops: spoken ? { narrationEdit: { index: i, text: inp.value } } : { note: { step: i, text: inp.value } } }); };
    no.onclick = () => box.remove();
    inp.onkeydown = (e) => { if (e.key === 'Escape') box.remove(); };
    body.appendChild(box);
    inp.focus();
  }

  $('savemeta').onclick = () => { send({ type: 'edit', id: current, ops: { title: $('title').value, whatThisDoes: $('what').value, profile: $('profile').value } }); say('Saved as a new draft version.'); };
  $('title').onkeydown = (e) => { if (e.key === 'Enter') { e.preventDefault(); $('savemeta').click(); } };
  $('approve').onclick = () => { send({ type: 'approve', id: current }); say('Approved on this device. It goes to Cornerman at the next sync.'); };
  $('keepoutfix').onclick = () => { send({ type: 'takeout', id: current }); say('Taken out. The old copy, with what was in that folder, is deleted from this computer. Check this one, then approve it.'); };
  $('export').onclick = () => send({ type: 'export', id: current });
  $('rebase').onclick = () => send({ type: 'rebase', id: current });
  $('delete').onclick = () => { $('delconfirm').hidden = false; $('delete').hidden = true; $('delno').focus(); };
  $('delno').onclick = () => { $('delconfirm').hidden = true; $('delete').hidden = false; };
  $('delyes').onclick = () => { send({ type: 'delete', id: current }); $('delconfirm').hidden = true; $('delete').hidden = false; say('Deleted from this computer. If Cornerman had it, the erase goes at the next sync.'); };
  $('copyexport').onclick = () => { if (lastExport && navigator.clipboard) navigator.clipboard.writeText(lastExport).then(() => say('Export copied.'), () => say('Copy was blocked by the browser; select the text instead.', true)); };
  $('back').onclick = () => { const id = current; home(); const r = document.querySelector('#rows tr[data-id="' + CSS.escape(id) + '"]'); if (r) r.focus(); };
  $('closeexport').onclick = () => { $('exportbox').hidden = true; };
  $('sync').onclick = () => { $('sync').disabled = true; say('Syncing...'); send({ type: 'sync' }); setTimeout(() => { $('sync').disabled = false; }, 4000); };
})();
