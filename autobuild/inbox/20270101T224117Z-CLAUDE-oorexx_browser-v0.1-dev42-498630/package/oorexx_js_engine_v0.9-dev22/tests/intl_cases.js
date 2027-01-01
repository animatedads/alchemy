/* Cases for test_intl.rex. intl_cases.txt is what Node (ICU 78.3) writes for them, in the UTC zone with en-GB. */
var n = 0, say = function (x) { n += 1; console.log(n + ' ' + x); };
var L = ['en-GB', 'en-US', 'en', 'de', 'el', 'fr', 'ru'];
var winter = new Date(Date.UTC(2027, 0, 1, 20, 4, 5, 67)), summer = new Date(Date.UTC(2026, 6, 9, 0, 30, 0));
var S = [{}, { dateStyle: 'full' }, { dateStyle: 'long', timeStyle: 'short' }, { dateStyle: 'medium', timeStyle: 'medium' },
  { dateStyle: 'short' }, { timeStyle: 'full' }, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' },
  { day: '2-digit', month: 'short' }, { month: 'long' }, { month: 'long', year: 'numeric' }, { year: 'numeric' },
  { weekday: 'short' }, { hour: '2-digit', minute: '2-digit' }, { hour: 'numeric', hour12: true },
  { hour: 'numeric', minute: '2-digit', hour12: false, timeZoneName: 'short' }, { era: 'long', year: 'numeric' },
  { minute: '2-digit', second: '2-digit', fractionalSecondDigits: 2 }];
var Z = ['Europe/London', 'Europe/Athens', 'America/New_York', 'Asia/Kolkata', 'Australia/Sydney'];
L.forEach(function (l, i) {
  S.forEach(function (s, k) {
    say(winter.toLocaleString(l, s));
    say(summer.toLocaleString(l, Object.assign({ timeZone: Z[(i + k) % 5] }, s)));
  });
  say(winter.toLocaleDateString(l)); say(winter.toLocaleTimeString(l)); say(winter.toLocaleString(l));
  say(winter.toLocaleTimeString(l, { hour: '2-digit', minute: '2-digit' }));
  say(winter.toLocaleDateString(l, { weekday: 'long' })); say(winter.toLocaleDateString(l, { hour: 'numeric' }));
  say(JSON.stringify(new Intl.DateTimeFormat(l, { dateStyle: 'long', timeStyle: 'short' }).formatToParts(summer)));
  say(JSON.stringify(new Intl.DateTimeFormat(l).resolvedOptions()));
  say((-1234567.891).toLocaleString(l)); say((1234.5).toLocaleString(l, { style: 'currency', currency: 'EUR' }));
  say((0.256).toLocaleString(l, { style: 'percent' })); say(new Intl.NumberFormat(l, { notation: 'compact' }).format(1234567));
});
/* the hours when the clocks change, in both halves of the world, and zones that changed their rule */
[['Europe/London', 2026, 2, 29, 1], ['Europe/London', 2026, 9, 25, 1], ['America/New_York', 2026, 2, 8, 7], ['America/New_York', 2026, 10, 1, 6],
  ['Australia/Sydney', 2026, 3, 4, 16], ['Australia/Sydney', 2026, 9, 3, 16], ['Europe/Dublin', 2040, 2, 25, 1], ['Africa/Casablanca', 2026, 1, 15, 2],
  ['Europe/Moscow', 2011, 2, 26, 23], ['Europe/Moscow', 2014, 9, 25, 22], ['Europe/London', 1971, 9, 31, 2], ['Pacific/Apia', 2011, 11, 30, 10],
  ['Asia/Kathmandu', 1985, 11, 31, 18], ['America/St_Johns', 2030, 6, 1, 1], ['-03:30', 2026, 0, 1, 1]].forEach(function (c) {
  var t = Date.UTC(c[1], c[2], c[3], c[4]), f = new Intl.DateTimeFormat('en-GB', { year: 'numeric', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', second: '2-digit', timeZoneName: 'shortOffset', timeZone: c[0] });
  say(c[0] + ' ' + f.format(t - 1000) + ' | ' + f.format(t));
});
/* what is refused */
[function () { return new Intl.DateTimeFormat('en', { timeZone: 'Europe/Nowhere' }); }, function () { return new Intl.DateTimeFormat('en', { month: 'big' }); },
  function () { return new Intl.DateTimeFormat('en', { dateStyle: 'long', year: 'numeric' }); }, function () { return winter.toLocaleDateString('en', { timeStyle: 'short' }); },
  function () { return new Intl.DateTimeFormat('e', {}); }, function () { return new Intl.DateTimeFormat('en').format(NaN); },
  function () { return new Date(NaN).toLocaleDateString(); }, function () { return new Intl.DateTimeFormat('en', { timeZone: 'europe/london' }).resolvedOptions().timeZone; },
  function () { return new Intl.DateTimeFormat(['xx', 'el', 'en'], {}).resolvedOptions().locale; }, function () { return Intl.supportedValuesOf('timeZone').indexOf('Europe/Athens') > 0; }
].forEach(function (f) { var r; try { r = f(); } catch (e) { r = e.name; } say(typeof r === 'object' ? 'made' : r); });
