/* rules_page.js: the page of the rules plugin. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28.
   It runs in the frame of Cornerman's core without an origin: it stores nothing and reaches nothing but the tools that the manifest
   names. Text of a customer goes into the page as text only (el puts strings in as text nodes; there is no innerHTML here). */
'use strict';
const app = document.getElementById('app'), told = document.getElementById('told');

/* ---- the way to Cornerman ---- */
const waits = new Map(); let calls = 0;
addEventListener('message', e => { if (e.source !== parent) return; const w = waits.get(e.data?.id); if (w) { waits.delete(e.data.id); w(e.data); } });
const ask = (method, params) => new Promise(done => { const id = ++calls; waits.set(id, done); parent.postMessage({ jsonrpc: '2.0', id, method, params }, '*'); });
async function tool(name, args) {
  const m = await ask('tools/call', { name: 'rules.' + name, arguments: args || {} });
  if (m.error) throw Error(m.error.message);
  const s = m.result.structuredContent || {};
  if (m.result.isError || s.error) { const e = Error(s.detail || 'Cornerman could not do this'); e.code = s.code || s.error; throw e; }
  return s;
}
const CHANGES = new Set(['hole_fill', 'release', 'promote', 'rollback', 'case_put']);
function words(e, name) {
  if (CHANGES.has(name) && e.code === 'REFUSED_SCOPE') return 'This account may look and try, and may not change anything. Nothing was changed.';
  const t = e.message.trim();
  return t.charAt(0).toUpperCase() + t.slice(1) + (/[.!?]$/.test(t) ? '' : '.');
}

/* ---- making the page ---- */
function el(tag, props, ...inside) {
  const n = document.createElement(tag);
  for (const [k, v] of Object.entries(props || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k === 'on') n.addEventListener(tag === 'form' ? 'submit' : 'click', v);
    else if (k === 'value') n.value = v; else n.setAttribute(k, v === true ? '' : v);
  }
  n.append(...inside.flat(9).filter(x => x !== undefined && x !== null && x !== false && x !== ''));
  return n;
}
const p = (text, cls) => el('p', { class: cls }, text);
const button = (text, on, cls, more) => el('button', { type: 'button', class: cls, on, ...more }, text);
let ids = 0;
const say = text => { told.textContent = ''; setTimeout(() => { told.textContent = text; }, 30); };
const trouble = (box, text) => { box.replaceChildren(el('p', { class: 'trouble', role: 'alert' }, text)); };

/* one press, one call: until the answer is there no button works */
let busy = false;
async function act(name, args, box, then) {
  if (busy) return;
  busy = true; app.setAttribute('aria-busy', 'true');
  const off = [...app.querySelectorAll('button:enabled')], back = document.activeElement; off.forEach(b => { b.disabled = true; });
  try { const r = await tool(name, args); busy = false; off.forEach(b => { b.disabled = false; }); await then(r); }
  catch (e) { trouble(box, words(e, name)); }
  finally { busy = false; app.removeAttribute('aria-busy'); off.forEach(b => { b.disabled = false; }); if (back && back.isConnected && document.activeElement === document.body) back.focus(); }
}
const count = (n, one, many) => n + ' ' + (Number(n) === 1 ? one : many);
const stagesOf = s => el('dl', { class: 'stages' }, ['dev', 'live', 'prod'].map(k => el('div', {}, el('dt', {}, k), el('dd', {}, s && s[k] ? 'release ' + s[k] : 'nothing yet'))));
const show = v => typeof v === 'boolean' ? (v ? 'yes' : 'no') : Array.isArray(v) ? v.map(show).join(', ') : v !== null && typeof v === 'object' ? Object.entries(v).map(([k, x]) => k + ' ' + show(x)).join(', ') : String(v);

