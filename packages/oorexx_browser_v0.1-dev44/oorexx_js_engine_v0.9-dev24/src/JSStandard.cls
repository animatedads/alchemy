/* JSStandard.cls - functions of the language that are simplest said in
   JavaScript itself. Architecture: Tom Dyer. Code: Claude (Opus 5.6),
   24 December 2026, lane cornerman-browser.
   What a page's libraries looked for and did not find. */
::class JSStandard public
::constant module_version "0.9-dev24"
::constant module_lastChanged "2027-01-02"
::method install class unguarded
  expose text
  use strict arg interp
  if \var("text") then text = .context~package~resource("STANDARD")~toString("L", "0a"x)
  interp~declareGlobal("eval", interp~makeNative("eval", "eval", 1))
  out = interp~runSafe(text)
  if out["status"] \== "ok" then do; raised = .array~of("JSStandard:" out["error"]~string); raise syntax 93.900 additional (raised); end
  interp~quickenText
  return interp

::resource STANDARD
(function (g) {
  function def(o, names) { Object.keys(names).forEach(function (n) { if (!Object.prototype.hasOwnProperty.call(o, n)) Object.defineProperty(o, n, { value: names[n], writable: true, configurable: true, enumerable: false }); }); }
  def(Array.prototype, {
    reduceRight: function (f, start) {
      var i = this.length - 1, out = start;
      if (arguments.length < 2) {
        while (i >= 0 && !(i in this)) i--;
        if (i < 0) throw new TypeError('Reduce of empty array with no initial value');
        out = this[i--];
      }
      for (; i >= 0; i--) if (i in this) out = f(out, this[i], i, this);
      return out;
    },
    toLocaleString: function () { return Array.prototype.map.call(this, function (v) { return v === null || v === undefined ? '' : v.toLocaleString(); }).join(','); }
  });
  def(Object.prototype, {
    toLocaleString: function () { return this.toString(); },
    __defineGetter__: function (n, f) { Object.defineProperty(this, n, { get: f, configurable: true, enumerable: true }); },
    __defineSetter__: function (n, f) { Object.defineProperty(this, n, { set: f, configurable: true, enumerable: true }); },
    __lookupGetter__: function (n) { for (var o = this; o; o = Object.getPrototypeOf(o)) { var d = Object.getOwnPropertyDescriptor(o, n); if (d) return d.get; } },
    __lookupSetter__: function (n) { for (var o = this; o; o = Object.getPrototypeOf(o)) { var d = Object.getOwnPropertyDescriptor(o, n); if (d) return d.set; } }
  });
  Object.defineProperty(Object.prototype, '__proto__', {
    get: function () { return Object.getPrototypeOf(this); },
    set: function (p) { if (p === null || typeof p === 'object' || typeof p === 'function') if (this !== null && (typeof this === 'object' || typeof this === 'function')) Object.setPrototypeOf(this, p); },
    configurable: true, enumerable: false
  });
  function power(x) {                     /* the exponent of a number, 0 for 0 */
    if (x === 0) return 0;
    var e = 0;
    while (x >= 10) { x = x / 10; e++; }
    while (x < 1) { x = x * 10; e--; }
    return e;
  }
  def(Number.prototype, {
    toExponential: function (d) {
      var x = Number(this), a = Math.abs(x), e, m;
      if (!isFinite(x)) return String(x);
      e = power(a);
      m = e < 0 ? a * Math.pow(10, -e) : a / Math.pow(10, e);
      m = d === undefined ? String(m) : m.toFixed(d);
      if (Number(m) >= 10) { e++; m = d === undefined ? '1' : (1).toFixed(d); }
      return (x < 0 ? '-' : '') + m + 'e' + (e < 0 ? '-' : '+') + Math.abs(e);
    },
    toPrecision: function (p) {
      var x = Number(this), t, e;
      if (p === undefined || !isFinite(x)) return String(x);
      if (p < 1 || p > 100) throw new RangeError('toPrecision() argument must be between 1 and 100');
      t = x.toExponential(p - 1);
      e = Number(t.slice(t.indexOf('e') + 1));
      return e < -6 || e >= p ? t : x.toFixed(p - 1 - e);
    }
  });
  def(Number, { MAX_VALUE: 1.7976931348623157e308, MIN_VALUE: 5e-324 });
  def(String.prototype, { trimLeft: String.prototype.trimStart, trimRight: String.prototype.trimEnd });
  def(String, { raw: function (t) { var r = t.raw, out = ''; for (var i = 0; i < r.length; i++) out += r[i] + (i + 1 < r.length && i + 1 < arguments.length ? String(arguments[i + 1]) : ''); return out; } });
  def(Date.prototype, { getYear: function () { return this.getFullYear() - 1900; }, toGMTString: Date.prototype.toUTCString });
  var ln2 = Math.LN2, ln10 = Math.LN10;
  def(Math, {
    LOG2E: 1.4426950408889634, LOG10E: 0.4342944819032518, SQRT1_2: 0.7071067811865476,
    log1p: function (x) { x = +x; return Math.abs(x) < 1e-5 ? x - x * x / 2 + x * x * x / 3 : Math.log(1 + x); },
    expm1: function (x) { x = +x; return Math.abs(x) < 1e-5 ? x + x * x / 2 + x * x * x / 6 : Math.exp(x) - 1; },
    sinh: function (x) { x = +x; return x === 0 ? x : (Math.exp(x) - Math.exp(-x)) / 2; },
    cosh: function (x) { x = +x; return (Math.exp(x) + Math.exp(-x)) / 2; },
    tanh: function (x) { x = +x; if (x > 20) return 1; if (x < -20) return -1; var a = Math.exp(x), b = Math.exp(-x); return (a - b) / (a + b); },
    asinh: function (x) { x = +x; if (!isFinite(x) || x === 0) return x; return x < 0 ? -Math.asinh(-x) : Math.log(x + Math.sqrt(x * x + 1)); },
    acosh: function (x) { x = +x; return Math.log(x + Math.sqrt(x * x - 1)); },
    atanh: function (x) { x = +x; return Math.log((1 + x) / (1 - x)) / 2; },
    fround: function (x) { return new Float32Array([x])[0]; },
    clz32: function (x) { x = x >>> 0; var n = 32; while (x > 0) { x = x >>> 1; n--; } return n; },
    imul: function (a, b) { a = a >>> 0; b = b >>> 0; var ah = a >>> 16, al = a & 65535, bh = b >>> 16, bl = b & 65535; return (al * bl + ((ah * bl + al * bh) << 16 >>> 0)) | 0; }
  });
  function hex(n, w) { var h = n.toString(16).toUpperCase(); while (h.length < w) h = '0' + h; return h; }
  def(g, {
    encodeURI: function (s) { return encodeURIComponent(s).replace(/%(3B|2F|3F|3A|40|26|3D|2B|24|2C|23)/g, function (t) { return decodeURIComponent(t); }); },
    decodeURI: function (s) { return decodeURIComponent(String(s).replace(/%(3B|2F|3F|3A|40|26|3D|2B|24|2C|23)/gi, '%25$1')); },
    escape: function (s) {
      var out = '';
      Array.from(String(s)).forEach(function (c) {
        var n = c.codePointAt(0);
        if (/[A-Za-z0-9@*_+\-.\/]/.test(c)) out += c;
        else if (n < 256) out += '%' + hex(n, 2);
        else if (n < 65536) out += '%u' + hex(n, 4);
        else { n -= 65536; out += '%u' + hex(55296 + (n >> 10), 4) + '%u' + hex(56320 + (n & 1023), 4); }
      });
      return out;
    },
    unescape: function (s) {
      return String(s).replace(/%u[dD][89abAB][0-9a-fA-F]{2}%u[dD][c-fC-F][0-9a-fA-F]{2}|%u[0-9a-fA-F]{4}|%[0-9a-fA-F]{2}/g, function (t) {
        if (t.length === 12) return String.fromCodePoint(65536 + (parseInt(t.slice(2, 6), 16) - 55296) * 1024 + parseInt(t.slice(8), 16) - 56320);
        return String.fromCodePoint(parseInt(t.replace(/%u?/, ''), 16));
      });
    },
    WeakRef: class WeakRef { constructor(o) { Object.defineProperty(this, '_o', { value: o }); } deref() { return this._o; } },
    FinalizationRegistry: class FinalizationRegistry { register() {} unregister() { return false; } }
  });
})(globalThis);
::END
