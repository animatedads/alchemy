/* Cornerman Teach: offline Library page. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026.
 * No logic here: the client app decides what an edit may do (a secret-shaped field never becomes CONSTANT). */
(function () {
  'use strict';
  const token = new URLSearchParams(location.hash.slice(1)).get('t') || '';
  history.replaceState(null, '', '/library.html');
  const $ = (id) => document.getElementById(id);
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const ws = new WebSocket('ws://' + location.host + '/ws?t=' + encodeURIComponent(token));
  const send = (o) => { if (ws.readyState === 1) ws.send(JSON.stringify(o)); };
  let current = null;

  ws.onopen = () => { $('status').textContent = 'connected (offline is fine)'; };
  ws.onclose = () => { $('status').textContent = 'closed - the local server has stopped'; };
  ws.onmessage = (ev) => {
    const m = JSON.parse(ev.data);
    if (m.type === 'list') list(m);
    else if (m.type === 'lesson') show(m);
    else if (m.type === 'error') $('out').textContent = 'Not done: ' + m.text;
    else if (m.type === 'export') $('out').textContent = JSON.stringify(m.export, null, 1);
    else if (m.type === 'sync') $('out').textContent = 'Sync: ' + JSON.stringify(m);
  };

  function list(m) {
    $('device').textContent = 'device ' + m.device;
    $('queued').textContent = m.queued + ' queued';
    $('rows').innerHTML = m.lessons.map((l) => '<tr data-id="' + esc(l.id) + '"' + (l.id === current ? ' class="sel"' : '') + '><td>' + esc(l.title || '(untitled)')
      + '</td><td>' + esc(l.kind) + '</td><td>' + esc(l.profile) + '</td><td class="state-' + esc(l.state) + '">' + esc(l.state)
      + '</td><td>' + esc(l.version) + '</td><td>' + esc(l.steps) + '</td><td>' + esc(l.ageDays) + 'd</td></tr>').join('');
    document.querySelectorAll('#rows tr').forEach((tr) => { tr.onclick = () => { current = tr.dataset.id; send({ type: 'open', id: current }); }; });
    if (current && !m.lessons.some((l) => l.id === current)) { current = null; $('detail').hidden = true; }
  }

  function describe(s) {
    const loc = s.locator || {};
    if (s.kind === 'COMMAND') return s.form === 'JOB' ? (s.argv || []).map((a) => a.arg).join(' ') : s.text;
    if (s.kind === 'NAVIGATE') return s.url;
    if (s.kind === 'LOCATION') return s.path + (s.note ? ' - ' + s.note : '');
    return (loc.label || loc.name || loc.tag || '') + (s.value !== undefined ? ' = ' + s.value : '') + (s.pageText ? ' "' + s.pageText.text + '"' : '');
  }

  function show(m) {
    current = m.id;
    const l = m.lesson, st = m.state;
    $('detail').hidden = false;
    $('dtitle').textContent = l.title || '(untitled)';
    $('dstate').innerHTML = 'State <b class="state-' + esc(st.state) + '">' + esc(st.state) + '</b>, version ' + esc(st.head)
      + (st.reason ? ' - ' + esc(st.reason) : '') + '<br>sha256 ' + esc(st.headSha256);
    $('title').value = l.title || ''; $('what').value = l.whatThisDoes || ''; $('profile').value = l.profile || 'personal';
    $('rebase').hidden = st.state !== 'CONFLICT';
    $('steps').innerHTML = (l.steps || []).map((s, i) => {
      const flags = (s.flags || []).join(' ');
      const secret = /SECRET|CARD|CREDENTIAL/.test(flags);
      const cls = s.class || '';
      const opts = ['CONSTANT', 'PROFILE', 'ASK', 'NEVER', 'CONFIRM'].map((c) => '<option' + (c === cls ? ' selected' : '') + '>' + c + '</option>').join('');
      return '<li class="' + (secret ? 'secret' : '') + (cls === 'CONFIRM' ? ' confirm' : '') + '"><b>' + esc(s.kind) + '</b> ' + esc(describe(s))
        + (cls ? ' <span class="cls">' + esc(cls) + '</span>' : '') + (flags ? ' <span class="hint">' + esc(flags) + '</span>' : '')
        + (s.userNote ? '<br><i>' + esc(s.userNote) + '</i>' : '')
        + '<br><select data-step="' + i + '"><option value="">class...</option>' + opts + '</select>'
        + ' <button data-note="' + i + '">note</button> <button data-del="' + i + '">remove</button></li>';
    }).join('');
    $('narration').innerHTML = (l.narration || []).map((n) => '<li>' + (n.kind === 'NARRATION' ? 'after step ' + esc(n.afterStep) + ': ' + esc(n.text) : esc(n.kind) + ' (spoken) after step ' + esc(n.afterStep)) + '</li>').join('');
    document.querySelectorAll('#steps select').forEach((s) => { s.onchange = () => { if (s.value) send({ type: 'edit', id: current, ops: { setClass: { step: +s.dataset.step, cls: s.value } } }); }; });
    document.querySelectorAll('#steps button[data-del]').forEach((b) => { b.onclick = () => send({ type: 'edit', id: current, ops: { deleteStep: +b.dataset.del } }); });
    document.querySelectorAll('#steps button[data-note]').forEach((b) => {
      b.onclick = () => { const t = prompt('Note for this step'); if (t !== null) send({ type: 'edit', id: current, ops: { note: { step: +b.dataset.note, text: t } } }); };
    });
  }

  $('savemeta').onclick = () => send({ type: 'edit', id: current, ops: { title: $('title').value, whatThisDoes: $('what').value, profile: $('profile').value } });
  $('approve').onclick = () => send({ type: 'approve', id: current });
  $('export').onclick = () => send({ type: 'export', id: current });
  $('rebase').onclick = () => send({ type: 'rebase', id: current });
  $('delete').onclick = () => { if (confirm('Delete this lesson and every version of it from this computer?')) send({ type: 'delete', id: current }); };
  $('sync').onclick = () => send({ type: 'sync' });
})();