/* ---- all endpoints ---- */
async function home(focus) {
  let r;
  try { r = await tool('endpoints'); }
  catch (e) { app.replaceChildren(el('h1', {}, 'Your decisions'), p(words(e), 'trouble'), button('Try again', () => home(true), 'main')); return; }
  const list = r.endpoints || [];
  const head = el('h1', { tabindex: -1 }, 'Your decisions');
  app.replaceChildren(head, ...list.length
    ? [el('ul', { class: 'list' }, list.map(x => el('li', {}, el('h2', {}, button(x.title || x.endpoint, () => open(x.endpoint), 'link')), x.title ? el('code', {}, x.endpoint) : null, stagesOf(x.stages))))]
    : [p('There is no decision here yet.'), p('Ask your agent, for example: "Make a decision checkPermitted in Cornerman: a buyer under 18 is refused, everybody else may buy." It then appears on this page, with the cases that you have not settled.')]);
  if (focus) head.focus();
}

/* ---- one endpoint ---- */
let now = null;                      /* the endpoint that is open: name, info, skip */
async function open(name, tab, note) {
  let r;
  try { r = await tool('endpoints', { endpoint: name }); }
  catch (e) { app.replaceChildren(button('All decisions', () => home(true), 'link'), p(words(e), 'trouble')); return; }
  now = { name, info: r.endpoints[0], skip: now && now.name === name ? now.skip : [] };
  const body = el('div', { id: 'panel', role: 'tabpanel', tabindex: -1 });
  const tabs = [['holes', 'Holes', holes], ['try', 'Try it', tryIt], ['rules', 'Rules', rules], ['release', 'Release', release]];
  const go = (key, focus) => {
    bar.querySelectorAll('button').forEach(b => { const on = b.id === 'tab-' + key; b.setAttribute('aria-selected', on); b.tabIndex = on ? 0 : -1; if (on && focus) b.focus(); });
    body.setAttribute('aria-labelledby', 'tab-' + key); body.replaceChildren(p('Looking.', 'soft')); tabs.find(t => t[0] === key)[2](body);
  };
  now.go = go;
  const bar = el('div', { class: 'tabs', role: 'tablist', 'aria-label': 'About this decision' }, tabs.map(([key, text]) => el('button', { type: 'button', role: 'tab', id: 'tab-' + key, 'aria-controls': 'panel', on: () => go(key) }, text)));
  bar.addEventListener('keydown', e => {
    const at = tabs.findIndex(t => 'tab-' + t[0] === document.activeElement.id), to = { ArrowRight: at + 1, ArrowLeft: at - 1, Home: 0, End: tabs.length - 1 }[e.key];
    if (to === undefined || at < 0 || busy) return; e.preventDefault(); go(tabs[(to + tabs.length) % tabs.length][0], true);
  });
  const x = now.info, head = el('h1', { tabindex: -1 }, x.title || x.endpoint);
  app.replaceChildren(button('All decisions', () => home(true), 'link'), head, x.title ? el('code', {}, x.endpoint) : '', stagesOf(x.stages), bar, body);
  go(tab || 'holes'); if (note) say(note); else head.focus();
}

