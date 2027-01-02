/* Cases for test_unicode.rex; unicode_cases.txt is what Node writes for them. */
var P = ('L Lu Ll Lt Lm Lo M Mn N Nd P Pd S Sc Sm So Z Zs C Cf Letter Uppercase_Letter Punctuation Alphabetic Uppercase Lowercase White_Space ASCII Any Assigned Emoji ' +
  'Emoji_Presentation Emoji_Modifier Emoji_Component Extended_Pictographic Regional_Indicator ID_Start ID_Continue XID_Continue Cased Case_Ignorable Dash Diacritic Math Ideographic Hex_Digit Default_Ignorable_Code_Point ' +
  'General_Category=Lu gc=Nd Script=Latin sc=Greek Script=Cyrillic Script=Han Script=Hiragana Script=Arabic Script=Hebrew Script=Thai Script=Hangul Script=Armenian Script=Georgian Script=Common scx=Greek scx=Devanagari').split(' ');
var n = 0;
var some = []; for (var c = 1; c < 0x3000; c += 149) some.push(c); for (c = 0x3000; c < 0x20000; c += 4801) if (c < 0xd800 || c > 0xdfff) some.push(c);
some.push(0x1f600, 0x1f1ec, 0x1f3fb, 0x2764, 0x200d, 0xfe0f, 0x23, 0x30, 0x41, 0x10ffff, 0x3a9, 0xdf, 0x2028, 0x20ac);
some = some.map(function (c) { return String.fromCodePoint(c); });
P.forEach(function (p) {
  var r = new RegExp('^\\p{' + p + '}$', 'u'), h = 0;
  some.forEach(function (c, i) { if (r.test(c)) h = (h * 31 + i + 1) % 1000003; });
  n += 1; console.log(n + ' ' + p + ' ' + h);
});
[function () { return 'Müller-Straße 12, Ωμέγα'.match(/\p{L}+/gu).join('|'); }, function () { return 'helloWorld FOOBar x1'.match(/\p{Lu}?\p{Ll}+|[0-9]+|\p{Lu}+(?!\p{Ll})|\p{Emoji_Presentation}|\p{Extended_Pictographic}|\p{L}+/gu).join('|'); },
  function () { return 'a😀b❤c'.replace(/\p{Extended_Pictographic}/gu, '*'); }, function () { return /[^\p{L}\d]/u.test('é5'); }, function () { return /\P{ASCII}/u.exec('ab€').index; },
  function () { return new RegExp('\\p{Nothing}', 'u'); }].forEach(function (f) { var r; try { r = f(); } catch (e) { r = e.name; } n += 1; console.log(n + ' ' + r); });
