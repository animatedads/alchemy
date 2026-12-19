/* Cornerman Teach: Teach Terminal page script. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026.
 * The launch token is in the URL fragment (never sent to the server on page load) and is
 * presented once, on the WebSocket. No logic here: the client app decides what is recorded. */
(function () {
  'use strict';
  const token = new URLSearchParams(location.hash.slice(1)).get('t') || '';
  history.replaceState(null, '', '/');
  const $ = (id) => document.getElementById(id);
  const term = new Terminal({ cursorBlink: true, convertEol: false, fontSize: 14 });
  term.open($('term'));
  let teaching = false;
  const ws = new WebSocket('ws://' + location.host + '/ws?t=' + encodeURIComponent(token));
  const send = (o) => { if (ws.readyState === 1) ws.send(JSON.stringify(o)); };

  function fit() {
    const el = $('term');
    const ctx = document.createElement('canvas').getContext('2d');
    ctx.font = '14px courier-new, courier, monospace';
    const cw = ctx.measureText('W').width || 8.4, ch = Math.ceil(14 * 1.2);
    const cols = Math.max(20, Math.floor(el.clientWidth / cw));
    const rows = Math.max(5, Math.floor(el.clientHeight / ch));
    term.resize(cols, rows);
    send({ type: 'resize', cols, rows });
  }

  ws.onopen = () => { $('status').textContent = 'connected'; fit(); term.focus(); };
  ws.onclose = () => { $('status').textContent = 'closed - the local server has stopped'; };
  ws.onmessage = (ev) => {
    const m = JSON.parse(ev.data);
    if (m.type === 'out') term.write(m.data);
    else if (m.type === 'state') {
      teaching = !!m.teaching;
      document.body.classList.toggle('teaching', teaching);
      $('teach').textContent = teaching ? 'Stop teaching' : 'Start teaching';
      $('teach').classList.toggle('on', teaching);
      $('steps').textContent = m.steps + ' steps';
      $('speech').checked = !!m.speech;
      $('openmic').disabled = !m.speech; $('openmic').checked = !!m.openMic;
      $('ptt').disabled = !m.speech || !!m.openMic;
      $('ptt').textContent = m.muted ? 'Muted - click to unmute' : (m.openMic ? 'Listening' : 'Hold to talk');
      if (m.speechNote) $('heard').textContent = m.speechNote;
    } else if (m.type === 'heard') {
      $('heard').textContent = 'Heard: ' + m.text;
    } else if (m.type === 'command') {
      $('heard').textContent = 'Command: ' + m.text;
    } else if (m.type === 'saved') {
      $('saved').textContent = 'Saved ' + m.steps + ' steps for review: ' + m.file;
    }
  };
  term.onData((d) => send({ type: 'input', data: d }));
  window.addEventListener('resize', fit);
  $('teach').onclick = () => send({ type: 'teach', on: !teaching });
  $('keep').onchange = (e) => send({ type: 'keepOutput', on: e.target.checked });
  $('locform').onsubmit = (e) => {
    e.preventDefault();
    if ($('locpath').value.trim()) send({ type: 'location', path: $('locpath').value.trim(), note: $('locnote').value.trim() });
    $('locpath').value = ''; $('locnote').value = '';
  };
  $('speech').onchange = (e) => send({ type: 'speech', on: e.target.checked, openMic: $('openmic').checked });
  $('openmic').onchange = (e) => send({ type: 'speech', on: $('speech').checked, openMic: e.target.checked });
  const ptt = (down) => send({ type: 'ptt', down });
  $('ptt').onmousedown = () => { if ($('ptt').textContent.startsWith('Muted')) send({ type: 'speech', on: true, openMic: false }); else ptt(true); };
  $('ptt').onmouseup = () => ptt(false);
  $('ptt').onmouseleave = () => ptt(false);
  let f8 = false;
  window.addEventListener('keydown', (e) => { if (e.key === 'F8') { e.preventDefault(); e.stopPropagation(); if (!f8) { f8 = true; ptt(true); } } }, true);
  window.addEventListener('keyup', (e) => { if (e.key === 'F8') { e.preventDefault(); e.stopPropagation(); f8 = false; ptt(false); } }, true);
  $('saveform').onsubmit = (e) => { e.preventDefault(); send({ type: 'save', title: $('title').value.trim() }); };
})();