/* ---- holes ---- */
async function holes(body, before) {
  const name = now.name; let r;
  try { r = await tool('holes', { endpoint: name, ...(now.skip.length ? { skip: now.skip.join(' ') } : {}) }); }
  catch (e) { body.replaceChildren(p(words(e), 'trouble')); return; }
  if (now.name === name) hole(body, r, before);
}
function hole(body, r, before) {
  const box = el('div'), h = r.hole, notes = r.notes || [], out = [before ? el('p', { class: 'done' }, before) : ''];
  const back = now.skip.length ? button('Show again what you put aside (' + now.skip.length + ')', () => { now.skip = []; holes(body); }, 'link') : '';
  if (!h) out.push(p(r.says.replace(/ Release it to dev to try it\.$/, '')), el('div', { class: 'row' }, button('Go to release', () => now.go('release', true), 'main')), back);
  else {
    const kind = { GAP: 'No rule covers this', CONFLICT: 'Two rules disagree', DATA: 'Nobody has said this yet' }[h.kind] || h.kind;
    out.push(el('p', { class: 'soft' }, count(r.left, 'hole is', 'holes are') + ' open.' + (r.proved ? '' : ' Not every case could be looked at, so there may be more.')),
      el('div', { class: 'hole' }, el('p', { class: 'kind' }, kind), p(h.says)));
    const pick = (c, value) => act('hole_fill', { endpoint: now.name, hole: h.id, choice: c.choice, ...(value === undefined ? {} : { value }), reason: 'chosen on the page' }, box, n => {
      const done = 'Settled: ' + c.says + (value === undefined ? '' : ' (' + value + ')') + '. Callers see it after a release.' + (n.alsoUsedBy ? ' These use the same rules: ' + n.alsoUsedBy.join(', ') + '.' : '');
      hole(body, n, done); say(done); body.focus();
    });
    const one = c => {
      if (!c.needsValue) return button(c.says, () => pick(c));
      const id = 'v' + ++ids, i = el('input', { id, autocomplete: 'off' });
      return el('form', { on: e => { e.preventDefault(); if (i.value.trim() === '') { trouble(box, 'Write a value first.'); i.focus(); } else pick(c, i.value.trim()); } }, el('label', { for: id }, c.says), el('div', { class: 'row' }, i, el('button', { type: 'submit' }, 'Use this value')));
    };
    const here = h.choices.filter(c => !c.everywhere), all = h.choices.filter(c => c.everywhere);
    if (h.kind !== 'DATA') out.push(el('h2', {}, h.question));
    if (here.length) out.push(el('div', { class: 'choices' }, here.map(one)));
    else if (h.sampled) out.push(p('Only some values were tried here, so a rule for exactly these cases cannot be written. Settle it for every case, or ask your agent for a rule.', 'soft'));
    if (all.length) out.push(el('h2', {}, 'Or settle this and every other case that no rule covers'), el('div', { class: 'choices' }, all.map(one)));
    out.push(box, el('div', { class: 'row' }, button('Later', () => { now.skip.push(h.id); holes(body).then(() => body.focus()); }), back), p('A choice changes the rules, not what callers get. That changes with a release.', 'soft'));
  }
  if (notes.length) out.push(el('h2', {}, 'Also worth knowing'), el('ul', {}, notes.map(n => el('li', {}, n))));
  body.replaceChildren(...out.flat().filter(x => x !== ''));
}

