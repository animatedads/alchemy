/* Cornerman Teach preview kit: a stand-in for the client's WebSocket, so the pages can be looked at and
 * screenshotted without a running client. Development only; not packaged.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 21 Dec 2026. */
(function () {
  'use strict';
  const scenario = window.__cmScenario || 'idle';
  const lessons = [
    { id: 'l-stationery', title: 'Order printer paper from the stationery supplier', kind: 'BROWSER', profile: 'work', state: 'QUEUED', version: 2, steps: 7, ageDays: 0 },
    { id: 'l-kettle', title: 'Watch the price of the 1.7 litre kettle', kind: 'BROWSER', profile: 'personal', state: 'SEALED', version: 3, steps: 4, ageDays: 2, withheld: scenario === 'lib-list' },
    { id: 'l-restart', title: 'Restart the news site after a deploy', kind: 'TERMINAL', profile: 'work', state: 'CONFLICT', version: 4, steps: 5, ageDays: 1, reason: 'Cornerman has version 4 from your other device' },
    { id: 'l-logs', title: '', kind: 'TERMINAL', profile: 'personal', state: 'CAPTURED', version: 1, steps: 3, ageDays: 0 },
    { id: 'l-gdpr', title: 'Update my CV on the jobs board', kind: 'BROWSER', profile: 'work', state: 'REFUSED', version: 1, steps: 6, ageDays: 5, reason: 'PURPOSE_FORBIDDEN: FORBID CV JOB_SEARCH' }
  ];
  const stationery = {
    title: 'Order printer paper from the stationery supplier', whatThisDoes: 'Fills in the order for 5 reams of A4, stops before paying', profile: 'work', kind: 'BROWSER',
    steps: [
      { kind: 'NAVIGATE', url: 'https://stationery.example/order' },
      { kind: 'FIELD', locator: { label: 'Paper size', origin: 'PAGE-DERIVED' }, value: 'A4 80gsm', class: 'CONSTANT' },
      { kind: 'FIELD', locator: { label: 'Quantity (reams)', origin: 'PAGE-DERIVED' }, value: '5', class: 'ASK', userNote: 'Ask me; it changes with the month' },
      { kind: 'FIELD', locator: { label: 'Delivery address', origin: 'PAGE-DERIVED' }, class: 'PROFILE' },
      { kind: 'FIELD', locator: { label: 'Card number', origin: 'PAGE-DERIVED' }, class: 'NEVER', flags: ['SECRET', 'CARD'] },
      { kind: 'CHECK', locator: { label: 'Order total', origin: 'PAGE-DERIVED' }, pageText: { text: '£21.45 inc. VAT' }, userNote: 'Under £30, or ask me' },
      { kind: 'CLICK', locator: { label: 'Place order', origin: 'PAGE-DERIVED' }, class: 'CONFIRM' }
    ],
    narration: [
      { kind: 'NARRATION', afterStep: 2, text: 'we always take the eighty gram paper, the thin one jams' },
      { kind: 'MARK', afterStep: 5 }
    ]
  };
  const restart = {
    title: 'Restart the news site after a deploy', whatThisDoes: 'Checks the service, restarts it and confirms it answers', profile: 'work', kind: 'TERMINAL',
    host: { name: 'newyork1', os: 'Linux amd64' },
    steps: [
      { kind: 'LOCATION', path: '/srv/news-cy', note: 'the site and its config' },
      { kind: 'COMMAND', form: 'JOB', argv: [{ arg: 'systemctl' }, { arg: 'status' }, { arg: 'news-cy' }], class: 'CONSTANT' },
      { kind: 'COMMAND', form: 'JOB', argv: [{ arg: 'sudo' }, { arg: 'systemctl' }, { arg: 'restart' }, { arg: 'news-cy' }], class: 'CONFIRM', flags: ['PRIVILEGE', 'rehearse-first'] },
      { kind: 'COMMAND', form: 'REFERENCE', text: 'journalctl -u news-cy -n 50 | grep -i error', class: 'CONSTANT' },
      { kind: 'COMMAND', form: 'JOB', argv: [{ arg: 'curl' }, { arg: '-sI' }, { arg: 'https://news-cy.com/' }], class: 'CONSTANT' }
    ],
    narration: [{ kind: 'NARRATION', afterStep: 2, text: 'always git pull first', heardAs: 'always get pull first', taughtBy: 'stated-by-user (spoken)' }, { kind: 'NARRATION', afterStep: 3, text: 'Ask Tom first', taughtBy: 'stated-by-user (typed)' }]
  };
  const byId = { 'l-stationery': [stationery, { state: 'QUEUED', head: 2, headSha256: '9f2c41d07ab3e5c18862f0a4d1be75c3e9a0f61d28c4b7e95a13d6f0c2e8b741' }],
    'l-restart': [restart, { state: 'CONFLICT', head: 4, headSha256: '41aa09c3d8e2f7b1065c9d3e8f2a7b4c1d0e9f8a7b6c5d4e3f2a1b0c9d8e7f6a', reason: 'Cornerman has version 4 from your other device' }] };

  class FakeWebSocket {
    constructor() {
      this.readyState = 0;
      setTimeout(() => { this.readyState = 1; if (this.onopen) this.onopen(); this.start(); }, 30);
    }
    emit(o, ms) { setTimeout(() => { if (this.onmessage) this.onmessage({ data: JSON.stringify(o) }); }, ms || 0); }
    start() {
      const s = scenario;
      if (s.startsWith('lib')) {
        const list = s === 'lib-empty' ? [] : lessons;
        this.emit({ type: 'list', lessons: list, device: '3f9a1c07e2b45d68', queued: s === 'lib-empty' ? 0 : 1 }, 10);
        if (s === 'lib-detail') this.emit({ type: 'lesson', id: 'l-stationery', state: byId['l-stationery'][1], lesson: stationery }, 60);
        if (s === 'lib-conflict') this.emit({ type: 'lesson', id: 'l-restart', state: byId['l-restart'][1], lesson: restart, keepOut: 3 }, 60);
        if (s === 'lib-detail') this.emit({ type: 'error', text: 'Card number looks like a secret, so it cannot become CONSTANT.' }, 120);
        return;
      }
      const teaching = s === 'term-teaching' || s === 'term-saved' || s === 'term-drawer';
      if (s === 'term-drawer') setTimeout(() => document.getElementById('railbtn').click(), 200);
      const rec = teaching ? [
        { kind: 'LOCATION', path: '~/srv/news-cy', note: 'the site and its config' },
        { kind: 'COMMAND', form: 'JOB', argv: [{ arg: 'systemctl' }, { arg: 'status' }, { arg: 'news-cy' }], cwd: '~/srv/news-cy', exit: 0, class: 'CONSTANT' },
        { kind: 'COMMAND', form: 'JOB', argv: [{ arg: 'sudo' }, { arg: 'systemctl' }, { arg: 'restart' }, { arg: 'news-cy' }], cwd: '~/srv/news-cy', exit: 0, class: 'CONFIRM', flags: ['PRIVILEGE'] },
        { kind: 'COMMAND', form: 'REFERENCE', text: 'curl -sI https://news-cy.com/ | head -1', cwd: '~/srv/news-cy', exit: 0, class: 'CONSTANT' },
        { kind: 'AVOID', path: '~/diary', rule: 'NEVER_ENTER', class: 'NEVER', note: '' },
        { kind: 'COMMAND', form: 'JOB', argv: [{ arg: 'mysql' }, { arg: '-u' }, { arg: 'news' }, { arg: '--password=<SECRET>' }], cwd: '~/srv/news-cy', exit: 1, class: 'NEVER' }
      ] : [];
      const off = s === 'term-off';
      this.emit({ type: 'state', teaching, steps: rec.length, recorded: rec, cwd: '~/srv/news-cy', speech: teaching || off,
        notes: teaching ? [{ id: 1, text: 'Check status before a restart, always', after: 2, spoken: false },
          { id: 2, text: 'always git pull first', heardAs: 'always get pull first', after: 3, spoken: true },
          { id: 3, text: 'never do any good stuff in here', maybe: 'never do any git stuff in here', after: 3, spoken: true }] : [], openMic: off, muted: false,
        why: off ? '3 commands ran while recording was off. Press Start teaching before the commands (RECORDING_OFF).' : '' }, 10);
      if (off) this.emit({ type: 'notsaved', reason: '3 commands ran while recording was off. Press Start teaching before the commands (RECORDING_OFF).' }, 120);
      const out = '\x1b[32mtom@hc3\x1b[0m:\x1b[34m~/srv/news-cy\x1b[0m$ systemctl status news-cy\r\n'
        + '\x1b[32m\u25cf\x1b[0m news-cy.service - Cyprus news site\r\n     Loaded: loaded (/etc/systemd/system/news-cy.service; enabled)\r\n'
        + '     Active: \x1b[32mactive (running)\x1b[0m since Mon 2026-12-21 07:31:02 GMT; 22min ago\r\n   Main PID: 41822 (rexx)\r\n'
        + '\x1b[32mtom@hc3\x1b[0m:\x1b[34m~/srv/news-cy\x1b[0m$ sudo systemctl restart news-cy\r\n'
        + '\x1b[32mtom@hc3\x1b[0m:\x1b[34m~/srv/news-cy\x1b[0m$ curl -sI https://news-cy.com/ | head -1\r\nHTTP/2 200\r\n'
        + '\x1b[32mtom@hc3\x1b[0m:\x1b[34m~/srv/news-cy\x1b[0m$ ';
      this.emit({ type: 'out', data: s === 'term-idle' ? '\x1b[32mtom@hc3\x1b[0m:\x1b[34m~\x1b[0m$ ' : out }, 40);
      if (teaching) this.emit({ type: 'suggest', kind: 'AVOID', path: '~/srv/news-cy/secrets', text: 'this directory you should never go into' }, 100);
      if (teaching) this.emit({ type: 'heard', text: 'the restart needs sudo, always check status first' }, 80);
      if (s === 'term-saved') this.emit({ type: 'saved', steps: 3, file: '/home/tom/.cornerman-teach/outbox/2026-12-21T0753-restart.json' }, 120);
    }
    send(text) {
      const m = JSON.parse(text);
      if (m.type === 'open' && byId[m.id]) this.emit({ type: 'lesson', id: m.id, state: byId[m.id][1], lesson: byId[m.id][0] }, 20);
      if (m.type === 'teach') this.emit({ type: 'state', teaching: m.on, steps: 0, speech: false }, 10);
    }
    close() {}
  }
  window.WebSocket = FakeWebSocket;
})();