/* ---- try it ---- */
const NUMBER = /^-?(0|[1-9]\d*)(\.\d+)?$/;
/* the JSON text of one value. A number goes as it was typed: JavaScript would round a long one */
const numberText = t => NUMBER.test(t) ? t : JSON.stringify(t);
function field(name, s, title, need, prefix) {
  const id = prefix + ++ids, hint = id + 'h', wrong = el('p', { class: 'wrong', id: id + 'w' }), type = s.type; let input, read;
  const put = (tag, more, ...kids) => el(tag, { id, 'aria-describedby': hint + ' ' + id + 'w', autocomplete: 'off', ...more }, ...kids);
  let help = title && title !== name ? name : '';
  if (type === 'array' && s.items && s.items.type === 'object') {
    const rows = el('div'), all = [];
    const add = () => { const cols = Object.entries(s.items.properties).map(([k, c]) => field(k, c, c.description, (s.items.required || []).includes(k), 'c')); const row = { cols }; row.node = el('div', { class: 'rows' }, cols.map(c => c.node), button('Take this row away', () => { all.splice(all.indexOf(row), 1); row.node.remove(); }, 'link')); all.push(row); rows.append(row.node); return row; };
    const node = el('fieldset', { class: 'rows', id }, el('legend', {}, title || name), rows, button('Add a row', () => add().node.querySelector('input,select').focus()), wrong);
    return { name, node, wrong, input: node, read: () => '[' + all.map(r => '{' + r.cols.map(c => [c.name, c.read()]).filter(x => x[1] !== undefined).map(([k, v]) => JSON.stringify(k) + ':' + v).join(',') + '}').join(',') + ']' };
  }
  if (type === 'array') {
    input = put('textarea', { rows: 3 }); help = [help, 'One on each line'].filter(Boolean).join('. ');
    read = () => { const a = input.value.split('\n').map(x => x.trim()).filter(Boolean); return need || a.length ? '[' + a.map(x => s.items && /number|integer/.test(s.items.type) ? numberText(x) : JSON.stringify(x)).join(',') + ']' : undefined; };
  } else if (s.enum || type === 'boolean') {
    const v = s.enum || [true, false]; input = put('select', {}, el('option', { value: '' }, 'Choose'), v.map((x, i) => el('option', { value: i }, show(x)))); input.value = '';
    read = () => input.value === '' ? undefined : JSON.stringify(v[Number(input.value)]);
  } else {
    const number = type === 'number' || type === 'integer';
    input = put('input', { inputmode: number ? 'decimal' : null, type: s.format === 'date' ? 'date' : 'text' });
    if (number) help = [help, s.minimum !== undefined && s.maximum !== undefined ? s.minimum + ' to ' + s.maximum : s.minimum !== undefined ? 'From ' + s.minimum : s.maximum !== undefined ? 'Up to ' + s.maximum : ''].filter(Boolean).join('. ');
    read = () => { const t = input.value.trim(); return t === '' ? undefined : number ? numberText(t) : JSON.stringify(input.value); };
  }
  return { name, input, wrong, read, node: el('div', { class: 'field' }, el('label', { for: id }, title || name, need ? '' : ' (not needed)'), el('p', { class: 'soft', id: hint }, help), input, wrong) };
}
async function tryIt(body, stage) {
  const name = now.name, has = now.info.stages || {}, at = ['dev', 'live', 'prod'].filter(s => has[s]);
  if (!at.length) { body.replaceChildren(p('There is no release to try yet. Put one into dev: callers do not use dev unless they ask for it.'), el('div', { class: 'row' }, button('Go to release', () => now.go('release', true), 'main'))); return; }
  stage = at.includes(stage) ? stage : at[0]; let d;
  try { d = await tool('describe', { endpoint: name, of: stage }); } catch (e) { body.replaceChildren(p(words(e), 'trouble')); return; }
  if (now.name !== name) return;
  const post = Object.values(d.openapi.paths)[0].post, props = post.requestBody.content['application/json'].schema.properties.parameters.properties || {};
  const fields = (d.parameters || []).map(x => field(x.name, props[x.name] || { type: 'string' }, x.title, x.required, 'f'));
  const told2 = (d.questions || []).filter(q => q.callerMayAnswer).map(q => { const v = [...String(q.allowed).matchAll(/"((?:[^"\\]|\\.)*)"/g)].map(m => m[1]); return field(q.name, v.length ? { enum: v } : /^yes|no$/.test(q.allowed) ? { type: 'boolean' } : { type: 'string' }, q.ask, false, 'q'); });
  const box = el('div', { class: 'answer', tabindex: -1, hidden: true });
  const which = 's' + ++ids, sel = el('select', { id: which }, at.map(s => el('option', { value: s }, s + ', release ' + has[s]))); sel.value = stage;
  sel.addEventListener('change', () => { if (!busy) tryIt(body, sel.value).then(() => document.getElementById(body.dataset.which)?.focus()); }); body.dataset.which = which;
  const text = list => '{' + list.map(f => [f.name, f.read()]).filter(x => x[1] !== undefined).map(([k, v]) => JSON.stringify(k) + ':' + v).join(',') + '}';
  const form = el('form', { novalidate: true, on: e => {
    e.preventDefault(); [...fields, ...told2].forEach(f => { f.wrong.textContent = ''; f.input.removeAttribute('aria-invalid'); });
    const given = text(fields), answers = text(told2); box.hidden = false;
    act('call', { endpoint: name, parameters: given, stage, ...(answers === '{}' ? {} : { answers }) }, box, r => { answer(box, r, given, fields); });
  } }, el('div', { class: 'field' }, el('label', { for: which }, 'Which rules'), sel), fields.map(f => f.node), told2.length ? el('h2', {}, 'Questions that the rules may ask') : '', told2.map(f => f.node),
  el('div', { class: 'row' }, el('button', { type: 'submit', class: 'main' }, 'Decide')), p('Each try counts as one decision of your allowance.', 'soft'));
  body.replaceChildren(form, box);
}
function answer(box, r, given, fields) {
  const out = [], result = Object.entries(r.result || {});
  const head = { DECIDED: result.map(([k, v]) => k + ' is ' + show(v)).join(', '), GAP: 'No rule covers this case', CONFLICT: 'Two rules disagree on this case', INVALID: 'Something is not right yet', CLARIFY: 'More is needed to decide', QUESTIONS: 'A question is still open', RULE_ERROR: 'A rule could not be worked out' }[r.status] || r.status;
  out.push(el('p', { class: 'result' }, head));
  let first = null;
  [...(r.invalid || []).map(x => [x.field, x.why]), ...(r.missing || []).map(x => typeof x === 'string' ? [x, 'is needed'] : [x.field || x.name, x.why || 'is needed'])].forEach(([k, why]) => {
    const f = fields.find(x => x.name === String(k).split(/[.[]/)[0]);
    if (f) { f.wrong.textContent = why.charAt(0).toUpperCase() + why.slice(1); f.input.setAttribute('aria-invalid', 'true'); first = first || f.input; } else out.push(p(k + ': ' + why));
  });
  if ((r.because || []).length) out.push(el('h2', {}, 'Because'), el('ul', { class: 'list' }, r.because.map(b => el('li', {}, el('h3', {}, b.title || b.rule), b.sentence ? el('span', { class: 'sentence' }, b.sentence) : '', b.source ? p('Source: ' + b.source, 'soft') : ''))));
  (r.byOtherwise || []).length && out.push(p('No rule spoke, so the answer for every other case was used.'));
  (r.questions || []).forEach(q => out.push(p(q.ask + ' ' + (q.assumed ? 'Nobody answered, so "' + show(q.answer) + '" was assumed.' : q.answer !== undefined && q.answer !== null ? 'Answer: ' + show(q.answer) + '.' : 'Not answered.'), 'soft')));
  if (r.status === 'GAP') {
    const near = (r.gaps || []).flatMap(g => g.nearest || []).flatMap(n => n.failed || []);
    if (near.length) out.push(el('h2', {}, 'What came near'), el('ul', {}, [...new Set(near)].slice(0, 6).map(t => el('li', {}, t))));
  }
  if (r.status === 'GAP' || r.status === 'CONFLICT') out.push(el('div', { class: 'row' }, button('Go to the holes', () => now.go('holes', true))));
  if (r.rulesChangeOn) out.push(p('Other rules are in force from ' + r.rulesChangeOn + '.', 'soft'));
  if (r.status === 'DECIDED') {
    const id = 'k' + ++ids, i = el('input', { id, autocomplete: 'off', maxlength: 100 }), said = el('div');
    out.push(el('h2', {}, 'Is this right?'), p('Keep it, and no release that changes this answer goes to live or prod.'), el('form', { on: e => {
      e.preventDefault(); if (i.value.trim() === '') { trouble(said, 'Give it a name first.'); i.focus(); return; }
      act('case_put', { endpoint: now.name, case: i.value.trim(), parameters: given, result: JSON.stringify(r.result) }, said, k => { said.replaceChildren(el('p', { class: k.holds === false ? 'trouble' : 'done', role: 'status' }, k.holds === false ? 'Kept, but the rules as they are now already answer something else. See Release.' : 'Kept as "' + i.value.trim() + '".')); });
    } }, el('label', { for: id }, 'Name of the case'), p('For example: 17 years old, in the UK', 'soft'), el('div', { class: 'row' }, i, el('button', { type: 'submit' }, 'This is right, keep it'))), said);
  }
  box.hidden = false; box.replaceChildren(...out); if (first) first.focus(); else box.focus();
}

/* ---- rules ---- */
const STATE = { IN_FORCE: 'in force', COMING: 'not yet in force', ENDED: 'ended', REPLACED: 'replaced', REMOVED: 'taken away' };
async function rules(body) {
  const name = now.name; let groups, all;
  try {
    all = (await tool('groups')).groups || []; const last = (now.info.releases || []).slice(-1)[0], used = last ? Object.keys(last.entries || {}) : [];
    groups = await Promise.all(all.filter(g => !used.length || used.includes(g.group)).map(g => tool('groups', { group: g.group })));
    if (now.name !== name) return;
    body.replaceChildren(used.length || !all.length ? '' : p('Nothing is released yet, so all your groups of rules are shown.', 'soft'), ...groups.flatMap(g => [el('h2', {}, 'Group ' + g.group), (g.rules || []).length ? el('ul', { class: 'list' }, g.rules.map(rule)) : p('No rules yet.')]), p('To change or add a rule, ask your agent. It shows up here at once.', 'soft'));
  } catch (e) { body.replaceChildren(p(words(e), 'trouble')); }
}
function rule(x) {
  const r = x.rule, when = Object.entries(r.when || {}).map(([k, v]) => k + ' ' + show(v).replace(/^\[([^\],]*)\.\.([^\],]*)\]$/, '$1 to $2')).join(' and '), then = Object.entries(r.then || {}).map(([k, v]) => k + ' -> ' + show(v)).join(', ');
  const text = r.rule || r.definition || ((when ? 'when ' + when + ' then ' : '') + then), days = [x.inForceFrom ? 'from ' + x.inForceFrom : '', x.inForceUntil ? 'until ' + x.inForceUntil : ''].filter(Boolean).join(' ');
  const facts = [STATE[x.state] || String(x.state).toLowerCase(), days, r.regions ? 'only in ' + show(r.regions) : '', r.exceptRegions ? 'not in ' + show(r.exceptRegions) : '', r.owner ? 'owner ' + show(r.owner) : '', r.source ? 'source ' + show(r.source) : ''].filter(Boolean).join('; ');
  return el('li', {}, el('h3', {}, r.title || r.id), el('span', { class: 'sentence' }, text), p(facts.charAt(0).toUpperCase() + facts.slice(1) + '.', 'soft'));
}

/* ---- release ---- */
function release(body, before) {
  const x = now.info, s = x.stages || {}, name = now.name, found = el('div'), box = el('div'), out = [before ? el('p', { class: 'done' }, before) : ''];
  const reason = (text, id = 'r' + ++ids) => { const i = el('input', { id, autocomplete: 'off', maxlength: 300 }); return { i, node: el('div', { class: 'field' }, el('label', { for: id }, text), i) }; };
  const again = note => open(name, 'release', note).then(() => { const b = document.getElementById('panel'); release(b, note); b.focus(); });
  /* a second press for what callers feel at once */
  const twice = (text, sure, run) => { const place = el('div'); const b = button(text, () => { place.replaceChildren(p(sure), el('div', { class: 'row' }, button('Yes, ' + text.charAt(0).toLowerCase() + text.slice(1), () => run(place), 'main'), button('Leave it as it is', () => { place.replaceChildren(b); b.focus(); }))); place.querySelector('button').focus(); }); place.append(b); return place; };
  out.push(el('h2', {}, 'From your rules into dev'), p('First see what the check finds in the rules as they are now. Callers use dev only when they ask for it.'),
    el('div', { class: 'row' }, button('Check the rules', () => act('release', { endpoint: name, try: true }, found, r => checked(r)), 'main')), found);
  function checked(r) {
    const gaps = (r.gaps || []).length, bad = r.status === 'INCOMPATIBLE', lines = [];
    lines.push(bad ? 'Rules conflict or cannot be read together. Only dev takes that.' : gaps ? count(gaps, 'kind of case has', 'kinds of cases have') + ' no rule.' : 'Every case that was looked at has one answer.');
    if (!r.proved && !(bad && r.why)) lines.push('Not every case could be looked at.');
    if (r.casesBrokenCount) lines.push(count(r.casesBrokenCount, 'kept case gets', 'kept cases get') + ' another answer now, so live and prod will refuse it.');
    const why = reason('Why this release? (not needed)'), say2 = el('div'), told3 = (r.findings || []).map(f => f.message).filter(Boolean);
    found.replaceChildren(...lines.map(t => p(t)), told3.length ? el('ul', {}, told3.slice(0, 12).map(t => el('li', {}, t))) : '', gaps || bad ? el('div', { class: 'row' }, button('Go to the holes', () => now.go('holes', true))) : '',
      r.why ? p(r.why) : '', why.node, el('div', { class: 'row' }, button('Release into dev', () => act('release', { endpoint: name, reason: why.i.value.trim() || 'released on the page' }, say2, k => k.released ? again('Release ' + k.release + ' is in dev.') : trouble(say2, 'Not released: ' + (k.why || 'see what the check found') + '.')), 'main')), say2);
    say(lines.join(' '));
  }
  [['dev', 'live'], ['live', 'prod']].forEach(([from, to]) => {
    out.push(el('h2', {}, 'From ' + from + ' to ' + to));
    if (!s[from]) { out.push(p('Nothing is in ' + from + ' yet.')); return; }
    if (s[from] === s[to]) { out.push(p('Release ' + s[to] + ' is in both.')); return; }
    const rel = (x.releases || []).find(k => k.release === s[from]) || {}, gaps = Number(rel.gaps || 0), open2 = rel.proved === false, why = reason('Why? (not needed)'), said = el('div'), ticks = el('div'), tick = {};
    const need = (key, text) => { if (tick[key]) return; const i = el('input', { type: 'checkbox' }); tick[key] = i; ticks.append(el('label', { class: 'tick' }, i, el('span', {}, text))); };
    out.push(p('Release ' + s[from] + ' goes in' + (s[to] ? ' and takes the place of release ' + s[to] : '') + '. ' + (to === 'prod' ? 'Callers use prod unless they name another stage.' : 'Callers use live only when they ask for it.')));
    if (gaps) need('gaps', 'I know that ' + count(gaps, 'kind of case has', 'kinds of cases have') + ' no rule in this release, and accept that these callers get no decision.');
    else if (open2) need('gaps', 'I know that not every case of this release was looked at, and accept that.');
    out.push(ticks, why.node, twice('Put release ' + s[from] + ' into ' + to, to === 'prod' ? 'Callers get these rules at once.' : 'Callers that ask for live get these rules at once.', place => act('promote', { endpoint: name, to, reason: why.i.value.trim() || 'moved on the page', ...(tick.gaps && tick.gaps.checked ? { accept_gaps: true } : {}), ...(tick.breaks && tick.breaks.checked ? { accept_breaks: true } : {}) }, said, () => again('Release ' + s[from] + ' is in ' + to + '.')).then(() => { if (place.isConnected && /would break code/.test(said.textContent)) need('breaks', 'Every program that calls this is ready for the change.'); })), said);
  });
  const old = ['prod', 'live'].map(st => { const was = [...new Set((x.moves || []).filter(m => m.stage === st).map(m => m.release))].filter(k => k !== s[st]); return [st, was[was.length - 1]]; }).filter(a => a[1]);
  if (old.length) out.push(el('h2', {}, 'Go back'), p('Puts a release back that was there before.'), ...old.map(([st, k]) => twice('Put release ' + k + ' back into ' + st, 'Callers of ' + st + ' get the older rules at once.', () => act('rollback', { endpoint: name, stage: st, release: String(k), reason: 'put back on the page' }, box, () => again('Release ' + k + ' is back in ' + st + '.')))), box);
  const moves = (x.moves || []).slice(-8).reverse();
  if (moves.length) out.push(el('h2', {}, 'What happened'), el('ul', { class: 'list' }, moves.map(m => el('li', {}, 'Release ' + m.release + ' ' + m.action + (m.action === 'released' ? ' into dev' : m.action === 'rolled back' ? ' in ' + m.stage : ' to ' + m.stage), p([String(m.at).slice(0, 10), (/ through (.+)$/.exec(m.by) || []).slice(1).map(a => 'through ' + a).join(''), m.reason].filter(Boolean).join(', '), 'soft')))));
  body.replaceChildren(...out.filter(n => n !== ''));
}

ask('ui/initialize', { protocolVersion: '2026-01-26', appInfo: { name: 'rules', version: '0.1-dev28' }, appCapabilities: {} }).then(() => home());
