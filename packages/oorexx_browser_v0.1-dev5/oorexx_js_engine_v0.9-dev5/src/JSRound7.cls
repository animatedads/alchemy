/* Rexxmas - Round 7 platform/language surface, in JS on ooRexx.
   Architecture/invitation: Tom Dyer. Code: Muse (Meta Muse).

   JSRound7~install(interp) runs the embedded JS bootstrap below
   once per engine, after JSPlatform, BigInt and the globals
   (hooked at the end of JSBuiltins~install). The bootstrap is
   plain JS using existing engine features (classes, Promise,
   async generators, Symbol, WeakMap, Uint8Array, TextEncoder,
   EventTarget); all state lives in WeakMaps closed over by its
   IIFE, so nothing leaks between engines and re-installing on
   the same engine is a no-op.

   What it installs: ReadableStream/WritableStream/TransformStream
   (+ TextEncoderStream/TextDecoderStream, default reader/writer),
   Blob/File, FormData Blob/File values with multipart encoding on
   the fetch/Request/Response body paths, Response.body and
   Request.body streams plus blob(), MessageChannel/MessagePort,
   BroadcastChannel, MessageEvent, Intl.Collator/PluralRules/
   RelativeTimeFormat/ListFormat/DisplayNames (en-GB/en-US) plus
   formatRange and Date/Number/String locale formatters,
   Array.fromAsync, Promise.try/withResolvers, Iterator helpers
   with a real Iterator.prototype, Set methods, Object.hasOwn/
   groupBy, Map.groupBy, Array toSorted/toReversed/with/toSpliced/
   findLast/findLastIndex, String isWellFormed/toWellFormed,
   Symbol.dispose/asyncDispose, DisposableStack/
   AsyncDisposableStack, AggregateError, Temporal-lite
   (PlainDate/PlainTime/PlainDateTime/Duration/Now) and
   URLPattern basics.

   Known deviations, by design:
   - Response/Request keep their native prototype, so instanceof
     holds for fetch-made instances too; the constructors are
     wrapped to record body presence and encode FormData/Blob/
     stream bodies. A fetch response with no body still reports a
     (empty) body stream, because native body state is hidden;
     Response.error()/redirect() and constructor-made null bodies
     correctly report body === null. Reading .body streams a
     clone's bytes and disturbs the body; accessing .body on a
     stream-bodied Request/Response disturbs it immediately.
   - FormData entries live in the bootstrap, not native storage;
     every body path is intercepted before native code can
     stringify a FormData. There is no toMultipart JS API in the
     spec, so multipart happens in fetch/Request/Response.
   - No BYOB readers, no readable byte streams, backpressure is
     queue-length based, pipeTo signal handling is checked
     between chunks.
   - MessagePort transfer lists are not supported; ports cannot
     be sent through ports. Listener exceptions are swallowed
     (reported nowhere) rather than thrown to the sender.
   - Intl is en-GB/en-US only, other locales fall back to en-GB,
     matching the native formatters. Collator accent handling is
     ASCII-only (byte strings). PluralRules.selectRange and
     Duration.add/total and URLPattern are lite: see bootstrap.
   - Temporal has no zones, non-ISO calendars, Instant or
     ZonedDateTime. Strings are byte strings, so isWellFormed is
     UTF-8 validity, not UTF-16 surrogate pairing.
   - Cost: the bootstrap is parsed and run at every engine
     creation; measured about five seconds in this VM. That is
     the price of doing this round in JS instead of ooRexx.

   The bootstrap source is the comment block between the BEGIN
   and END marker lines below; install extracts it from this
   file (via .context~package~name) and runs it. It must not
   contain a block-comment opener or closer sequence. */

.environment["JSROUND7"] = .JSRound7

::class JSRound7 public
::constant module_version "0.9-dev5"
::constant module_lastChanged "2026-12-24"

::method install class unguarded
  expose installed
  use strict arg interp
  if \var("installed") then installed = .table~new
  if installed~hasIndex(interp) then return interp
  installed[interp] = 1
  source = .JSRound7~bootstrapSource
  out = interp~runSafe(source)
  if out["status"] \= "ok" then do
    installed~remove(interp)
    detail = out["error"]
    if detail~isA(.JSValue) then detail = interp~errorToString(detail)
    raise syntax 93.900 additional ("JSRound7 bootstrap failed: "detail)
  end
  return interp

::method bootstrapSource class unguarded
  expose cachedSource
  if var("cachedSource") then return cachedSource
  path = .context~package~name
  stream = .stream~new(path)
  if stream~open("READ") \= "READY:" then do
    raise syntax 93.900 additional ("JSRound7 cannot read its own source: "path)
  end
  content = stream~charin(, stream~chars)
  stream~close
  beginMarker = "REXXMAS-ROUND7-BOOTSTRAP-BEGIN"
  endMarker = "REXXMAS-ROUND7-BOOTSTRAP-END"
  /* The marker strings also occur in this method; the comment
     block opener distinguishes the real begin line. */
  beginPos = pos("/" || "*" || " " || beginMarker, content)
  endPos = 0
  if beginPos > 0 then endPos = pos(endMarker, content, beginPos)
  if beginPos = 0 then raise syntax 93.900 additional ("JSRound7 bootstrap begin marker missing")
  if endPos = 0 then raise syntax 93.900 additional ("JSRound7 bootstrap end marker missing")
  lineEnd = pos("0A"x, content, beginPos)
  if lineEnd = 0 then raise syntax 93.900 additional ("JSRound7 bootstrap marker line unterminated")
  cachedSource = substr(content, lineEnd + 1, endPos - lineEnd - 1)
  return cachedSource

/* REXXMAS-ROUND7-BOOTSTRAP-BEGIN
// Rexxmas Round 7 bootstrap. Installed per engine by JSRound7.cls
// after JSPlatform, BigInt and the globals. Everything here is
// plain JS on top of existing engine features; state lives in
// WeakMaps closed over by this IIFE, so nothing leaks between
// engines. Top-level var declarations are the globals (class
// declarations do not persist across script runs in this engine).
var ReadableStream, WritableStream, TransformStream;
var TextEncoderStream, TextDecoderStream;
var ReadableStreamDefaultReader, WritableStreamDefaultWriter;
var Blob, File, MessageChannel, MessagePort, BroadcastChannel;
var MessageEvent, URLPattern, Temporal, Iterator;
var AggregateError, SuppressedError;
var DisposableStack, AsyncDisposableStack;
(function () {
'use strict';
if (globalThis.__rexxmasRound7) return;
Object.defineProperty(globalThis, '__rexxmasRound7',
  { value: true, writable: false, configurable: false, enumerable: false });

function def(obj, name, value) {
  try {
    Object.defineProperty(obj, name,
      { value: value, writable: true, configurable: true, enumerable: false });
  } catch (e) {
    try { obj[name] = value; } catch (e2) {
      // Leave the native definition in place.
    }
  }
}
function defGet(obj, name, getter) {
  try {
    Object.defineProperty(obj, name,
      { get: getter, configurable: true, enumerable: false });
  } catch (e) {
    // Leave the native definition in place.
  }
}
function tag(cls, name) { def(cls.prototype, Symbol.toStringTag, name); }
function isObj(v) { return (typeof v === 'object' && v !== null) || typeof v === 'function'; }
function deferred() {
  let resolve, reject;
  const promise = new Promise(function (res, rej) { resolve = res; reject = rej; });
  promise.catch(function () {});
  return { promise: promise, resolve: resolve, reject: reject };
}
function illegal(what) { return new TypeError(what + ' called on incompatible receiver'); }
function closeIterator(it) {
  try { if (it && typeof it.return === 'function') it.return(); } catch (e) {}
}
function getIterator(obj) {
  if (!isObj(obj) && typeof obj !== 'string') {
    throw new TypeError('Value is not iterable');
  }
  const method = obj[Symbol.iterator];
  if (typeof method !== 'function') throw new TypeError('Value is not iterable');
  const it = method.call(obj);
  if (!isObj(it) || typeof it.next !== 'function') {
    throw new TypeError('Iterator result is not an object with next()');
  }
  return it;
}
const textEncoder = new TextEncoder();
const textDecoder = new TextDecoder();
function encodeText(s) { return textEncoder.encode(String(s)); }
function decodeBytes(bytes) { return textDecoder.decode(bytes); }
function bytesToByteString(bytes) {
  let out = '';
  for (let i = 0; i < bytes.length; i += 4096) {
    const chunk = [];
    const end = Math.min(i + 4096, bytes.length);
    for (let j = i; j < end; j++) chunk.push(bytes[j]);
    out += String.fromCharCode.apply(null, chunk);
  }
  return out;
}
function concatBytes(list) {
  let total = 0;
  for (const b of list) total += b.length;
  const out = new Uint8Array(total);
  let offset = 0;
  for (const b of list) { out.set(b, offset); offset += b.length; }
  return out;
}

// ---- Symbol.dispose / Symbol.asyncDispose ----
if (typeof Symbol.dispose !== 'symbol') {
  def(Symbol, 'dispose', Symbol('Symbol.dispose'));
}
if (typeof Symbol.asyncDispose !== 'symbol') {
  def(Symbol, 'asyncDispose', Symbol('Symbol.asyncDispose'));
}

// ---- AggregateError / SuppressedError ----
class AggregateErrorImpl extends Error {
  constructor(errors, message, options) {
    super(message === undefined ? '' : String(message));
    this.name = 'AggregateError';
    const list = [];
    if (errors !== undefined && errors !== null) {
      const it = getIterator(errors);
      let step;
      while (!(step = it.next()).done) list.push(step.value);
    }
    def(this, 'errors', list);
    if (options && typeof options === 'object' && 'cause' in options) {
      def(this, 'cause', options.cause);
    }
  }
}
if (typeof AggregateError !== 'function') AggregateError = AggregateErrorImpl;
class SuppressedErrorImpl extends Error {
  constructor(error, suppressed, message) {
    super(message === undefined ? '' : String(message));
    this.name = 'SuppressedError';
    def(this, 'error', error);
    def(this, 'suppressed', suppressed);
  }
}
if (typeof SuppressedError !== 'function') SuppressedError = SuppressedErrorImpl;

// ---- DisposableStack / AsyncDisposableStack ----
class DisposableStackImpl {
  constructor() { this._stack = []; this._disposed = false; }
  get disposed() { return this._disposed; }
  use(value) {
    if (this._disposed) throw new ReferenceError('DisposableStack is disposed');
    if (value === null || value === undefined) return value;
    const method = value[Symbol.dispose];
    if (typeof method !== 'function') throw new TypeError('Value is not disposable');
    this._stack.push(function () { method.call(value); });
    return value;
  }
  adopt(value, onDispose) {
    if (this._disposed) throw new ReferenceError('DisposableStack is disposed');
    if (typeof onDispose !== 'function') throw new TypeError('onDispose is not a function');
    this._stack.push(function () { onDispose(value); });
    return value;
  }
  defer(onDispose) {
    if (this._disposed) throw new ReferenceError('DisposableStack is disposed');
    if (typeof onDispose !== 'function') throw new TypeError('onDispose is not a function');
    this._stack.push(onDispose);
  }
  move() {
    if (this._disposed) throw new ReferenceError('DisposableStack is disposed');
    const next = new DisposableStackImpl();
    next._stack = this._stack;
    this._stack = [];
    this._disposed = true;
    return next;
  }
  dispose() {
    if (this._disposed) return;
    this._disposed = true;
    let error, hasError = false;
    while (this._stack.length > 0) {
      const fn = this._stack.pop();
      try { fn(); } catch (e) {
        error = hasError ? new SuppressedErrorImpl(e, error) : e;
        hasError = true;
      }
    }
    if (hasError) throw error;
  }
}
def(DisposableStackImpl.prototype, Symbol.dispose,
  function () { return this.dispose(); });
tag(DisposableStackImpl, 'DisposableStack');
if (typeof DisposableStack !== 'function') DisposableStack = DisposableStackImpl;

class AsyncDisposableStackImpl {
  constructor() { this._stack = []; this._disposed = false; }
  get disposed() { return this._disposed; }
  use(value) {
    if (this._disposed) throw new ReferenceError('AsyncDisposableStack is disposed');
    if (value === null || value === undefined) return value;
    let method = value[Symbol.asyncDispose];
    if (typeof method !== 'function') method = value[Symbol.dispose];
    if (typeof method !== 'function') throw new TypeError('Value is not disposable');
    this._stack.push(function () { return method.call(value); });
    return value;
  }
  adopt(value, onDispose) {
    if (this._disposed) throw new ReferenceError('AsyncDisposableStack is disposed');
    if (typeof onDispose !== 'function') throw new TypeError('onDispose is not a function');
    this._stack.push(function () { return onDispose(value); });
    return value;
  }
  defer(onDispose) {
    if (this._disposed) throw new ReferenceError('AsyncDisposableStack is disposed');
    if (typeof onDispose !== 'function') throw new TypeError('onDispose is not a function');
    this._stack.push(onDispose);
  }
  move() {
    if (this._disposed) throw new ReferenceError('AsyncDisposableStack is disposed');
    const next = new AsyncDisposableStackImpl();
    next._stack = this._stack;
    this._stack = [];
    this._disposed = true;
    return next;
  }
  async disposeAsync() {
    if (this._disposed) return;
    this._disposed = true;
    let error, hasError = false;
    while (this._stack.length > 0) {
      const fn = this._stack.pop();
      try { await fn(); } catch (e) {
        error = hasError ? new SuppressedErrorImpl(e, error) : e;
        hasError = true;
      }
    }
    if (hasError) throw error;
  }
}
def(AsyncDisposableStackImpl.prototype, Symbol.asyncDispose,
  function () { return this.disposeAsync(); });
tag(AsyncDisposableStackImpl, 'AsyncDisposableStack');
if (typeof AsyncDisposableStack !== 'function') AsyncDisposableStack = AsyncDisposableStackImpl;

// ---- language leftovers (only fill gaps) ----
if (typeof Array.fromAsync !== 'function') {
  def(Array, 'fromAsync', async function (items, mapFn, thisArg) {
    if (mapFn !== undefined && typeof mapFn !== 'function') {
      throw new TypeError('mapFn is not a function');
    }
    const out = [];
    let index = 0;
    if (items !== null && items !== undefined &&
        typeof items[Symbol.asyncIterator] === 'function') {
      const it = items[Symbol.asyncIterator]();
      let step;
      while (!(step = await it.next()).done) {
        let value = await step.value;
        if (mapFn) value = await mapFn.call(thisArg, value, index);
        out.push(value);
        index++;
      }
      return out;
    }
    if (items !== null && items !== undefined &&
        typeof items[Symbol.iterator] === 'function') {
      const it = getIterator(items);
      let step;
      while (!(step = it.next()).done) {
        let value = await step.value;
        if (mapFn) value = await mapFn.call(thisArg, value, index);
        out.push(value);
        index++;
      }
      return out;
    }
    if (items === null || items === undefined) {
      throw new TypeError('Array.fromAsync requires an iterable or array-like');
    }
    const length = Math.max(0, Math.floor(Number(items.length) || 0));
    for (let i = 0; i < length; i++) {
      let value = await items[i];
      if (mapFn) value = await mapFn.call(thisArg, value, i);
      out.push(value);
    }
    return out;
  });
}
if (typeof Promise.try !== 'function') {
  def(Promise, 'try', function (fn) {
    const args = Array.prototype.slice.call(arguments, 1);
    try {
      return Promise.resolve(fn.apply(undefined, args));
    } catch (e) {
      return Promise.reject(e);
    }
  });
}
if (typeof Promise.withResolvers !== 'function') {
  def(Promise, 'withResolvers', function () {
    const d = deferred();
    return { promise: d.promise, resolve: d.resolve, reject: d.reject };
  });
}
if (typeof Object.hasOwn !== 'function') {
  def(Object, 'hasOwn', function (obj, key) {
    if (obj === null || obj === undefined) {
      throw new TypeError('Cannot convert undefined or null to object');
    }
    return Object.prototype.hasOwnProperty.call(Object(obj), key);
  });
}
function groupByImpl(items, callback, asMap) {
  if (typeof callback !== 'function') throw new TypeError('callback is not a function');
  const it = getIterator(items);
  const groups = asMap ? new Map() : Object.create(null);
  let index = 0;
  let step;
  while (!(step = it.next()).done) {
    const value = step.value;
    const key = callback(value, index++);
    if (asMap) {
      if (!groups.has(key)) groups.set(key, []);
      groups.get(key).push(value);
    } else {
      if (typeof key !== 'string' && typeof key !== 'symbol') {
        throw new TypeError('Object.groupBy key must be a string or symbol');
      }
      if (!Object.prototype.hasOwnProperty.call(groups, key)) groups[key] = [];
      groups[key].push(value);
    }
  }
  return groups;
}
if (typeof Object.groupBy !== 'function') {
  def(Object, 'groupBy', function (items, callback) {
    return groupByImpl(items, callback, false);
  });
}
if (typeof Map.groupBy !== 'function') {
  def(Map, 'groupBy', function (items, callback) {
    return groupByImpl(items, callback, true);
  });
}
if (typeof Object.fromEntries !== 'function') {
  def(Object, 'fromEntries', function (entries) {
    const obj = {};
    const it = getIterator(entries);
    let step;
    while (!(step = it.next()).done) {
      const pair = step.value;
      obj[pair[0]] = pair[1];
    }
    return obj;
  });
}
function toIntegerOrInfinity(v) {
  const n = Number(v);
  if (Number.isNaN(n)) return 0;
  if (n === Infinity || n === -Infinity) return n;
  return Math.trunc(n);
}
function relativeIndex(index, length) {
  const i = toIntegerOrInfinity(index);
  return i < 0 ? length + i : i;
}
const arrayProto = Array.prototype;
if (typeof arrayProto.toSorted !== 'function') {
  def(arrayProto, 'toSorted', function (compareFn) {
    if (compareFn !== undefined && typeof compareFn !== 'function') {
      throw new TypeError('compareFn is not a function');
    }
    const copy = Array.prototype.slice.call(this);
    copy.sort(compareFn);
    return copy;
  });
}
if (typeof arrayProto.toReversed !== 'function') {
  def(arrayProto, 'toReversed', function () {
    const copy = Array.prototype.slice.call(this);
    copy.reverse();
    return copy;
  });
}
if (typeof arrayProto.with !== 'function') {
  def(arrayProto, 'with', function (index, value) {
    const copy = Array.prototype.slice.call(this);
    const i = relativeIndex(index, copy.length);
    if (i < 0 || i >= copy.length) throw new RangeError('Invalid index');
    copy[i] = value;
    return copy;
  });
}
if (typeof arrayProto.toSpliced !== 'function') {
  def(arrayProto, 'toSpliced', function (start, deleteCount) {
    const copy = Array.prototype.slice.call(this);
    const items = Array.prototype.slice.call(arguments, 2);
    const len = copy.length;
    let actualStart = relativeIndex(start, len);
    if (actualStart < 0) actualStart = 0;
    if (actualStart > len) actualStart = len;
    let actualDelete;
    if (arguments.length === 0) actualDelete = 0;
    else if (arguments.length === 1) actualDelete = len - actualStart;
    else {
      actualDelete = Math.min(Math.max(toIntegerOrInfinity(deleteCount), 0),
        len - actualStart);
    }
    const out = copy.slice(0, actualStart);
    for (const item of items) out.push(item);
    for (let i = actualStart + actualDelete; i < len; i++) out.push(copy[i]);
    return out;
  });
}
if (typeof arrayProto.findLast !== 'function') {
  def(arrayProto, 'findLast', function (predicate, thisArg) {
    if (typeof predicate !== 'function') throw new TypeError('predicate is not a function');
    for (let i = this.length - 1; i >= 0; i--) {
      if (predicate.call(thisArg, this[i], i, this)) return this[i];
    }
    return undefined;
  });
}
if (typeof arrayProto.findLastIndex !== 'function') {
  def(arrayProto, 'findLastIndex', function (predicate, thisArg) {
    if (typeof predicate !== 'function') throw new TypeError('predicate is not a function');
    for (let i = this.length - 1; i >= 0; i--) {
      if (predicate.call(thisArg, this[i], i, this)) return i;
    }
    return -1;
  });
}
if (typeof arrayProto.flatMap !== 'function') {
  def(arrayProto, 'flatMap', function (callback, thisArg) {
    if (typeof callback !== 'function') throw new TypeError('callback is not a function');
    const out = [];
    for (let i = 0; i < this.length; i++) {
      if (!(i in this)) continue;
      const mapped = callback.call(thisArg, this[i], i, this);
      if (Array.isArray(mapped)) {
        for (const v of mapped) out.push(v);
      } else {
        out.push(mapped);
      }
    }
    return out;
  });
}
if (typeof arrayProto.splice !== 'function') {
  def(arrayProto, 'splice', function (start, deleteCount) {
    const items = Array.prototype.slice.call(arguments, 2);
    const len = this.length;
    let actualStart = relativeIndex(start, len);
    if (actualStart < 0) actualStart = 0;
    if (actualStart > len) actualStart = len;
    let actualDelete;
    if (arguments.length === 0) actualDelete = 0;
    else if (arguments.length === 1) actualDelete = len - actualStart;
    else {
      actualDelete = Math.min(Math.max(toIntegerOrInfinity(deleteCount), 0),
        len - actualStart);
    }
    const removed = [];
    for (let i = 0; i < actualDelete; i++) removed.push(this[actualStart + i]);
    const tail = [];
    for (let i = actualStart + actualDelete; i < len; i++) tail.push(this[i]);
    this.length = actualStart;
    for (const item of items) this.push(item);
    for (const v of tail) this.push(v);
    return removed;
  });
}
if (typeof arrayProto.copyWithin !== 'function') {
  def(arrayProto, 'copyWithin', function (target, start, end) {
    const len = this.length;
    let to = relativeIndex(target, len);
    let from = relativeIndex(start, len);
    let final = end === undefined ? len : relativeIndex(end, len);
    to = Math.min(Math.max(to, 0), len);
    from = Math.min(Math.max(from, 0), len);
    final = Math.min(Math.max(final, 0), len);
    const count = Math.min(final - from, len - to);
    const copy = [];
    for (let i = 0; i < count; i++) copy.push(this[from + i]);
    for (let i = 0; i < count; i++) this[to + i] = copy[i];
    return this;
  });
}
// Byte strings: well-formedness is UTF-8 validity with no
// surrogate code points (ED A0..BF ..) and nothing above U+10FFFF.
function utf8Scan(s, fix) {
  let out = '';
  let wellFormed = true;
  let i = 0;
  const replacement = String.fromCharCode(0xEF, 0xBF, 0xBD);
  while (i < s.length) {
    const b0 = s.charCodeAt(i);
    if (b0 < 0x80) { out += s[i]; i++; continue; }
    let need = 0;
    if (b0 >= 0xC2 && b0 <= 0xDF) need = 1;
    else if (b0 >= 0xE0 && b0 <= 0xEF) need = 2;
    else if (b0 >= 0xF0 && b0 <= 0xF4) need = 3;
    let ok = need > 0 && i + need < s.length;
    if (ok) {
      for (let j = 1; j <= need; j++) {
        const bx = s.charCodeAt(i + j);
        if (bx < 0x80 || bx > 0xBF) { ok = false; break; }
      }
    }
    if (ok && need >= 2) {
      const b1 = s.charCodeAt(i + 1);
      if (b0 === 0xE0 && b1 < 0xA0) ok = false;
      if (b0 === 0xED && b1 > 0x9F) ok = false;
      if (b0 === 0xF0 && b1 < 0x90) ok = false;
      if (b0 === 0xF4 && b1 > 0x8F) ok = false;
    }
    if (ok) {
      out += s.slice(i, i + need + 1);
      i += need + 1;
    } else {
      wellFormed = false;
      if (!fix) return false;
      out += replacement;
      i++;
    }
  }
  return fix ? out : wellFormed;
}
if (typeof String.prototype.isWellFormed !== 'function') {
  def(String.prototype, 'isWellFormed', function () {
    return utf8Scan(String(this), false);
  });
}
if (typeof String.prototype.toWellFormed !== 'function') {
  def(String.prototype, 'toWellFormed', function () {
    return utf8Scan(String(this), true);
  });
}
if (typeof String.fromCodePoint !== 'function') {
  def(String, 'fromCodePoint', function () {
    let out = '';
    for (let a = 0; a < arguments.length; a++) {
      let cp = Number(arguments[a]);
      if (!Number.isInteger(cp) || cp < 0 || cp > 0x10FFFF) {
        throw new RangeError('Invalid code point ' + arguments[a]);
      }
      out += decodeBytes(encodeCodePoint(cp));
    }
    return out;
  });
}
function encodeCodePoint(cp) {
  if (cp < 0x80) return new Uint8Array([cp]);
  if (cp < 0x800) return new Uint8Array([0xC0 | (cp >> 6), 0x80 | (cp & 0x3F)]);
  if (cp < 0x10000) {
    return new Uint8Array([0xE0 | (cp >> 12), 0x80 | ((cp >> 6) & 0x3F),
      0x80 | (cp & 0x3F)]);
  }
  return new Uint8Array([0xF0 | (cp >> 18), 0x80 | ((cp >> 12) & 0x3F),
    0x80 | ((cp >> 6) & 0x3F), 0x80 | (cp & 0x3F)]);
}
if (typeof String.prototype.codePointAt !== 'function') {
  def(String.prototype, 'codePointAt', function (pos) {
    const s = String(this);
    const i = toIntegerOrInfinity(pos);
    if (i < 0 || i >= s.length) return undefined;
    const b0 = s.charCodeAt(i);
    if (b0 < 0x80) return b0;
    let need = 0, cp = 0;
    if (b0 >= 0xC2 && b0 <= 0xDF) { need = 1; cp = b0 & 0x1F; }
    else if (b0 >= 0xE0 && b0 <= 0xEF) { need = 2; cp = b0 & 0x0F; }
    else if (b0 >= 0xF0 && b0 <= 0xF4) { need = 3; cp = b0 & 0x07; }
    else return b0;
    for (let j = 1; j <= need; j++) {
      if (i + j >= s.length) return b0;
      const bx = s.charCodeAt(i + j);
      if (bx < 0x80 || bx > 0xBF) return b0;
      cp = (cp << 6) | (bx & 0x3F);
    }
    return cp;
  });
}
if (typeof Number.isSafeInteger !== 'function') {
  def(Number, 'isSafeInteger', function (v) {
    return Number.isInteger(v) && Math.abs(v) <= 9007199254740991;
  });
}
if (typeof RegExp.escape !== 'function') {
  def(RegExp, 'escape', function (s) {
    return String(s).replace(/[.*+?^${}()|[\]\\\/-]/g, '\\$&');
  });
}

// ---- Set methods ----
function setLikeOther(other) {
  if (other instanceof Set) return other;
  if (isObj(other) && typeof other.has === 'function' &&
      typeof other.keys === 'function') {
    return other;
  }
  if (isObj(other) && typeof other[Symbol.iterator] === 'function') {
    return new Set(other);
  }
  throw new TypeError('Argument is not a Set or set-like object');
}
function setKeys(other) {
  const out = [];
  const it = other.keys();
  let step;
  while (!(step = it.next()).done) out.push(step.value);
  return out;
}
const setProto = Set.prototype;
if (typeof setProto.union !== 'function') {
  def(setProto, 'union', function (other) {
    const o = setLikeOther(other);
    const result = new Set(this);
    for (const v of setKeys(o)) result.add(v);
    return result;
  });
}
if (typeof setProto.intersection !== 'function') {
  def(setProto, 'intersection', function (other) {
    const o = setLikeOther(other);
    const result = new Set();
    const self = this;
    this.forEach(function (v) { if (o.has(v)) result.add(v); });
    return result;
  });
}
if (typeof setProto.difference !== 'function') {
  def(setProto, 'difference', function (other) {
    const o = setLikeOther(other);
    const result = new Set();
    this.forEach(function (v) { if (!o.has(v)) result.add(v); });
    return result;
  });
}
if (typeof setProto.symmetricDifference !== 'function') {
  def(setProto, 'symmetricDifference', function (other) {
    const o = setLikeOther(other);
    const result = new Set();
    const self = this;
    this.forEach(function (v) { if (!o.has(v)) result.add(v); });
    for (const v of setKeys(o)) { if (!self.has(v)) result.add(v); }
    return result;
  });
}
if (typeof setProto.isSubsetOf !== 'function') {
  def(setProto, 'isSubsetOf', function (other) {
    const o = setLikeOther(other);
    let ok = true;
    this.forEach(function (v) { if (!o.has(v)) ok = false; });
    return ok;
  });
}
if (typeof setProto.isSupersetOf !== 'function') {
  def(setProto, 'isSupersetOf', function (other) {
    const o = setLikeOther(other);
    const self = this;
    for (const v of setKeys(o)) { if (!self.has(v)) return false; }
    return true;
  });
}
if (typeof setProto.isDisjointFrom !== 'function') {
  def(setProto, 'isDisjointFrom', function (other) {
    const o = setLikeOther(other);
    let disjoint = true;
    this.forEach(function (v) { if (o.has(v)) disjoint = false; });
    return disjoint;
  });
}
// isDisjointOf is not the spec name; alias for the task wording.
if (typeof setProto.isDisjointOf !== 'function') {
  def(setProto, 'isDisjointOf', setProto.isDisjointFrom);
}

// ---- Iterator helpers ----
// The engine has no %IteratorPrototype%: built-in iterators inherit
// Object.prototype directly. Create Iterator.prototype, splice it
// under the generator prototype, and wrap built-in iterator
// producers so returned iterators get the helpers. Manual next()
// loops throughout: break in for-of over a custom iterator with a
// return() method hangs this engine.
class IteratorCtor {
  constructor() {
    if (this.constructor === IteratorCtor) {
      throw new TypeError('Iterator is an abstract constructor');
    }
  }
}
def(IteratorCtor.prototype, 'constructor', IteratorCtor);
def(IteratorCtor.prototype, Symbol.iterator, function () { return this; });
def(IteratorCtor.prototype, Symbol.toStringTag, 'Iterator');
function wrapIterator(it) {
  if (isObj(it) && typeof it.next === 'function') {
    const proto = Object.getPrototypeOf(it);
    if (proto === Object.prototype || proto === null) {
      try { Object.setPrototypeOf(it, IteratorCtor.prototype); } catch (e) {}
    }
  }
  return it;
}
def(IteratorCtor, 'from', function (obj) {
  if (isObj(obj) && typeof obj.next === 'function') return wrapIterator(obj);
  return wrapIterator(getIterator(obj));
});
function iteratorThis(self, what) {
  if (!isObj(self) || typeof self.next !== 'function') {
    throw new TypeError(what + ' called on incompatible receiver');
  }
  return self;
}
function lazyIterator(nextFn, returnFn) {
  const it = Object.create(IteratorCtor.prototype);
  def(it, 'next', nextFn);
  if (returnFn) def(it, 'return', returnFn);
  return it;
}
const iterProto = IteratorCtor.prototype;
def(iterProto, 'map', function (fn) {
  const it = iteratorThis(this, 'Iterator.prototype.map');
  if (typeof fn !== 'function') throw new TypeError('fn is not a function');
  let index = 0, finished = false;
  return lazyIterator(function () {
    if (finished) return { value: undefined, done: true };
    const step = it.next();
    if (step.done) { finished = true; return { value: undefined, done: true }; }
    try {
      return { value: fn(step.value, index++), done: false };
    } catch (e) { finished = true; closeIterator(it); throw e; }
  }, function (value) {
    finished = true; closeIterator(it);
    return { value: value, done: true };
  });
});
def(iterProto, 'filter', function (fn) {
  const it = iteratorThis(this, 'Iterator.prototype.filter');
  if (typeof fn !== 'function') throw new TypeError('fn is not a function');
  let index = 0, finished = false;
  return lazyIterator(function () {
    while (!finished) {
      const step = it.next();
      if (step.done) { finished = true; break; }
      let keep;
      try { keep = fn(step.value, index++); }
      catch (e) { finished = true; closeIterator(it); throw e; }
      if (keep) return { value: step.value, done: false };
    }
    return { value: undefined, done: true };
  }, function (value) {
    finished = true; closeIterator(it);
    return { value: value, done: true };
  });
});
function iteratorLimit(limit, what) {
  const n = Number(limit);
  if (Number.isNaN(n) || n < 0) throw new RangeError(what + ' limit must be non-negative');
  return n === Infinity ? Infinity : Math.floor(n);
}
def(iterProto, 'take', function (limit) {
  const it = iteratorThis(this, 'Iterator.prototype.take');
  let remaining = iteratorLimit(limit, 'take');
  let finished = false;
  return lazyIterator(function () {
    if (finished || remaining <= 0) {
      if (!finished) { finished = true; closeIterator(it); }
      return { value: undefined, done: true };
    }
    const step = it.next();
    if (step.done) { finished = true; return { value: undefined, done: true }; }
    remaining--;
    if (remaining <= 0) { finished = true; closeIterator(it); }
    return { value: step.value, done: false };
  }, function (value) {
    finished = true; closeIterator(it);
    return { value: value, done: true };
  });
});
def(iterProto, 'drop', function (limit) {
  const it = iteratorThis(this, 'Iterator.prototype.drop');
  let toDrop = iteratorLimit(limit, 'drop');
  let finished = false;
  return lazyIterator(function () {
    while (!finished && toDrop > 0) {
      const skipped = it.next();
      if (skipped.done) { finished = true; break; }
      toDrop--;
    }
    if (finished) return { value: undefined, done: true };
    const step = it.next();
    if (step.done) { finished = true; return { value: undefined, done: true }; }
    return { value: step.value, done: false };
  }, function (value) {
    finished = true; closeIterator(it);
    return { value: value, done: true };
  });
});
def(iterProto, 'flatMap', function (fn) {
  const it = iteratorThis(this, 'Iterator.prototype.flatMap');
  if (typeof fn !== 'function') throw new TypeError('fn is not a function');
  let index = 0, finished = false, inner = null;
  return lazyIterator(function () {
    while (!finished) {
      if (inner !== null) {
        const innerStep = inner.next();
        if (!innerStep.done) return { value: innerStep.value, done: false };
        inner = null;
      }
      const step = it.next();
      if (step.done) { finished = true; break; }
      let mapped;
      try { mapped = fn(step.value, index++); }
      catch (e) { finished = true; closeIterator(it); throw e; }
      inner = (isObj(mapped) && typeof mapped.next === 'function')
        ? mapped : getIterator(mapped);
    }
    return { value: undefined, done: true };
  }, function (value) {
    finished = true;
    if (inner !== null) closeIterator(inner);
    closeIterator(it);
    return { value: value, done: true };
  });
});
def(iterProto, 'toArray', function () {
  const it = iteratorThis(this, 'Iterator.prototype.toArray');
  const out = [];
  let step;
  while (!(step = it.next()).done) out.push(step.value);
  return out;
});
def(iterProto, 'reduce', function (fn) {
  const it = iteratorThis(this, 'Iterator.prototype.reduce');
  if (typeof fn !== 'function') throw new TypeError('fn is not a function');
  let accumulator, index = 0;
  if (arguments.length >= 2) {
    accumulator = arguments[1];
  } else {
    const first = it.next();
    if (first.done) throw new TypeError('Reduce of empty iterator with no initial value');
    accumulator = first.value;
    index = 1;
  }
  let step;
  while (!(step = it.next()).done) {
    accumulator = fn(accumulator, step.value, index++);
  }
  return accumulator;
});
def(iterProto, 'forEach', function (fn) {
  const it = iteratorThis(this, 'Iterator.prototype.forEach');
  if (typeof fn !== 'function') throw new TypeError('fn is not a function');
  let index = 0, step;
  while (!(step = it.next()).done) fn(step.value, index++);
  return undefined;
});
def(iterProto, 'some', function (fn) {
  const it = iteratorThis(this, 'Iterator.prototype.some');
  if (typeof fn !== 'function') throw new TypeError('fn is not a function');
  let index = 0, step;
  while (!(step = it.next()).done) {
    if (fn(step.value, index++)) { closeIterator(it); return true; }
  }
  return false;
});
def(iterProto, 'every', function (fn) {
  const it = iteratorThis(this, 'Iterator.prototype.every');
  if (typeof fn !== 'function') throw new TypeError('fn is not a function');
  let index = 0, step;
  while (!(step = it.next()).done) {
    if (!fn(step.value, index++)) { closeIterator(it); return false; }
  }
  return true;
});
def(iterProto, 'find', function (fn) {
  const it = iteratorThis(this, 'Iterator.prototype.find');
  if (typeof fn !== 'function') throw new TypeError('fn is not a function');
  let index = 0, step;
  while (!(step = it.next()).done) {
    if (fn(step.value, index++)) { closeIterator(it); return step.value; }
  }
  return undefined;
});
Iterator = IteratorCtor;
try {
  const probeGen = (function* () {})();
  const genProto = Object.getPrototypeOf(probeGen);
  probeGen.next(); // complete it: an unstarted generator parks a thread
  if (genProto && genProto !== Object.prototype) {
    Object.setPrototypeOf(genProto, IteratorCtor.prototype);
  }
} catch (e) {}
function patchIteratorProducer(proto, names) {
  if (!proto) return;
  const seen = new Map(); // preserve @@iterator === entries identity
  for (const name of names) {
    const orig = proto[name];
    if (typeof orig !== 'function') continue;
    if (!seen.has(orig)) {
      seen.set(orig, function () {
        return wrapIterator(orig.apply(this, arguments));
      });
    }
    def(proto, name, seen.get(orig));
  }
}
patchIteratorProducer(Array.prototype,
  [Symbol.iterator, 'entries', 'keys', 'values']);
patchIteratorProducer(String.prototype, [Symbol.iterator]);
patchIteratorProducer(Map.prototype,
  [Symbol.iterator, 'entries', 'keys', 'values']);
patchIteratorProducer(Set.prototype,
  [Symbol.iterator, 'entries', 'keys', 'values']);
if (typeof Uint8Array !== 'undefined') {
  patchIteratorProducer(Uint8Array.prototype,
    [Symbol.iterator, 'entries', 'keys', 'values']);
}
patchIteratorProducer(Headers.prototype,
  [Symbol.iterator, 'entries', 'keys', 'values']);
patchIteratorProducer(URLSearchParams.prototype,
  [Symbol.iterator, 'entries', 'keys', 'values']);
// FormData producers are replaced wholesale below.

// ---- Streams ----
const rsState = new WeakMap();
const readerState = new WeakMap();
const wsState = new WeakMap();
const writerState = new WeakMap();
const tsState = new WeakMap();

function rsBrand(stream) {
  const s = rsState.get(stream);
  if (!s) throw illegal('ReadableStream method');
  return s;
}
function rsPendingReads(s) {
  if (!s.reader) return [];
  const rs = readerState.get(s.reader);
  return rs ? rs.readRequests : [];
}
function rsClose(s) {
  if (s.state !== 'readable') return;
  s.state = 'closed';
  s.queue.length = 0;
  const pending = rsPendingReads(s);
  while (pending.length > 0) {
    pending.shift().resolve({ value: undefined, done: true });
  }
  if (s.reader) {
    const rs = readerState.get(s.reader);
    if (rs) rs.closedDeferred.resolve(undefined);
  }
}
function rsError(s, error) {
  if (s.state !== 'readable') return;
  s.state = 'errored';
  s.error = error;
  s.queue.length = 0;
  const pending = rsPendingReads(s);
  while (pending.length > 0) pending.shift().reject(error);
  if (s.reader) {
    const rs = readerState.get(s.reader);
    if (rs) rs.closedDeferred.reject(error);
  }
}
function rsFulfillReads(s) {
  const pending = rsPendingReads(s);
  while (s.queue.length > 0 && pending.length > 0) {
    const chunk = s.queue.shift();
    pending.shift().resolve({ value: chunk, done: false });
  }
  if (s.closeRequested && s.queue.length === 0 && s.state === 'readable') {
    rsClose(s);
  }
}
function rsMaybePull(s) {
  if (!s.started || s.state !== 'readable' || s.closeRequested) return;
  if (s.queue.length >= s.hwm && rsPendingReads(s).length === 0) return;
  if (typeof s.source.pull !== 'function') return;
  if (s.pulling) { s.pullAgain = true; return; }
  s.pulling = true;
  let result;
  try {
    result = s.source.pull(s.controller);
  } catch (e) {
    s.pulling = false;
    rsError(s, e);
    return;
  }
  Promise.resolve(result).then(function () {
    s.pulling = false;
    if (s.pullAgain) {
      s.pullAgain = false;
      rsMaybePull(s);
    }
  }, function (e) {
    s.pulling = false;
    rsError(s, e);
  });
}
function rsCancel(s, reason) {
  if (s.state === 'closed') return Promise.resolve(undefined);
  if (s.state === 'errored') return Promise.reject(s.error);
  s.state = 'closed';
  s.queue.length = 0;
  const pending = rsPendingReads(s);
  while (pending.length > 0) {
    pending.shift().resolve({ value: undefined, done: true });
  }
  if (s.reader) {
    const rs = readerState.get(s.reader);
    if (rs) rs.closedDeferred.resolve(undefined);
  }
  if (typeof s.source.cancel === 'function') {
    try {
      return Promise.resolve(s.source.cancel(reason)).then(function () { return undefined; });
    } catch (e) {
      return Promise.reject(e);
    }
  }
  return Promise.resolve(undefined);
}

class ReadableStreamDefaultReaderImpl {
  constructor(stream) {
    const s = rsBrand(stream);
    if (s.reader) throw new TypeError('ReadableStream is locked');
    readerState.set(this, {
      stream: stream, s: s, readRequests: [], closedDeferred: deferred()
    });
    s.reader = this;
    if (s.state === 'closed') {
      readerState.get(this).closedDeferred.resolve(undefined);
    } else if (s.state === 'errored') {
      readerState.get(this).closedDeferred.reject(s.error);
    }
    rsMaybePull(s);
  }
  get closed() {
    const rs = readerState.get(this);
    if (!rs) throw illegal('ReadableStreamDefaultReader.closed');
    return rs.closedDeferred.promise;
  }
  read() {
    const rs = readerState.get(this);
    if (!rs) return Promise.reject(illegal('read'));
    const s = rs.s;
    if (s.reader !== this) {
      return Promise.reject(new TypeError('Reader has been released'));
    }
    s.disturbed = true;
    if (s.queue.length > 0) {
      const chunk = s.queue.shift();
      if (s.closeRequested && s.queue.length === 0) rsClose(s);
      else rsMaybePull(s);
      return Promise.resolve({ value: chunk, done: false });
    }
    if (s.state === 'closed') {
      return Promise.resolve({ value: undefined, done: true });
    }
    if (s.state === 'errored') return Promise.reject(s.error);
    const d = deferred();
    rs.readRequests.push(d);
    rsMaybePull(s);
    return d.promise;
  }
  cancel(reason) {
    const rs = readerState.get(this);
    if (!rs) return Promise.reject(illegal('cancel'));
    if (rs.s.reader !== this) {
      return Promise.reject(new TypeError('Reader has been released'));
    }
    return rsCancel(rs.s, reason);
  }
  releaseLock() {
    const rs = readerState.get(this);
    if (!rs) throw illegal('releaseLock');
    const s = rs.s;
    if (s.reader !== this) return;
    while (rs.readRequests.length > 0) {
      rs.readRequests.shift().reject(
        new TypeError('Reader was released with pending read requests'));
    }
    s.reader = null;
    if (s.state === 'readable') {
      rs.closedDeferred.reject(
        new TypeError('Reader was released before the stream closed'));
    }
  }
}
tag(ReadableStreamDefaultReaderImpl, 'ReadableStreamDefaultReader');
ReadableStreamDefaultReader = ReadableStreamDefaultReaderImpl;

class ReadableStreamImpl {
  constructor(underlyingSource, strategy) {
    const source = underlyingSource || {};
    if (!isObj(source)) throw new TypeError('Underlying source must be an object');
    let hwm = 1;
    if (strategy && strategy.highWaterMark !== undefined) {
      hwm = Number(strategy.highWaterMark);
      if (Number.isNaN(hwm) || hwm < 0) {
        throw new RangeError('Invalid highWaterMark');
      }
    }
    const s = {
      queue: [], state: 'readable', error: undefined, reader: null,
      source: source, hwm: hwm, pulling: false, pullAgain: false,
      started: false, closeRequested: false, disturbed: false,
      controller: null
    };
    rsState.set(this, s);
    const controller = {
      enqueue: function (chunk) {
        if (s.state !== 'readable' || s.closeRequested) {
          throw new TypeError('Cannot enqueue into a closed or errored stream');
        }
        s.queue.push(chunk);
        rsFulfillReads(s);
      },
      close: function () {
        if (s.state !== 'readable' || s.closeRequested) return;
        s.closeRequested = true;
        if (s.queue.length === 0) rsClose(s);
      },
      error: function (e) { rsError(s, e); }
    };
    defGet(controller, 'desiredSize', function () {
      if (s.state === 'errored') return null;
      if (s.state === 'closed') return 0;
      return s.hwm - s.queue.length;
    });
    s.controller = controller;
    let startResult;
    try {
      startResult = typeof source.start === 'function'
        ? source.start(controller) : undefined;
    } catch (e) {
      rsError(s, e);
      startResult = undefined;
    }
    Promise.resolve(startResult).then(function () {
      s.started = true;
      rsMaybePull(s);
    }, function (e) {
      s.started = true;
      rsError(s, e);
    });
  }
  get locked() { return !!rsBrand(this).reader; }
  getReader(options) {
    if (options && options.mode === 'byob') {
      throw new TypeError('BYOB readers are not supported');
    }
    return new ReadableStreamDefaultReaderImpl(this);
  }
  cancel(reason) {
    const s = rsBrand(this);
    if (s.reader) {
      return Promise.reject(new TypeError('Cannot cancel a locked stream'));
    }
    return rsCancel(s, reason);
  }
  tee() {
    const s = rsBrand(this);
    if (s.reader) throw new TypeError('Cannot tee a locked stream');
    const reader = this.getReader();
    let reading = false;
    let cancelled1 = false, cancelled2 = false;
    let controller1 = null, controller2 = null;
    function pull() {
      if (reading) return Promise.resolve(undefined);
      reading = true;
      return reader.read().then(function (result) {
        reading = false;
        if (result.done) {
          if (!cancelled1 && controller1) controller1.close();
          if (!cancelled2 && controller2) controller2.close();
        } else {
          if (!cancelled1 && controller1) controller1.enqueue(result.value);
          if (!cancelled2 && controller2) controller2.enqueue(result.value);
        }
        return undefined;
      }, function (e) {
        reading = false;
        if (!cancelled1 && controller1) controller1.error(e);
        if (!cancelled2 && controller2) controller2.error(e);
        return undefined;
      });
    }
    function makeCancel(which) {
      return function (reason) {
        if (which === 1) cancelled1 = true; else cancelled2 = true;
        if (cancelled1 && cancelled2) return reader.cancel(reason);
        return Promise.resolve(undefined);
      };
    }
    const branch1 = new ReadableStreamImpl({
      start: function (c) { controller1 = c; },
      pull: pull, cancel: makeCancel(1)
    });
    const branch2 = new ReadableStreamImpl({
      start: function (c) { controller2 = c; },
      pull: pull, cancel: makeCancel(2)
    });
    return [branch1, branch2];
  }
  pipeTo(destination, options) {
    const s = rsBrand(this);
    const opts = options || {};
    let reader, writer;
    try {
      reader = this.getReader();
      writer = destination.getWriter();
    } catch (e) {
      if (reader) reader.releaseLock();
      return Promise.reject(e);
    }
    const signal = opts.signal;
    return (async function () {
      try {
        for (;;) {
          if (signal && signal.aborted) throw signal.reason;
          const result = await reader.read();
          if (result.done) break;
          await writer.ready;
          await writer.write(result.value);
        }
        if (!opts.preventClose) await writer.close();
      } catch (e) {
        if (!opts.preventAbort) {
          try { await writer.abort(e); } catch (e2) {}
        }
        if (!opts.preventCancel) {
          try { await reader.cancel(e); } catch (e2) {}
        }
        throw e;
      } finally {
        try { writer.releaseLock(); } catch (e) {}
        try { reader.releaseLock(); } catch (e) {}
      }
    })();
  }
  pipeThrough(transform, options) {
    const piped = this.pipeTo(transform.writable, options);
    piped.catch(function () {});
    return transform.readable;
  }
  values(options) { return this[Symbol.asyncIterator](options); }
  static from(iterable) {
    let iterator = null;
    function ensureIterator() {
      if (iterator) return iterator;
      if (iterable && typeof iterable[Symbol.asyncIterator] === 'function') {
        iterator = iterable[Symbol.asyncIterator]();
      } else {
        iterator = getIterator(iterable);
      }
      return iterator;
    }
    return new ReadableStreamImpl({
      pull: function (controller) {
        let it;
        try { it = ensureIterator(); }
        catch (e) { controller.error(e); return undefined; }
        return Promise.resolve(it.next()).then(function (result) {
          if (result.done) controller.close();
          else controller.enqueue(result.value);
        }, function (e) { controller.error(e); });
      },
      cancel: function (reason) {
        if (iterator && typeof iterator.return === 'function') {
          return iterator.return(reason);
        }
        return undefined;
      }
    });
  }
}
def(ReadableStreamImpl.prototype, Symbol.asyncIterator, function (options) {
  const reader = this.getReader();
  const preventCancel = !!(options && options.preventCancel);
  let finished = false;
  const iterator = {
    next: function () {
      return reader.read().then(function (result) {
        if (result.done) {
          finished = true;
          try { reader.releaseLock(); } catch (e) {}
        }
        return result;
      });
    },
    return: function (value) {
      if (finished) return Promise.resolve({ value: value, done: true });
      finished = true;
      function done() {
        try { reader.releaseLock(); } catch (e) {}
        return { value: value, done: true };
      }
      if (preventCancel) return Promise.resolve(done());
      return reader.cancel().then(done, done);
    }
  };
  def(iterator, Symbol.asyncIterator, function () { return this; });
  return iterator;
});
tag(ReadableStreamImpl, 'ReadableStream');
ReadableStream = ReadableStreamImpl;

function wsBrand(stream) {
  const s = wsState.get(stream);
  if (!s) throw illegal('WritableStream method');
  return s;
}
function wsUpdateReady(s) {
  const readyNow = s.state === 'writable' && s.queue.length < s.hwm;
  if (readyNow && !s.isReady) {
    s.isReady = true;
    s.readyDeferred.resolve(undefined);
  } else if (!readyNow && s.isReady && s.state === 'writable') {
    s.isReady = false;
    s.readyDeferred = deferred();
  }
}
function wsSettleClosed(s, error, isError) {
  if (isError) {
    s.closedDeferred.reject(error);
    if (s.writer) {
      const ws = writerState.get(s.writer);
      if (ws) ws.closedDeferred.reject(error);
    }
  } else {
    s.closedDeferred.resolve(undefined);
    if (s.writer) {
      const ws = writerState.get(s.writer);
      if (ws) ws.closedDeferred.resolve(undefined);
    }
  }
}
function wsError(s, error) {
  if (s.state !== 'writable') return;
  s.state = 'errored';
  s.error = error;
  const queued = s.queue;
  s.queue = [];
  for (const item of queued) {
    if (!item.settled) { item.settled = true; item.deferred.reject(error); }
  }
  if (s.closeRequest) {
    s.closeRequest.reject(error);
    s.closeRequest = null;
  }
  if (s.isReady) {
    s.isReady = false;
    s.readyDeferred = deferred();
  }
  s.readyDeferred.reject(error);
  wsSettleClosed(s, error, true);
}
function wsProcess(s) {
  if (!s.started || s.writing || s.state !== 'writable') return;
  if (s.queue.length === 0) {
    if (s.closeRequest) {
      const closeRequest = s.closeRequest;
      s.closeRequest = null;
      let result;
      try {
        result = typeof s.sink.close === 'function'
          ? s.sink.close(s.controller) : undefined;
      } catch (e) {
        wsError(s, e);
        closeRequest.reject(e);
        return;
      }
      Promise.resolve(result).then(function () {
        if (s.state !== 'writable') return;
        s.state = 'closed';
        wsSettleClosed(s, undefined, false);
        closeRequest.resolve(undefined);
      }, function (e) {
        wsError(s, e);
        closeRequest.reject(e);
      });
    }
    return;
  }
  const item = s.queue[0];
  s.writing = true;
  let result;
  try {
    result = typeof s.sink.write === 'function'
      ? s.sink.write(item.chunk, s.controller) : undefined;
  } catch (e) {
    s.writing = false;
    s.queue.shift();
    if (!item.settled) { item.settled = true; item.deferred.reject(e); }
    wsError(s, e);
    return;
  }
  Promise.resolve(result).then(function () {
    s.writing = false;
    const index = s.queue.indexOf(item);
    if (index >= 0) s.queue.splice(index, 1);
    if (!item.settled) { item.settled = true; item.deferred.resolve(undefined); }
    wsUpdateReady(s);
    wsProcess(s);
  }, function (e) {
    s.writing = false;
    const index = s.queue.indexOf(item);
    if (index >= 0) s.queue.splice(index, 1);
    if (!item.settled) { item.settled = true; item.deferred.reject(e); }
    wsError(s, e);
  });
}
function wsAbort(s, reason) {
  if (s.state === 'closed') return Promise.resolve(undefined);
  if (s.state === 'errored') return Promise.reject(s.error);
  const error = reason === undefined
    ? new DOMException('The operation was aborted', 'AbortError') : reason;
  try { s.abortController.abort(error); } catch (e) {}
  let abortResult;
  if (typeof s.sink.abort === 'function') {
    try { abortResult = s.sink.abort(error); }
    catch (e) { abortResult = Promise.reject(e); }
  }
  wsError(s, error);
  return Promise.resolve(abortResult).then(function () { return undefined; });
}
function wsClose(s) {
  if (s.state === 'closed') return Promise.resolve(undefined);
  if (s.state === 'errored') return Promise.reject(s.error);
  if (s.closeRequest) return s.closeRequest.promise;
  const request = deferred();
  s.closeRequest = request;
  wsProcess(s);
  return request.promise;
}

class WritableStreamDefaultWriterImpl {
  constructor(stream) {
    const s = wsBrand(stream);
    if (s.writer) throw new TypeError('WritableStream is locked');
    writerState.set(this, { stream: stream, s: s, closedDeferred: deferred() });
    s.writer = this;
    if (s.state === 'closed') {
      writerState.get(this).closedDeferred.resolve(undefined);
    } else if (s.state === 'errored') {
      writerState.get(this).closedDeferred.reject(s.error);
    }
  }
  get closed() {
    const ws = writerState.get(this);
    if (!ws) throw illegal('WritableStreamDefaultWriter.closed');
    return ws.closedDeferred.promise;
  }
  get ready() {
    const ws = writerState.get(this);
    if (!ws) throw illegal('WritableStreamDefaultWriter.ready');
    return ws.s.readyDeferred.promise;
  }
  get desiredSize() {
    const ws = writerState.get(this);
    if (!ws) throw illegal('desiredSize');
    const s = ws.s;
    if (s.state === 'errored') return null;
    if (s.state === 'closed' || s.closeRequest) return 0;
    return s.hwm - s.queue.length;
  }
  write(chunk) {
    const ws = writerState.get(this);
    if (!ws) return Promise.reject(illegal('write'));
    const s = ws.s;
    if (s.writer !== this) {
      return Promise.reject(new TypeError('Writer has been released'));
    }
    if (s.state === 'errored') return Promise.reject(s.error);
    if (s.state === 'closed' || s.closeRequest) {
      return Promise.reject(new TypeError('Cannot write to a closed stream'));
    }
    const item = { chunk: chunk, deferred: deferred(), settled: false };
    s.queue.push(item);
    wsUpdateReady(s);
    wsProcess(s);
    return item.deferred.promise;
  }
  close() {
    const ws = writerState.get(this);
    if (!ws) return Promise.reject(illegal('close'));
    if (ws.s.writer !== this) {
      return Promise.reject(new TypeError('Writer has been released'));
    }
    return wsClose(ws.s);
  }
  abort(reason) {
    const ws = writerState.get(this);
    if (!ws) return Promise.reject(illegal('abort'));
    if (ws.s.writer !== this) {
      return Promise.reject(new TypeError('Writer has been released'));
    }
    return wsAbort(ws.s, reason);
  }
  releaseLock() {
    const ws = writerState.get(this);
    if (!ws) throw illegal('releaseLock');
    const s = ws.s;
    if (s.writer !== this) return;
    s.writer = null;
    if (s.state === 'writable') {
      ws.closedDeferred.reject(
        new TypeError('Writer was released before the stream closed'));
    }
  }
}
tag(WritableStreamDefaultWriterImpl, 'WritableStreamDefaultWriter');
WritableStreamDefaultWriter = WritableStreamDefaultWriterImpl;

class WritableStreamImpl {
  constructor(underlyingSink, strategy) {
    const sink = underlyingSink || {};
    if (!isObj(sink)) throw new TypeError('Underlying sink must be an object');
    let hwm = 1;
    if (strategy && strategy.highWaterMark !== undefined) {
      hwm = Number(strategy.highWaterMark);
      if (Number.isNaN(hwm) || hwm < 0) {
        throw new RangeError('Invalid highWaterMark');
      }
    }
    const s = {
      queue: [], state: 'writable', error: undefined, writer: null,
      sink: sink, hwm: hwm, writing: false, started: false,
      closeRequest: null, closedDeferred: deferred(),
      readyDeferred: deferred(), isReady: true,
      abortController: new AbortController(), controller: null
    };
    s.readyDeferred.resolve(undefined);
    wsState.set(this, s);
    const controller = {
      error: function (e) { wsError(s, e); }
    };
    defGet(controller, 'signal', function () { return s.abortController.signal; });
    s.controller = controller;
    let startResult;
    try {
      startResult = typeof sink.start === 'function'
        ? sink.start(controller) : undefined;
    } catch (e) {
      wsError(s, e);
      startResult = undefined;
    }
    Promise.resolve(startResult).then(function () {
      s.started = true;
      wsProcess(s);
    }, function (e) {
      s.started = true;
      wsError(s, e);
    });
  }
  get locked() { return !!wsBrand(this).writer; }
  getWriter() { return new WritableStreamDefaultWriterImpl(this); }
  close() {
    const s = wsBrand(this);
    if (s.writer) {
      return Promise.reject(new TypeError('Cannot close a locked stream'));
    }
    return wsClose(s);
  }
  abort(reason) {
    return wsAbort(wsBrand(this), reason);
  }
}
tag(WritableStreamImpl, 'WritableStream');
WritableStream = WritableStreamImpl;

class TransformStreamImpl {
  constructor(transformer, writableStrategy, readableStrategy) {
    const t = transformer || {};
    let readableController = null;
    let writableRef = null;
    const transformController = {
      enqueue: function (chunk) {
        if (readableController) readableController.enqueue(chunk);
      },
      terminate: function () {
        if (readableController) readableController.close();
        if (writableRef) {
          const s = wsState.get(writableRef);
          if (s && s.state === 'writable') {
            wsError(s, new TypeError('Transform stream terminated'));
          }
        }
      },
      error: function (e) {
        if (readableController) readableController.error(e);
      }
    };
    defGet(transformController, 'desiredSize', function () {
      return readableController ? readableController.desiredSize : null;
    });
    const readable = new ReadableStreamImpl({
      start: function (c) { readableController = c; },
      cancel: function (reason) {
        if (writableRef) {
          const s = wsState.get(writableRef);
          if (s && s.state === 'writable') wsError(s, reason);
        }
        return undefined;
      }
    }, readableStrategy);
    const writable = new WritableStreamImpl({
      start: function () {
        return typeof t.start === 'function'
          ? t.start(transformController) : undefined;
      },
      write: function (chunk) {
        let result;
        try {
          result = typeof t.transform === 'function'
            ? t.transform(chunk, transformController)
            : transformController.enqueue(chunk);
        } catch (e) {
          if (readableController) readableController.error(e);
          throw e;
        }
        return Promise.resolve(result).then(undefined, function (e) {
          if (readableController) readableController.error(e);
          throw e;
        });
      },
      close: function () {
        const result = typeof t.flush === 'function'
          ? t.flush(transformController) : undefined;
        return Promise.resolve(result).then(function () {
          if (readableController) readableController.close();
        }, function (e) {
          if (readableController) readableController.error(e);
          throw e;
        });
      },
      abort: function (reason) {
        if (readableController) readableController.error(reason);
        return undefined;
      }
    }, writableStrategy);
    writableRef = writable;
    tsState.set(this, { readable: readable, writable: writable });
  }
  get readable() {
    const s = tsState.get(this);
    if (!s) throw illegal('TransformStream.readable');
    return s.readable;
  }
  get writable() {
    const s = tsState.get(this);
    if (!s) throw illegal('TransformStream.writable');
    return s.writable;
  }
}
tag(TransformStreamImpl, 'TransformStream');
TransformStream = TransformStreamImpl;

class TextEncoderStreamImpl extends TransformStreamImpl {
  constructor() {
    super({
      transform: function (chunk, controller) {
        controller.enqueue(textEncoder.encode(String(chunk)));
      }
    });
  }
  get encoding() { return 'utf-8'; }
}
tag(TextEncoderStreamImpl, 'TextEncoderStream');
TextEncoderStream = TextEncoderStreamImpl;

function utf8CompleteLength(bytes) {
  let i = 0;
  while (i < bytes.length) {
    const b0 = bytes[i];
    let need = 0;
    if (b0 < 0x80) need = 0;
    else if (b0 >= 0xC2 && b0 <= 0xDF) need = 1;
    else if (b0 >= 0xE0 && b0 <= 0xEF) need = 2;
    else if (b0 >= 0xF0 && b0 <= 0xF4) need = 3;
    else { i++; continue; }
    if (i + need >= bytes.length) {
      // Incomplete only if the bytes present are valid continuations.
      let valid = true;
      for (let j = i + 1; j < bytes.length; j++) {
        if (bytes[j] < 0x80 || bytes[j] > 0xBF) valid = false;
      }
      return valid ? i : bytes.length;
    }
    i += need + 1;
  }
  return bytes.length;
}
class TextDecoderStreamImpl extends TransformStreamImpl {
  constructor(label, options) {
    let leftover = new Uint8Array(0);
    const opts = options || {};
    super({
      transform: function (chunk, controller) {
        let bytes;
        if (chunk instanceof Uint8Array) bytes = chunk;
        else if (chunk instanceof ArrayBuffer) bytes = new Uint8Array(chunk);
        else if (ArrayBuffer.isView(chunk)) {
          bytes = new Uint8Array(chunk.buffer, chunk.byteOffset, chunk.byteLength);
        } else {
          bytes = textEncoder.encode(String(chunk));
        }
        const combined = concatBytes([leftover, bytes]);
        const complete = utf8CompleteLength(combined);
        leftover = combined.slice(complete);
        if (complete > 0) {
          controller.enqueue(textDecoder.decode(combined.slice(0, complete)));
        }
      },
      flush: function (controller) {
        if (leftover.length > 0) {
          controller.enqueue(textDecoder.decode(leftover));
          leftover = new Uint8Array(0);
        }
      }
    });
    this._encoding = label ? String(label).toLowerCase() : 'utf-8';
    this._fatal = !!opts.fatal;
    this._ignoreBOM = !!opts.ignoreBOM;
  }
  get encoding() { return this._encoding; }
  get fatal() { return this._fatal; }
  get ignoreBOM() { return this._ignoreBOM; }
}
tag(TextDecoderStreamImpl, 'TextDecoderStream');
TextDecoderStream = TextDecoderStreamImpl;

async function readAllChunks(stream) {
  const reader = stream.getReader();
  const chunks = [];
  try {
    for (;;) {
      const result = await reader.read();
      if (result.done) break;
      chunks.push(result.value);
    }
  } finally {
    try { reader.releaseLock(); } catch (e) {}
  }
  return chunks;
}
function chunkToBytes(chunk) {
  if (typeof chunk === 'string') return encodeText(chunk);
  if (chunk instanceof Uint8Array) return chunk;
  if (chunk instanceof ArrayBuffer) return new Uint8Array(chunk);
  if (ArrayBuffer.isView(chunk)) {
    return new Uint8Array(chunk.buffer, chunk.byteOffset, chunk.byteLength);
  }
  return encodeText(String(chunk));
}
async function readAllBytes(stream) {
  const chunks = await readAllChunks(stream);
  return concatBytes(chunks.map(chunkToBytes));
}

// ---- Blob / File ----
const blobState = new WeakMap();
const fileState = new WeakMap();
function blobBrand(blob) {
  const s = blobState.get(blob);
  if (!s) throw illegal('Blob method');
  return s;
}
function normalizeBlobType(type) {
  if (type === undefined || type === null) return '';
  const t = String(type).toLowerCase();
  for (let i = 0; i < t.length; i++) {
    const c = t.charCodeAt(i);
    if (c < 0x20 || c > 0x7E) return '';
  }
  return t;
}
function partToBytes(part) {
  if (typeof part === 'string') return encodeText(part);
  if (isObj(part) && blobState.has(part)) return blobState.get(part).bytes.slice();
  if (part instanceof ArrayBuffer) return new Uint8Array(part).slice();
  if (ArrayBuffer.isView(part)) {
    return new Uint8Array(part.buffer, part.byteOffset, part.byteLength).slice();
  }
  return encodeText(String(part));
}
function partsToBytes(parts) {
  if (parts === undefined || parts === null) return new Uint8Array(0);
  const it = getIterator(parts);
  const list = [];
  let step;
  while (!(step = it.next()).done) list.push(partToBytes(step.value));
  return concatBytes(list);
}
class BlobImpl {
  constructor(parts, options) {
    const opts = options || {};
    blobState.set(this, {
      bytes: partsToBytes(parts),
      type: normalizeBlobType(opts.type)
    });
  }
  get size() { return blobBrand(this).bytes.length; }
  get type() { return blobBrand(this).type; }
  slice(start, end, contentType) {
    const s = blobBrand(this);
    const len = s.bytes.length;
    let from = start === undefined ? 0 : relativeIndex(start, len);
    let to = end === undefined ? len : relativeIndex(end, len);
    from = Math.min(Math.max(from, 0), len);
    to = Math.min(Math.max(to, 0), len);
    if (to < from) to = from;
    const result = Object.create(BlobImpl.prototype);
    blobState.set(result, {
      bytes: s.bytes.slice(from, to),
      type: normalizeBlobType(contentType)
    });
    return result;
  }
  text() {
    const s = blobBrand(this);
    return Promise.resolve(decodeBytes(s.bytes.slice()));
  }
  arrayBuffer() {
    const s = blobBrand(this);
    return Promise.resolve(s.bytes.slice().buffer);
  }
  bytes() {
    const s = blobBrand(this);
    return Promise.resolve(s.bytes.slice());
  }
  stream() {
    const s = blobBrand(this);
    const bytes = s.bytes.slice();
    return new ReadableStreamImpl({
      start: function (controller) {
        if (bytes.length > 0) controller.enqueue(bytes);
        controller.close();
      }
    });
  }
}
tag(BlobImpl, 'Blob');
Blob = BlobImpl;

class FileImpl extends BlobImpl {
  constructor(parts, name, options) {
    super(parts, options);
    const opts = options || {};
    fileState.set(this, {
      name: String(name),
      lastModified: opts.lastModified !== undefined
        ? Number(opts.lastModified) : Date.now()
    });
  }
  get name() {
    const s = fileState.get(this);
    if (!s) throw illegal('File.name');
    return s.name;
  }
  get lastModified() {
    const s = fileState.get(this);
    if (!s) throw illegal('File.lastModified');
    return s.lastModified;
  }
}
tag(FileImpl, 'File');
File = FileImpl;

// ---- FormData with Blob/File values ----
// Native FormData stores strings only, so the bootstrap keeps the
// entry list itself and intercepts every body path (fetch and the
// Request/Response constructors) before native code sees a
// FormData. Entries added through these methods are the truth.
const fdState = new WeakMap();
function fdEntries(fd) {
  let entries = fdState.get(fd);
  if (!entries) {
    entries = [];
    fdState.set(fd, entries);
  }
  return entries;
}
function fdValue(value, filename) {
  if (isObj(value) && blobState.has(value)) {
    const isFile = fileState.has(value);
    if (filename !== undefined || !isFile) {
      const name = filename !== undefined ? String(filename)
        : (isFile ? fileState.get(value).name : 'blob');
      return new FileImpl([value], name, {
        type: blobState.get(value).type,
        lastModified: isFile ? fileState.get(value).lastModified : Date.now()
      });
    }
    return value;
  }
  return String(value);
}
function fdIterator(entries, kind) {
  const snapshot = entries.slice();
  let index = 0;
  const iterator = {
    next: function () {
      if (index >= snapshot.length) return { value: undefined, done: true };
      const entry = snapshot[index++];
      if (kind === 'keys') return { value: entry.name, done: false };
      if (kind === 'values') return { value: entry.value, done: false };
      return { value: [entry.name, entry.value], done: false };
    }
  };
  def(iterator, Symbol.iterator, function () { return this; });
  return wrapIterator(iterator);
}
const fdProto = FormData.prototype;
def(fdProto, 'append', function (name, value, filename) {
  fdEntries(this).push({ name: String(name), value: fdValue(value, filename) });
});
def(fdProto, 'set', function (name, value, filename) {
  const entries = fdEntries(this);
  const key = String(name);
  const entry = { name: key, value: fdValue(value, filename) };
  let replaced = false;
  for (let i = entries.length - 1; i >= 0; i--) {
    if (entries[i].name === key) {
      if (replaced) entries.splice(i, 1);
      else { entries[i] = entry; replaced = true; }
    }
  }
  if (!replaced) entries.push(entry);
});
def(fdProto, 'get', function (name) {
  const key = String(name);
  for (const entry of fdEntries(this)) {
    if (entry.name === key) return entry.value;
  }
  return null;
});
def(fdProto, 'getAll', function (name) {
  const key = String(name);
  const out = [];
  for (const entry of fdEntries(this)) {
    if (entry.name === key) out.push(entry.value);
  }
  return out;
});
def(fdProto, 'has', function (name) {
  const key = String(name);
  for (const entry of fdEntries(this)) {
    if (entry.name === key) return true;
  }
  return false;
});
def(fdProto, 'delete', function (name) {
  const entries = fdEntries(this);
  const key = String(name);
  for (let i = entries.length - 1; i >= 0; i--) {
    if (entries[i].name === key) entries.splice(i, 1);
  }
});
def(fdProto, 'entries', function () { return fdIterator(fdEntries(this), 'entries'); });
def(fdProto, 'keys', function () { return fdIterator(fdEntries(this), 'keys'); });
def(fdProto, 'values', function () { return fdIterator(fdEntries(this), 'values'); });
def(fdProto, Symbol.iterator, function () {
  return fdIterator(fdEntries(this), 'entries');
});
def(fdProto, 'forEach', function (callback, thisArg) {
  if (typeof callback !== 'function') throw new TypeError('callback is not a function');
  for (const entry of fdEntries(this).slice()) {
    callback.call(thisArg, entry.value, entry.name, this);
  }
});

function escapeDisposition(value) {
  return String(value).replace(/"/g, '%22')
    .replace(/\r/g, '%0D').replace(/\n/g, '%0A');
}
function encodeMultipart(fd) {
  const random = new Uint8Array(12);
  try { crypto.getRandomValues(random); }
  catch (e) {
    for (let i = 0; i < random.length; i++) {
      random[i] = Math.floor(Math.random() * 256);
    }
  }
  let suffix = '';
  for (const b of random) suffix += ('0' + b.toString(16)).slice(-2);
  const boundary = '----RexxmasFormBoundary' + suffix;
  const chunks = [];
  for (const entry of fdEntries(fd)) {
    let head = '--' + boundary +
      '\r\nContent-Disposition: form-data; name="' +
      escapeDisposition(entry.name) + '"';
    if (isObj(entry.value) && blobState.has(entry.value)) {
      const name = fileState.has(entry.value)
        ? fileState.get(entry.value).name : 'blob';
      const type = blobState.get(entry.value).type || 'application/octet-stream';
      head += '; filename="' + escapeDisposition(name) +
        '"\r\nContent-Type: ' + type;
    }
    head += '\r\n\r\n';
    chunks.push(encodeText(head));
    if (isObj(entry.value) && blobState.has(entry.value)) {
      chunks.push(blobState.get(entry.value).bytes.slice());
    } else {
      chunks.push(encodeText(entry.value));
    }
    chunks.push(encodeText('\r\n'));
  }
  chunks.push(encodeText('--' + boundary + '--\r\n'));
  return {
    body: bytesToByteString(concatBytes(chunks)),
    contentType: 'multipart/form-data; boundary=' + boundary
  };
}

// ---- Response/Request body streams + fetch body encoding ----
// The native body state is hidden, so: keep the original
// constructors' prototype (instanceof is preserved for both
// user-made and fetch-made instances), wrap the constructors to
// record body presence and to encode FormData/Blob/stream bodies
// before native code stringifies them, patch a body getter that
// streams a clone's bytes, and patch the readers so reading the
// stream (or a recorded stream body) disturbs the body.
const OrigRequest = Request;
const OrigResponse = Response;
const origFetch = fetch;
const bodyRecord = new WeakMap();

function transformCtorBody(body, init) {
  // Returns null when native handling is already correct.
  if (body instanceof FormData) {
    const encoded = encodeMultipart(body);
    const headers = new Headers(init && init.headers);
    headers.set('content-type', encoded.contentType);
    const newInit = Object.assign({}, init,
      { body: encoded.body, headers: headers });
    return { init: newInit, record: { hasBody: true, stream: null, disturbed: false } };
  }
  if (isObj(body) && blobState.has(body)) {
    const headers = new Headers(init && init.headers);
    const type = blobState.get(body).type;
    if (type && !headers.has('content-type')) headers.set('content-type', type);
    const newInit = Object.assign({}, init, {
      body: bytesToByteString(blobState.get(body).bytes.slice()),
      headers: headers
    });
    return { init: newInit, record: { hasBody: true, stream: null, disturbed: false } };
  }
  if (body instanceof ReadableStreamImpl) {
    const newInit = Object.assign({}, init);
    delete newInit.body;
    return { init: newInit, record: { hasBody: true, stream: body, disturbed: false } };
  }
  return null;
}

function RequestWrapper(input, init) {
  if (this === undefined || this === globalThis) {
    throw new TypeError(
      "Failed to construct 'Request': Please use the 'new' operator");
  }
  let args = [input, init];
  let record = { hasBody: false, stream: null, disturbed: false };
  const hasInitBody = init && init.body !== undefined && init.body !== null;
  if (hasInitBody) {
    const method = String(init.method ||
      (input instanceof OrigRequest ? input.method : 'GET')).toUpperCase();
    if (method === 'GET' || method === 'HEAD') {
      throw new TypeError('Request with GET/HEAD method cannot have body');
    }
    const transformed = transformCtorBody(init.body, init);
    if (transformed) {
      args = [input, transformed.init];
      record = transformed.record;
    } else {
      record.hasBody = true;
    }
  } else if (input instanceof OrigRequest) {
    const existing = bodyRecord.get(input);
    if (existing) {
      if (existing.disturbed || input.bodyUsed) {
        throw new TypeError('Cannot construct a Request with a disturbed body');
      }
      record = {
        hasBody: existing.hasBody, stream: existing.stream, disturbed: false
      };
      if (existing.stream) existing.disturbed = true;
    } else {
      record.hasBody = true;
    }
  }
  const obj = Reflect.construct(OrigRequest, args);
  bodyRecord.set(obj, record);
  return obj;
}
RequestWrapper.prototype = OrigRequest.prototype;
Object.setPrototypeOf(RequestWrapper, OrigRequest);
def(OrigRequest.prototype, 'constructor', RequestWrapper);

function ResponseWrapper(body, init) {
  if (this === undefined || this === globalThis) {
    throw new TypeError(
      "Failed to construct 'Response': Please use the 'new' operator");
  }
  let args = [body, init];
  let record = { hasBody: false, stream: null, disturbed: false };
  if (body !== undefined && body !== null) {
    const status = init && init.status !== undefined ? Number(init.status) : 200;
    if (status === 204 || status === 205 || status === 304) {
      throw new TypeError('Response with null body status cannot have body');
    }
    const transformed = transformCtorBody(body, init || {});
    if (transformed) {
      // transformCtorBody puts the body into init; Response takes
      // the body as its first argument instead.
      const newInit = Object.assign({}, transformed.init);
      const newBody = newInit.body;
      delete newInit.body;
      args = [newBody, newInit];
      record = transformed.record;
      if (record.stream) args = [null, newInit];
    } else {
      record.hasBody = true;
    }
  }
  const obj = Reflect.construct(OrigResponse, args);
  bodyRecord.set(obj, record);
  return obj;
}
ResponseWrapper.prototype = OrigResponse.prototype;
Object.setPrototypeOf(ResponseWrapper, OrigResponse);
def(OrigResponse.prototype, 'constructor', ResponseWrapper);
def(ResponseWrapper, 'json', function (data, init) {
  const response = OrigResponse.json(data, init);
  bodyRecord.set(response, { hasBody: true, stream: null, disturbed: false });
  return response;
});
def(ResponseWrapper, 'error', function () {
  const response = OrigResponse.error();
  bodyRecord.set(response, { hasBody: false, stream: null, disturbed: false });
  return response;
});
def(ResponseWrapper, 'redirect', function (url, status) {
  const response = OrigResponse.redirect(url, status);
  bodyRecord.set(response, { hasBody: false, stream: null, disturbed: false });
  return response;
});

function patchBodyPrototype(proto) {
  const origText = proto.text;
  const origJson = proto.json;
  const origArrayBuffer = proto.arrayBuffer;
  const origClone = proto.clone;
  const bodyUsedDescriptor = Object.getOwnPropertyDescriptor(proto, 'bodyUsed');
  const origBodyUsed = bodyUsedDescriptor && bodyUsedDescriptor.get;
  defGet(proto, 'body', function () {
    let record = bodyRecord.get(this);
    if (record && !record.hasBody && !record.stream) return null;
    if (!record) {
      record = { hasBody: true, stream: null, disturbed: false };
      bodyRecord.set(this, record);
    }
    if (record.bodyStream) return record.bodyStream;
    let stream;
    if (record.stream) {
      stream = record.stream;
      record.disturbed = true;
    } else {
      const self = this;
      let pulled = false;
      stream = new ReadableStreamImpl({
        pull: function (controller) {
          if (pulled) return undefined;
          pulled = true;
          const alreadyUsed = origBodyUsed ? origBodyUsed.call(self) : false;
          record.disturbed = true;
          if (alreadyUsed) {
            controller.error(new TypeError('Body has already been used'));
            return undefined;
          }
          let clone;
          try { clone = origClone.call(self); }
          catch (e) { controller.error(e); return undefined; }
          return origArrayBuffer.call(clone).then(function (buffer) {
            const bytes = new Uint8Array(buffer);
            if (bytes.length > 0) controller.enqueue(bytes);
            controller.close();
          }, function (e) { controller.error(e); });
        }
      });
    }
    record.bodyStream = stream;
    return stream;
  });
  if (origBodyUsed) {
    defGet(proto, 'bodyUsed', function () {
      const record = bodyRecord.get(this);
      if (record && record.disturbed) return true;
      return origBodyUsed.call(this);
    });
  }
  function makeReader(kind, orig) {
    return function () {
      const record = bodyRecord.get(this);
      if (record && record.disturbed) {
        return Promise.reject(new TypeError('Body has already been used'));
      }
      if (record && record.stream) {
        record.disturbed = true;
        const self = this;
        return readAllBytes(record.stream).then(function (bytes) {
          if (kind === 'text') return decodeBytes(bytes);
          if (kind === 'json') return JSON.parse(decodeBytes(bytes));
          if (kind === 'arrayBuffer') return bytes.slice().buffer;
          return new BlobImpl([bytes],
            { type: self.headers.get('content-type') || '' });
        });
      }
      if (record) record.disturbed = true;
      if (kind === 'blob') {
        const self = this;
        return origArrayBuffer.call(this).then(function (buffer) {
          return new BlobImpl([buffer],
            { type: self.headers.get('content-type') || '' });
        });
      }
      return orig.call(this);
    };
  }
  def(proto, 'text', makeReader('text', origText));
  def(proto, 'json', makeReader('json', origJson));
  def(proto, 'arrayBuffer', makeReader('arrayBuffer', origArrayBuffer));
  def(proto, 'blob', makeReader('blob', null));
  def(proto, 'clone', function () {
    const record = bodyRecord.get(this);
    if (record && record.disturbed) {
      throw new TypeError('Cannot clone a disturbed body');
    }
    const copy = origClone.call(this);
    if (record) {
      let stream = null;
      if (record.stream) {
        const branches = record.stream.tee();
        record.stream = branches[0];
        record.bodyStream = null;
        stream = branches[1];
      }
      bodyRecord.set(copy, {
        hasBody: record.hasBody, stream: stream, disturbed: false
      });
    }
    return copy;
  });
}
patchBodyPrototype(OrigRequest.prototype);
patchBodyPrototype(OrigResponse.prototype);
Request = RequestWrapper;
Response = ResponseWrapper;

function fetchWrapper(input, init) {
  return (async function () {
    let options = init;
    const body = init ? init.body : undefined;
    if (body instanceof FormData) {
      const encoded = encodeMultipart(body);
      const headers = new Headers(init.headers);
      headers.set('content-type', encoded.contentType);
      options = Object.assign({}, init,
        { body: encoded.body, headers: headers });
    } else if (isObj(body) && blobState.has(body)) {
      const headers = new Headers(init.headers);
      const type = blobState.get(body).type;
      if (type && !headers.has('content-type')) headers.set('content-type', type);
      options = Object.assign({}, init, {
        body: bytesToByteString(blobState.get(body).bytes.slice()),
        headers: headers
      });
    } else if (body instanceof ReadableStreamImpl) {
      const bytes = await readAllBytes(body);
      options = Object.assign({}, init, { body: bytesToByteString(bytes) });
    } else if (input instanceof OrigRequest &&
               !(init && init.body !== undefined)) {
      const record = bodyRecord.get(input);
      if (record && record.stream && !record.disturbed) {
        const bytes = await readAllBytes(record.stream);
        record.disturbed = true;
        options = Object.assign({}, init, { body: bytesToByteString(bytes) });
      }
    }
    const response = await origFetch(input, options);
    if (isObj(response) && !bodyRecord.has(response)) {
      bodyRecord.set(response,
        { hasBody: true, stream: null, disturbed: false });
    }
    return response;
  })();
}
def(fetchWrapper, 'name', 'fetch');
fetch = fetchWrapper;

// ---- MessageChannel / MessagePort / BroadcastChannel ----
function cloneData(value, seen) {
  if (value === null || typeof value !== 'object') {
    if (typeof value === 'function' || typeof value === 'symbol') {
      throw new DOMException('Value could not be cloned', 'DataCloneError');
    }
    return value;
  }
  if (!seen) seen = new WeakMap();
  if (seen.has(value)) return seen.get(value);
  if (blobState.has(value)) {
    const s = blobState.get(value);
    let copy;
    if (fileState.has(value)) {
      const f = fileState.get(value);
      copy = new FileImpl([s.bytes.slice()], f.name,
        { type: s.type, lastModified: f.lastModified });
    } else {
      copy = new BlobImpl([s.bytes.slice()], { type: s.type });
    }
    seen.set(value, copy);
    return copy;
  }
  if (value instanceof Date) return new Date(value.getTime());
  if (value instanceof ArrayBuffer) return value.slice(0);
  if (value instanceof Uint8Array) return value.slice();
  if (Array.isArray(value)) {
    const copy = [];
    seen.set(value, copy);
    for (const item of value) copy.push(cloneData(item, seen));
    return copy;
  }
  if (value instanceof Map) {
    const copy = new Map();
    seen.set(value, copy);
    value.forEach(function (v, k) {
      copy.set(cloneData(k, seen), cloneData(v, seen));
    });
    return copy;
  }
  if (value instanceof Set) {
    const copy = new Set();
    seen.set(value, copy);
    value.forEach(function (v) { copy.add(cloneData(v, seen)); });
    return copy;
  }
  const proto = Object.getPrototypeOf(value);
  if (proto === Object.prototype || proto === null) {
    const copy = {};
    seen.set(value, copy);
    for (const key of Object.keys(value)) {
      copy[key] = cloneData(value[key], seen);
    }
    return copy;
  }
  return structuredClone(value);
}

class MessageEventImpl extends Event {
  constructor(type, init) {
    super(type, init);
    const opts = init || {};
    Object.defineProperties(this, {
      data: { value: opts.data !== undefined ? opts.data : null, enumerable: true },
      origin: { value: opts.origin ? String(opts.origin) : '', enumerable: true },
      lastEventId: {
        value: opts.lastEventId ? String(opts.lastEventId) : '', enumerable: true
      },
      source: { value: opts.source || null, enumerable: true },
      ports: { value: opts.ports ? opts.ports.slice() : [], enumerable: true }
    });
  }
}
tag(MessageEventImpl, 'MessageEvent');
MessageEvent = MessageEventImpl;

const portState = new WeakMap();
class MessagePortImpl extends EventTarget {
  constructor() {
    super();
    portState.set(this, {
      other: null, started: false, closed: false, queue: [],
      onmessage: null, onmessageerror: null
    });
  }
  get onmessage() {
    const s = portState.get(this);
    return s ? s.onmessage : null;
  }
  set onmessage(handler) {
    const s = portState.get(this);
    if (!s) return;
    if (s.onmessage) this.removeEventListener('message', s.onmessage);
    s.onmessage = typeof handler === 'function' ? handler : null;
    if (s.onmessage) {
      this.addEventListener('message', s.onmessage);
      this.start();
    }
  }
  get onmessageerror() {
    const s = portState.get(this);
    return s ? s.onmessageerror : null;
  }
  set onmessageerror(handler) {
    const s = portState.get(this);
    if (!s) return;
    if (s.onmessageerror) this.removeEventListener('messageerror', s.onmessageerror);
    s.onmessageerror = typeof handler === 'function' ? handler : null;
    if (s.onmessageerror) this.addEventListener('messageerror', s.onmessageerror);
  }
  postMessage(data) {
    const s = portState.get(this);
    if (!s || s.closed || !s.other) return;
    const cloned = cloneData(data);
    const other = s.other;
    const otherState = portState.get(other);
    if (!otherState || otherState.closed) return;
    const deliver = function () {
      if (otherState.closed) return;
      try {
        other.dispatchEvent(new MessageEventImpl('message', { data: cloned }));
      } catch (e) {
        // Listener errors are reported, not thrown to the sender.
      }
    };
    if (otherState.started) queueMicrotask(deliver);
    else otherState.queue.push(deliver);
  }
  start() {
    const s = portState.get(this);
    if (!s || s.started || s.closed) return;
    s.started = true;
    const queued = s.queue;
    s.queue = [];
    for (const deliver of queued) queueMicrotask(deliver);
  }
  close() {
    const s = portState.get(this);
    if (!s) return;
    s.closed = true;
    s.queue = [];
    s.other = null;
  }
}
tag(MessagePortImpl, 'MessagePort');
MessagePort = MessagePortImpl;

class MessageChannelImpl {
  constructor() {
    const port1 = new MessagePortImpl();
    const port2 = new MessagePortImpl();
    portState.get(port1).other = port2;
    portState.get(port2).other = port1;
    Object.defineProperties(this, {
      port1: { value: port1, enumerable: true },
      port2: { value: port2, enumerable: true }
    });
  }
}
tag(MessageChannelImpl, 'MessageChannel');
MessageChannel = MessageChannelImpl;

const broadcastRegistry = new Map();
const broadcastState = new WeakMap();
class BroadcastChannelImpl extends EventTarget {
  constructor(name) {
    super();
    const channelName = String(name);
    broadcastState.set(this, {
      name: channelName, closed: false, onmessage: null, onmessageerror: null
    });
    if (!broadcastRegistry.has(channelName)) {
      broadcastRegistry.set(channelName, new Set());
    }
    broadcastRegistry.get(channelName).add(this);
  }
  get name() {
    const s = broadcastState.get(this);
    if (!s) throw illegal('BroadcastChannel.name');
    return s.name;
  }
  get onmessage() {
    const s = broadcastState.get(this);
    return s ? s.onmessage : null;
  }
  set onmessage(handler) {
    const s = broadcastState.get(this);
    if (!s) return;
    if (s.onmessage) this.removeEventListener('message', s.onmessage);
    s.onmessage = typeof handler === 'function' ? handler : null;
    if (s.onmessage) this.addEventListener('message', s.onmessage);
  }
  get onmessageerror() {
    const s = broadcastState.get(this);
    return s ? s.onmessageerror : null;
  }
  set onmessageerror(handler) {
    const s = broadcastState.get(this);
    if (!s) return;
    if (s.onmessageerror) this.removeEventListener('messageerror', s.onmessageerror);
    s.onmessageerror = typeof handler === 'function' ? handler : null;
    if (s.onmessageerror) this.addEventListener('messageerror', s.onmessageerror);
  }
  postMessage(data) {
    const s = broadcastState.get(this);
    if (!s) throw illegal('BroadcastChannel.postMessage');
    if (s.closed) {
      throw new DOMException('BroadcastChannel is closed', 'InvalidStateError');
    }
    const peers = broadcastRegistry.get(s.name);
    if (!peers) return;
    const self = this;
    peers.forEach(function (peer) {
      if (peer === self) return;
      const peerState = broadcastState.get(peer);
      if (!peerState || peerState.closed) return;
      const cloned = cloneData(data);
      queueMicrotask(function () {
        if (peerState.closed) return;
        try {
          peer.dispatchEvent(new MessageEventImpl('message', { data: cloned }));
        } catch (e) {
          // Reported, not thrown to the sender.
        }
      });
    });
  }
  close() {
    const s = broadcastState.get(this);
    if (!s || s.closed) return;
    s.closed = true;
    const peers = broadcastRegistry.get(s.name);
    if (peers) peers.delete(this);
  }
}
tag(BroadcastChannelImpl, 'BroadcastChannel');
BroadcastChannel = BroadcastChannelImpl;

// ---- Intl extras (en-GB / en-US; other locales fall back to en-GB,
// matching the native NumberFormat/DateTimeFormat behaviour) ----
function pickLocale(locales) {
  let first;
  if (typeof locales === 'string') first = locales;
  else if (locales && typeof locales[Symbol.iterator] === 'function') {
    const it = getIterator(locales);
    const step = it.next();
    if (!step.done) first = step.value;
  } else if (locales !== undefined && locales !== null) {
    first = String(locales);
  }
  if (!first) return 'en-GB';
  const lower = String(first).toLowerCase().replace(/_/g, '-');
  if (lower === 'en-us' || lower.indexOf('en-us-') === 0) return 'en-US';
  if (lower === 'en' || lower.indexOf('en-') === 0) return 'en-GB';
  return 'en-GB';
}
function supportedLocalesImpl(locales) {
  const out = [];
  if (locales === undefined || locales === null) return out;
  const list = typeof locales === 'string' ? [locales] : locales;
  const it = getIterator(list);
  let step;
  while (!(step = it.next()).done) {
    const lower = String(step.value).toLowerCase();
    if (lower === 'en' || lower.indexOf('en-') === 0) {
      out.push(pickLocale(step.value));
    }
  }
  return out;
}
function intlOptions(options) {
  return options && typeof options === 'object' ? options : {};
}

class CollatorImpl {
  constructor(locales, options) {
    const opts = intlOptions(options);
    this._locale = pickLocale(locales);
    this._usage = opts.usage === 'search' ? 'search' : 'sort';
    this._sensitivity = ['base', 'accent', 'case', 'variant'].indexOf(opts.sensitivity) >= 0
      ? opts.sensitivity : 'variant';
    this._ignorePunctuation = !!opts.ignorePunctuation;
    this._numeric = !!opts.numeric;
    this._caseFirst = ['upper', 'lower', 'false'].indexOf(opts.caseFirst) >= 0
      ? opts.caseFirst : 'false';
    const self = this;
    this._compare = function (a, b) { return self._compareStrings(a, b); };
  }
  get compare() { return this._compare; }
  _prepare(s) {
    let out = String(s);
    if (this._ignorePunctuation) out = out.replace(/[^A-Za-z0-9 ]/g, '');
    return out;
  }
  _compareStrings(a, b) {
    const left = this._prepare(a);
    const right = this._prepare(b);
    if (this._numeric) {
      const byNumber = compareNumericStrings(left, right, this._sensitivity);
      if (byNumber !== 0) return byNumber;
    } else {
      const fold = this._sensitivity === 'base' || this._sensitivity === 'accent';
      const l = fold ? left.toLowerCase() : left;
      const r = fold ? right.toLowerCase() : right;
      if (l < r) return -1;
      if (l > r) return 1;
      if (!fold) {
        const ll = left.toLowerCase(), rr = right.toLowerCase();
        if (ll < rr) return -1;
        if (ll > rr) return 1;
      }
    }
    if (this._sensitivity === 'base' || this._sensitivity === 'accent') return 0;
    // Case tie-break: lowercase sorts before uppercase in en,
    // unless caseFirst says otherwise.
    const len = Math.min(left.length, right.length);
    for (let i = 0; i < len; i++) {
      const lc = left[i], rc = right[i];
      if (lc === rc) continue;
      if (lc.toLowerCase() === rc.toLowerCase()) {
        const leftIsLower = lc === lc.toLowerCase();
        if (this._caseFirst === 'upper') return leftIsLower ? 1 : -1;
        return leftIsLower ? -1 : 1;
      }
    }
    return 0;
  }
  resolvedOptions() {
    return {
      locale: this._locale, usage: this._usage,
      sensitivity: this._sensitivity,
      ignorePunctuation: this._ignorePunctuation,
      collation: 'default', numeric: this._numeric,
      caseFirst: this._caseFirst
    };
  }
  static supportedLocalesOf(locales) { return supportedLocalesImpl(locales); }
}
function compareNumericStrings(left, right, sensitivity) {
  const fold = sensitivity === 'base' || sensitivity === 'accent';
  const lParts = left.split(/([0-9]+)/);
  const rParts = right.split(/([0-9]+)/);
  const len = Math.max(lParts.length, rParts.length);
  for (let i = 0; i < len; i++) {
    const l = lParts[i] || '';
    const r = rParts[i] || '';
    if (l === r) continue;
    const lNum = /^[0-9]+$/.test(l);
    const rNum = /^[0-9]+$/.test(r);
    if (lNum && rNum) {
      const ln = Number(l), rn = Number(r);
      if (ln !== rn) return ln < rn ? -1 : 1;
      continue;
    }
    const lf = fold ? l.toLowerCase() : l;
    const rf = fold ? r.toLowerCase() : r;
    if (lf < rf) return -1;
    if (lf > rf) return 1;
  }
  return 0;
}
tag(CollatorImpl, 'Intl.Collator');

class PluralRulesImpl {
  constructor(locales, options) {
    const opts = intlOptions(options);
    this._locale = pickLocale(locales);
    this._type = opts.type === 'ordinal' ? 'ordinal' : 'cardinal';
    this._minimumIntegerDigits = opts.minimumIntegerDigits || 1;
    this._minimumFractionDigits = opts.minimumFractionDigits || 0;
    this._maximumFractionDigits = opts.maximumFractionDigits !== undefined
      ? opts.maximumFractionDigits : 3;
  }
  select(value) {
    const n = Number(value);
    if (this._type === 'ordinal') {
      const abs = Math.abs(n);
      if (!Number.isInteger(abs)) return 'other';
      const mod10 = abs % 10;
      const mod100 = abs % 100;
      if (mod10 === 1 && mod100 !== 11) return 'one';
      if (mod10 === 2 && mod100 !== 12) return 'two';
      if (mod10 === 3 && mod100 !== 13) return 'few';
      return 'other';
    }
    return n === 1 ? 'one' : 'other';
  }
  selectRange(start, end) {
    // en range rules collapse to the end value's category for the
    // cardinal cases that matter here; documented as lite.
    return this.select(end);
  }
  resolvedOptions() {
    return {
      locale: this._locale, type: this._type,
      minimumIntegerDigits: this._minimumIntegerDigits,
      minimumFractionDigits: this._minimumFractionDigits,
      maximumFractionDigits: this._maximumFractionDigits,
      pluralCategories: this._type === 'ordinal'
        ? ['few', 'one', 'other', 'two'] : ['one', 'other']
    };
  }
  static supportedLocalesOf(locales) { return supportedLocalesImpl(locales); }
}
tag(PluralRulesImpl, 'Intl.PluralRules');

const rtfUnits = {
  second: ['second', 'seconds', 'sec', 'sec.'],
  minute: ['minute', 'minutes', 'min', 'min.'],
  hour: ['hour', 'hours', 'hr', 'hr.'],
  day: ['day', 'days', 'day', 'd'],
  week: ['week', 'weeks', 'wk', 'wk.'],
  month: ['month', 'months', 'mo', 'mo.'],
  quarter: ['quarter', 'quarters', 'qtr', 'qtr.'],
  year: ['year', 'years', 'yr', 'yr.']
};
class RelativeTimeFormatImpl {
  constructor(locales, options) {
    const opts = intlOptions(options);
    this._locale = pickLocale(locales);
    this._style = ['long', 'short', 'narrow'].indexOf(opts.style) >= 0
      ? opts.style : 'long';
    this._numeric = opts.numeric === 'auto' ? 'auto' : 'always';
    this._numberingSystem = 'latn';
    const self = this;
    this._format = function (value, unit) { return self.format(value, unit); };
  }
  _normalizeUnit(unit) {
    let u = String(unit);
    if (u.length > 1 && u[u.length - 1] === 's') u = u.slice(0, u.length - 1);
    if (!rtfUnits[u]) throw new RangeError('Invalid unit: ' + unit);
    return u;
  }
  _autoPhrase(value, unit) {
    if (this._numeric !== 'auto') return null;
    const specials = {
      day: { '-1': 'yesterday', '0': 'today', '1': 'tomorrow' },
      week: { '-1': 'last week', '0': 'this week', '1': 'next week' },
      month: { '-1': 'last month', '0': 'this month', '1': 'next month' },
      year: { '-1': 'last year', '0': 'this year', '1': 'next year' },
      quarter: { '-1': 'last quarter', '0': 'this quarter', '1': 'next quarter' },
      hour: { '0': 'this hour' },
      minute: { '0': 'this minute' },
      second: { '0': 'now' }
    };
    const table = specials[unit];
    if (table && Object.prototype.hasOwnProperty.call(table, String(value))) {
      return table[String(value)];
    }
    return null;
  }
  format(value, unit) {
    const parts = this.formatToParts(value, unit);
    let out = '';
    for (const part of parts) out += part.value;
    return out;
  }
  formatToParts(value, unit) {
    const u = this._normalizeUnit(unit);
    const n = Number(value);
    if (Number.isNaN(n)) throw new RangeError('Invalid value: ' + value);
    const auto = this._autoPhrase(n, u);
    if (auto !== null) return [{ type: 'literal', value: auto }];
    const abs = Math.abs(n);
    const names = rtfUnits[u];
    let unitName;
    if (this._style === 'narrow') unitName = names[3];
    else if (this._style === 'short') unitName = abs === 1 ? names[2] : names[2] + 's';
    else unitName = abs === 1 ? names[0] : names[1];
    if (this._style === 'short' && (u === 'day' || u === 'week' ||
        u === 'month' || u === 'quarter' || u === 'year')) {
      unitName = abs === 1 ? names[0] : names[1];
    }
    const numberText = new Intl.NumberFormat(this._locale).format(abs);
    const integerPart = { type: 'integer', value: numberText, unit: u };
    if (n < 0) {
      return [integerPart,
        { type: 'literal', value: ' ' + unitName + ' ago' }];
    }
    return [{ type: 'literal', value: 'in ' }, integerPart,
      { type: 'literal', value: ' ' + unitName }];
  }
  resolvedOptions() {
    return {
      locale: this._locale, style: this._style, numeric: this._numeric,
      numberingSystem: this._numberingSystem
    };
  }
  static supportedLocalesOf(locales) { return supportedLocalesImpl(locales); }
}
tag(RelativeTimeFormatImpl, 'Intl.RelativeTimeFormat');

class ListFormatImpl {
  constructor(locales, options) {
    const opts = intlOptions(options);
    this._locale = pickLocale(locales);
    this._type = ['conjunction', 'disjunction', 'unit'].indexOf(opts.type) >= 0
      ? opts.type : 'conjunction';
    this._style = ['long', 'short', 'narrow'].indexOf(opts.style) >= 0
      ? opts.style : 'long';
    const self = this;
    this._format = function (list) { return self.format(list); };
  }
  format(list) {
    const parts = this.formatToParts(list);
    let out = '';
    for (const part of parts) out += part.value;
    return out;
  }
  formatToParts(list) {
    const items = [];
    const it = getIterator(list);
    let step;
    while (!(step = it.next()).done) items.push(String(step.value));
    if (items.length === 0) return [];
    if (items.length === 1) return [{ type: 'element', value: items[0] }];
    let conjunction = 'and';
    if (this._type === 'disjunction') conjunction = 'or';
    if (this._type === 'unit') conjunction = null;
    if (this._style === 'narrow') conjunction = null;
    if (this._style === 'short' && this._type === 'conjunction') conjunction = '&';
    const parts = [];
    for (let i = 0; i < items.length; i++) {
      if (i > 0) {
        let separator;
        if (i === items.length - 1 && conjunction !== null) {
          separator = items.length === 2
            ? ' ' + conjunction + ' '
            : ', ' + conjunction + ' ';
        } else {
          separator = ', ';
        }
        parts.push({ type: 'literal', value: separator });
      }
      parts.push({ type: 'element', value: items[i] });
    }
    return parts;
  }
  resolvedOptions() {
    return { locale: this._locale, type: this._type, style: this._style };
  }
  static supportedLocalesOf(locales) { return supportedLocalesImpl(locales); }
}
tag(ListFormatImpl, 'Intl.ListFormat');

const displayNameTables = {
  language: {
    en: 'English', 'en-GB': 'British English', 'en-US': 'American English',
    fr: 'French', de: 'German', es: 'Spanish', it: 'Italian',
    pt: 'Portuguese', 'pt-BR': 'Brazilian Portuguese', nl: 'Dutch',
    ja: 'Japanese', zh: 'Chinese', 'zh-CN': 'Simplified Chinese',
    'zh-TW': 'Traditional Chinese', ar: 'Arabic', ru: 'Russian',
    hi: 'Hindi', ga: 'Irish', cy: 'Welsh', gd: 'Scottish Gaelic',
    ko: 'Korean', pl: 'Polish', sv: 'Swedish', da: 'Danish',
    no: 'Norwegian', fi: 'Finnish', el: 'Greek', he: 'Hebrew',
    tr: 'Turkish', uk: 'Ukrainian', cs: 'Czech', hu: 'Hungarian'
  },
  region: {
    GB: 'United Kingdom', US: 'United States', FR: 'France',
    DE: 'Germany', IE: 'Ireland', ES: 'Spain', IT: 'Italy',
    NL: 'Netherlands', JP: 'Japan', CN: 'China', AU: 'Australia',
    NZ: 'New Zealand', CA: 'Canada', IN: 'India', BR: 'Brazil',
    PT: 'Portugal', CH: 'Switzerland', AT: 'Austria', BE: 'Belgium',
    SE: 'Sweden', DK: 'Denmark', NO: 'Norway', FI: 'Finland',
    PL: 'Poland', RU: 'Russia', UA: 'Ukraine', GR: 'Greece',
    TR: 'Turkey', KR: 'South Korea', MX: 'Mexico', ZA: 'South Africa'
  },
  script: {
    Latn: 'Latin', Cyrl: 'Cyrillic', Arab: 'Arabic', Hans: 'Simplified',
    Hant: 'Traditional', Grek: 'Greek', Hebr: 'Hebrew',
    Deva: 'Devanagari', Jpan: 'Japanese', Kore: 'Korean',
    Armn: 'Armenian', Geor: 'Georgian', Thai: 'Thai'
  },
  currency: {
    GBP: 'British Pound', USD: 'US Dollar', EUR: 'Euro',
    JPY: 'Japanese Yen', AUD: 'Australian Dollar',
    CAD: 'Canadian Dollar', CHF: 'Swiss Franc', CNY: 'Chinese Yuan',
    INR: 'Indian Rupee', NZD: 'New Zealand Dollar',
    SEK: 'Swedish Krona', NOK: 'Norwegian Krone', DKK: 'Danish Krone',
    PLN: 'Polish Zloty', BRL: 'Brazilian Real', ZAR: 'South African Rand',
    KRW: 'South Korean Won', MXN: 'Mexican Peso', TRY: 'Turkish Lira',
    RUB: 'Russian Ruble', HKD: 'Hong Kong Dollar',
    SGD: 'Singapore Dollar'
  },
  calendar: {
    gregory: 'Gregorian Calendar', buddhist: 'Buddhist Calendar',
    chinese: 'Chinese Calendar', coptic: 'Coptic Calendar',
    hebrew: 'Hebrew Calendar', islamic: 'Islamic Calendar',
    japanese: 'Japanese Calendar', persian: 'Persian Calendar'
  },
  dateTimeField: {
    era: 'era', year: 'year', quarter: 'quarter', month: 'month',
    weekOfYear: 'week', weekday: 'day of the week', day: 'day',
    dayPeriod: 'AM/PM', hour: 'hour', minute: 'minute',
    second: 'second', timeZoneName: 'time zone'
  }
};
class DisplayNamesImpl {
  constructor(locales, options) {
    const opts = intlOptions(options);
    if (opts.type === undefined) {
      throw new TypeError('DisplayNames requires a type option');
    }
    const types = ['language', 'region', 'script', 'currency',
      'calendar', 'dateTimeField'];
    if (types.indexOf(opts.type) < 0) {
      throw new RangeError('Invalid DisplayNames type: ' + opts.type);
    }
    this._locale = pickLocale(locales);
    this._type = opts.type;
    this._style = ['long', 'short', 'narrow'].indexOf(opts.style) >= 0
      ? opts.style : 'long';
    this._fallback = opts.fallback === 'none' ? 'none' : 'code';
    this._languageDisplay = opts.languageDisplay === 'standard'
      ? 'standard' : 'dialect';
  }
  of(code) {
    if (typeof code !== 'string') throw new TypeError('code must be a string');
    const table = displayNameTables[this._type] || {};
    let key = code;
    if (this._type === 'region' || this._type === 'currency') {
      key = code.toUpperCase();
    } else if (this._type === 'script') {
      key = code.length > 0
        ? code[0].toUpperCase() + code.slice(1).toLowerCase() : code;
    } else if (this._type === 'language') {
      const pieces = code.split('-');
      pieces[0] = pieces[0].toLowerCase();
      for (let i = 1; i < pieces.length; i++) {
        if (pieces[i].length === 2) pieces[i] = pieces[i].toUpperCase();
        else if (pieces[i].length === 4) {
          pieces[i] = pieces[i][0].toUpperCase() +
            pieces[i].slice(1).toLowerCase();
        }
      }
      key = pieces.join('-');
    }
    if (Object.prototype.hasOwnProperty.call(table, key)) return table[key];
    if (this._type === 'language' && key.indexOf('-') > 0) {
      const base = key.split('-')[0];
      if (Object.prototype.hasOwnProperty.call(table, base)) return table[base];
    }
    return this._fallback === 'none' ? undefined : code;
  }
  resolvedOptions() {
    const out = {
      locale: this._locale, style: this._style, type: this._type,
      fallback: this._fallback
    };
    if (this._type === 'language') out.languageDisplay = this._languageDisplay;
    return out;
  }
  static supportedLocalesOf(locales) { return supportedLocalesImpl(locales); }
}
tag(DisplayNamesImpl, 'Intl.DisplayNames');

def(Intl, 'Collator', CollatorImpl);
def(Intl, 'PluralRules', PluralRulesImpl);
def(Intl, 'RelativeTimeFormat', RelativeTimeFormatImpl);
def(Intl, 'ListFormat', ListFormatImpl);
def(Intl, 'DisplayNames', DisplayNamesImpl);

// NumberFormat/DateTimeFormat formatToParts already exist natively;
// fill formatRange gaps by wrapping.
if (typeof Intl.NumberFormat.prototype.formatRange !== 'function') {
  def(Intl.NumberFormat.prototype, 'formatRange', function (start, end) {
    return this.format(start) + '–' + this.format(end);
  });
  def(Intl.NumberFormat.prototype, 'formatRangeToParts', function (start, end) {
    const parts = [];
    for (const p of this.formatToParts(start)) {
      parts.push({ type: p.type, value: p.value, source: 'startRange' });
    }
    parts.push({ type: 'literal', value: '–', source: 'shared' });
    for (const p of this.formatToParts(end)) {
      parts.push({ type: p.type, value: p.value, source: 'endRange' });
    }
    return parts;
  });
}
if (typeof Intl.DateTimeFormat.prototype.formatRange !== 'function') {
  def(Intl.DateTimeFormat.prototype, 'formatRange', function (start, end) {
    return this.format(start) + '–' + this.format(end);
  });
  def(Intl.DateTimeFormat.prototype, 'formatRangeToParts', function (start, end) {
    const parts = [];
    for (const p of this.formatToParts(start)) {
      parts.push({ type: p.type, value: p.value, source: 'startRange' });
    }
    parts.push({ type: 'literal', value: '–', source: 'shared' });
    for (const p of this.formatToParts(end)) {
      parts.push({ type: p.type, value: p.value, source: 'endRange' });
    }
    return parts;
  });
}
if (typeof String.prototype.localeCompare !== 'function') {
  def(String.prototype, 'localeCompare', function (other, locales, options) {
    return new CollatorImpl(locales, options).compare(String(this), String(other));
  });
}
if (!Object.prototype.hasOwnProperty.call(Number.prototype, 'toLocaleString')) {
  def(Number.prototype, 'toLocaleString', function (locales, options) {
    return new Intl.NumberFormat(locales, options).format(Number(this));
  });
}
// Date completion: native Date already has parse/UTC/now,
// toUTCString/toISOString/toJSON and full UTC getters/setters.
// Missing locale formatters are filled from DateTimeFormat.
if (typeof Date.prototype.toLocaleDateString !== 'function') {
  def(Date.prototype, 'toLocaleDateString', function (locales, options) {
    return new Intl.DateTimeFormat(locales, options).format(this);
  });
}
if (typeof Date.prototype.toLocaleTimeString !== 'function') {
  def(Date.prototype, 'toLocaleTimeString', function (locales, options) {
    const opts = Object.assign(
      { hour: 'numeric', minute: 'numeric', second: 'numeric' }, options);
    return new Intl.DateTimeFormat(locales, opts).format(this);
  });
}
if (!Object.prototype.hasOwnProperty.call(Date.prototype, 'toLocaleString')) {
  def(Date.prototype, 'toLocaleString', function (locales, options) {
    const opts = Object.assign({
      year: 'numeric', month: 'numeric', day: 'numeric',
      hour: 'numeric', minute: 'numeric', second: 'numeric'
    }, options);
    return new Intl.DateTimeFormat(locales, opts).format(this);
  });
}

// ---- Temporal-lite ----
// PlainDate, PlainTime, PlainDateTime and Duration with correct
// proleptic Gregorian calendar maths (days-from-civil). No zones,
// no non-ISO calendars, no Instant/ZonedDateTime.
function isLeapYear(y) {
  return (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
}
const monthLengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
function daysInMonthOf(y, m) {
  if (m === 2) return isLeapYear(y) ? 29 : 28;
  return monthLengths[m - 1];
}
function daysFromCivil(y, m, d) {
  const yy = m <= 2 ? y - 1 : y;
  const era = Math.floor(yy / 400);
  const yoe = yy - era * 400;
  const mp = m > 2 ? m - 3 : m + 9;
  const doy = Math.floor((153 * mp + 2) / 5) + d - 1;
  const doe = yoe * 365 + Math.floor(yoe / 4) - Math.floor(yoe / 100) + doy;
  return era * 146097 + doe - 719468;
}
function civilFromDays(z) {
  const zz = z + 719468;
  const era = Math.floor(zz / 146097);
  const doe = zz - era * 146097;
  const yoe = Math.floor((doe - Math.floor(doe / 1460) +
    Math.floor(doe / 36524) - Math.floor(doe / 146096)) / 365);
  const y = yoe + era * 400;
  const doy = doe - (365 * yoe + Math.floor(yoe / 4) - Math.floor(yoe / 100));
  const mp = Math.floor((5 * doy + 2) / 153);
  const d = doy - Math.floor((153 * mp + 2) / 5) + 1;
  const m = mp < 10 ? mp + 3 : mp - 9;
  return { year: m <= 2 ? y + 1 : y, month: m, day: d };
}
function pad2(n) { return (n < 10 ? '0' : '') + n; }
function padYear(y) {
  if (y >= 0 && y <= 9999) return ('000' + y).slice(-4);
  const sign = y < 0 ? '-' : '+';
  return sign + ('00000' + Math.abs(y)).slice(-6);
}
function temporalInteger(value, what) {
  const n = Number(value);
  if (!Number.isFinite(n)) throw new RangeError(what + ' must be finite');
  return Math.trunc(n);
}

const durationState = new WeakMap();
const durationFields = ['years', 'months', 'weeks', 'days', 'hours',
  'minutes', 'seconds', 'milliseconds', 'microseconds', 'nanoseconds'];
class DurationImpl {
  constructor(years, months, weeks, days, hours, minutes, seconds,
              milliseconds, microseconds, nanoseconds) {
    const values = [years, months, weeks, days, hours, minutes, seconds,
      milliseconds, microseconds, nanoseconds];
    const state = {};
    let sign = 0;
    for (let i = 0; i < durationFields.length; i++) {
      const v = values[i] === undefined ? 0
        : temporalInteger(values[i], durationFields[i]);
      state[durationFields[i]] = v;
      if (v > 0) {
        if (sign < 0) throw new RangeError('Duration fields must have the same sign');
        sign = 1;
      } else if (v < 0) {
        if (sign > 0) throw new RangeError('Duration fields must have the same sign');
        sign = -1;
      }
    }
    durationState.set(this, state);
  }
  get years() { return durationBrand(this).years; }
  get months() { return durationBrand(this).months; }
  get weeks() { return durationBrand(this).weeks; }
  get days() { return durationBrand(this).days; }
  get hours() { return durationBrand(this).hours; }
  get minutes() { return durationBrand(this).minutes; }
  get seconds() { return durationBrand(this).seconds; }
  get milliseconds() { return durationBrand(this).milliseconds; }
  get microseconds() { return durationBrand(this).microseconds; }
  get nanoseconds() { return durationBrand(this).nanoseconds; }
  get sign() {
    const s = durationBrand(this);
    for (const field of durationFields) {
      if (s[field] > 0) return 1;
      if (s[field] < 0) return -1;
    }
    return 0;
  }
  get blank() { return this.sign === 0; }
  negated() {
    const s = durationBrand(this);
    return new DurationImpl(-s.years, -s.months, -s.weeks, -s.days,
      -s.hours, -s.minutes, -s.seconds, -s.milliseconds,
      -s.microseconds, -s.nanoseconds);
  }
  abs() { return this.sign < 0 ? this.negated() : this; }
  with(fields) {
    const s = durationBrand(this);
    const merged = {};
    for (const field of durationFields) {
      merged[field] = fields && fields[field] !== undefined
        ? fields[field] : s[field];
    }
    return durationFromFields(merged);
  }
  add(other) {
    const a = durationBrand(this);
    const b = durationBrand(DurationImpl.from(other));
    const merged = {};
    for (const field of durationFields) merged[field] = a[field] + b[field];
    return normalizeDurationTime(durationFromFields(merged));
  }
  subtract(other) {
    return this.add(DurationImpl.from(other).negated());
  }
  total(unitOrOptions) {
    const unit = typeof unitOrOptions === 'string'
      ? unitOrOptions : (unitOrOptions && unitOrOptions.unit);
    const relativeTo = unitOrOptions && typeof unitOrOptions === 'object'
      ? unitOrOptions.relativeTo : undefined;
    const s = durationBrand(this);
    const timeNs = durationTimeNs(s);
    const dayNs = 86400 * 1000000000;
    if (unit === 'day' || unit === 'week' || unit === 'month' || unit === 'year') {
      if ((s.years !== 0 || s.months !== 0) && !relativeTo) {
        throw new RangeError(
          'total with calendar units requires a relativeTo date');
      }
      let days = s.days + s.weeks * 7 + timeNs / dayNs;
      if (relativeTo) {
        // PlainDate.add applies calendar fields and whole days
        // from the time part; add back the sub-day remainder.
        const start = PlainDateImpl.from(relativeTo);
        const end = start.add(this);
        days = daysFromCivil(end.year, end.month, end.day) -
          daysFromCivil(start.year, start.month, start.day) +
          (timeNs % dayNs) / dayNs;
      }
      if (unit === 'day') return days;
      if (unit === 'week') return days / 7;
      if (!relativeTo) {
        throw new RangeError('total in months/years requires relativeTo');
      }
      const start = PlainDateImpl.from(relativeTo);
      const end = start.add(this);
      const months = (end.year - start.year) * 12 + (end.month - start.month) +
        (end.day - start.day) / daysInMonthOf(end.year, end.month);
      return unit === 'month' ? months : months / 12;
    }
    const divisors = {
      hour: 3600 * 1000000000, minute: 60 * 1000000000,
      second: 1000000000, millisecond: 1000000,
      microsecond: 1000, nanosecond: 1
    };
    if (!divisors[unit]) throw new RangeError('Invalid unit: ' + unit);
    if (s.years !== 0 || s.months !== 0 || s.weeks !== 0 || s.days !== 0) {
      if (!relativeTo) {
        throw new RangeError('total of calendar duration requires relativeTo');
      }
      return this.total({ unit: 'day', relativeTo: relativeTo }) *
        (dayNs / divisors[unit]);
    }
    return timeNs / divisors[unit];
  }
  toString() {
    const s = durationBrand(this);
    if (this.blank) return 'PT0S';
    let out = this.sign < 0 ? '-P' : 'P';
    const abs = function (v) { return Math.abs(v); };
    if (s.years) out += abs(s.years) + 'Y';
    if (s.months) out += abs(s.months) + 'M';
    if (s.weeks) out += abs(s.weeks) + 'W';
    if (s.days) out += abs(s.days) + 'D';
    let time = '';
    if (s.hours) time += abs(s.hours) + 'H';
    if (s.minutes) time += abs(s.minutes) + 'M';
    const subSecondNs = abs(s.milliseconds) * 1000000 +
      abs(s.microseconds) * 1000 + abs(s.nanoseconds);
    if (s.seconds || subSecondNs) {
      time += abs(s.seconds);
      if (subSecondNs) {
        let fraction = ('000000000' + subSecondNs).slice(-9);
        while (fraction.endsWith('0')) fraction = fraction.slice(0, -1);
        time += '.' + fraction;
      }
      time += 'S';
    }
    if (time) out += 'T' + time;
    return out;
  }
  toJSON() { return this.toString(); }
  valueOf() { throw new TypeError('Duration cannot be converted to a primitive'); }
  static from(item) {
    if (item instanceof DurationImpl) return item;
    if (typeof item === 'string') return parseDuration(item);
    if (isObj(item)) return durationFromFields(item);
    throw new TypeError('Cannot convert to Duration');
  }
  static compare(a, b, options) {
    const da = DurationImpl.from(a);
    const db = DurationImpl.from(b);
    const relativeTo = options && options.relativeTo;
    const ta = da.total({ unit: 'day', relativeTo: relativeTo });
    const tb = db.total({ unit: 'day', relativeTo: relativeTo });
    if (ta < tb) return -1;
    if (ta > tb) return 1;
    return 0;
  }
}
function durationBrand(d) {
  const s = durationState.get(d);
  if (!s) throw illegal('Duration method');
  return s;
}
function durationFromFields(fields) {
  return new DurationImpl(fields.years, fields.months, fields.weeks,
    fields.days, fields.hours, fields.minutes, fields.seconds,
    fields.milliseconds, fields.microseconds, fields.nanoseconds);
}
function durationTimeNs(s) {
  return (((s.hours * 60 + s.minutes) * 60 + s.seconds) * 1000 +
    s.milliseconds) * 1000000 + s.microseconds * 1000 + s.nanoseconds;
}
function normalizeDurationTime(duration) {
  const s = durationBrand(duration);
  let ns = durationTimeNs(s);
  const sign = ns < 0 ? -1 : 1;
  ns = Math.abs(ns);
  const hours = Math.floor(ns / (3600 * 1000000000));
  ns -= hours * 3600 * 1000000000;
  const minutes = Math.floor(ns / (60 * 1000000000));
  ns -= minutes * 60 * 1000000000;
  const seconds = Math.floor(ns / 1000000000);
  ns -= seconds * 1000000000;
  const milliseconds = Math.floor(ns / 1000000);
  ns -= milliseconds * 1000000;
  const microseconds = Math.floor(ns / 1000);
  const nanoseconds = ns - microseconds * 1000;
  return new DurationImpl(s.years, s.months, s.weeks, s.days,
    sign * hours, sign * minutes, sign * seconds,
    sign * milliseconds, sign * microseconds, sign * nanoseconds);
}
function parseDuration(text) {
  const match = /^([+-])?P(?:(\d+)Y)?(?:(\d+)M)?(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)(?:[.,](\d+))?S)?)?$/i
    .exec(String(text).trim());
  if (!match) throw new RangeError('Invalid duration: ' + text);
  const sign = match[1] === '-' ? -1 : 1;
  const num = function (v) { return v === undefined ? 0 : sign * Number(v); };
  let milliseconds = 0, microseconds = 0, nanoseconds = 0;
  if (match[9] !== undefined) {
    const fraction = (match[9] + '000000000').slice(0, 9);
    milliseconds = sign * Number(fraction.slice(0, 3));
    microseconds = sign * Number(fraction.slice(3, 6));
    nanoseconds = sign * Number(fraction.slice(6, 9));
  }
  return new DurationImpl(num(match[2]), num(match[3]), num(match[4]),
    num(match[5]), num(match[6]), num(match[7]), num(match[8]),
    milliseconds, microseconds, nanoseconds);
}
tag(DurationImpl, 'Temporal.Duration');

const plainDateState = new WeakMap();
class PlainDateImpl {
  constructor(year, month, day, calendar) {
    const y = temporalInteger(year, 'year');
    const m = temporalInteger(month, 'month');
    const d = temporalInteger(day, 'day');
    if (calendar !== undefined && calendar !== 'iso8601') {
      throw new RangeError('Only the iso8601 calendar is supported');
    }
    if (m < 1 || m > 12) throw new RangeError('month out of range: ' + m);
    if (d < 1 || d > daysInMonthOf(y, m)) {
      throw new RangeError('day out of range: ' + d);
    }
    plainDateState.set(this, { year: y, month: m, day: d });
  }
  get year() { return plainDateBrand(this).year; }
  get month() { return plainDateBrand(this).month; }
  get day() { return plainDateBrand(this).day; }
  get calendarId() { plainDateBrand(this); return 'iso8601'; }
  get monthCode() { return 'M' + pad2(this.month); }
  get dayOfWeek() {
    const s = plainDateBrand(this);
    const days = daysFromCivil(s.year, s.month, s.day);
    return ((days + 3) % 7 + 7) % 7 + 1;
  }
  get dayOfYear() {
    const s = plainDateBrand(this);
    return daysFromCivil(s.year, s.month, s.day) -
      daysFromCivil(s.year, 1, 1) + 1;
  }
  get daysInWeek() { plainDateBrand(this); return 7; }
  get daysInMonth() { const s = plainDateBrand(this); return daysInMonthOf(s.year, s.month); }
  get daysInYear() { return isLeapYear(this.year) ? 366 : 365; }
  get inLeapYear() { return isLeapYear(this.year); }
  get era() { plainDateBrand(this); return undefined; }
  get eraYear() { plainDateBrand(this); return undefined; }
  with(fields, options) {
    const s = plainDateBrand(this);
    const y = fields && fields.year !== undefined ? temporalInteger(fields.year, 'year') : s.year;
    const m = fields && fields.month !== undefined ? temporalInteger(fields.month, 'month') : s.month;
    let d = fields && fields.day !== undefined ? temporalInteger(fields.day, 'day') : s.day;
    const overflow = options && options.overflow === 'reject' ? 'reject' : 'constrain';
    if (m < 1 || m > 12) {
      if (overflow === 'reject') throw new RangeError('month out of range');
    }
    const clampedMonth = Math.min(12, Math.max(1, m));
    if (d > daysInMonthOf(y, clampedMonth)) {
      if (overflow === 'reject') throw new RangeError('day out of range');
      d = daysInMonthOf(y, clampedMonth);
    }
    if (d < 1) {
      if (overflow === 'reject') throw new RangeError('day out of range');
      d = 1;
    }
    return new PlainDateImpl(y, clampedMonth, d);
  }
  add(duration) {
    const s = plainDateBrand(this);
    const d = durationBrand(DurationImpl.from(duration));
    let year = s.year + d.years;
    let month = s.month + d.months;
    year += Math.floor((month - 1) / 12);
    month = ((month - 1) % 12 + 12) % 12 + 1;
    const day = Math.min(s.day, daysInMonthOf(year, month));
    const extraDays = d.weeks * 7 + d.days +
      Math.trunc(durationTimeNs(d) / (86400 * 1000000000));
    const civil = civilFromDays(daysFromCivil(year, month, day) + extraDays);
    return new PlainDateImpl(civil.year, civil.month, civil.day);
  }
  subtract(duration) {
    return this.add(DurationImpl.from(duration).negated());
  }
  until(other, options) {
    const s = plainDateBrand(this);
    const o = PlainDateImpl.from(other);
    const largestUnit = options && options.largestUnit
      ? options.largestUnit : 'day';
    const startDays = daysFromCivil(s.year, s.month, s.day);
    const endDays = daysFromCivil(o.year, o.month, o.day);
    if (largestUnit === 'day') {
      return new DurationImpl(0, 0, 0, endDays - startDays);
    }
    if (largestUnit === 'week') {
      const diff = endDays - startDays;
      const weeks = Math.trunc(diff / 7);
      return new DurationImpl(0, 0, weeks, diff - weeks * 7);
    }
    if (largestUnit === 'month' || largestUnit === 'year') {
      if (endDays < startDays) return o.until(this, options).negated();
      let months = (o.year - s.year) * 12 + (o.month - s.month);
      let anchor = this.add({ months: months });
      if (daysFromCivil(anchor.year, anchor.month, anchor.day) > endDays) {
        months--;
        anchor = this.add({ months: months });
      }
      const restDays = endDays -
        daysFromCivil(anchor.year, anchor.month, anchor.day);
      if (largestUnit === 'month') {
        return new DurationImpl(0, months, 0, restDays);
      }
      const years = Math.trunc(months / 12);
      return new DurationImpl(years, months - years * 12, 0, restDays);
    }
    throw new RangeError('Invalid largestUnit: ' + largestUnit);
  }
  since(other, options) {
    return PlainDateImpl.from(other).until(this, options);
  }
  equals(other) {
    const s = plainDateBrand(this);
    const o = PlainDateImpl.from(other);
    return s.year === o.year && s.month === o.month && s.day === o.day;
  }
  toPlainDateTime(time) {
    const t = time === undefined
      ? new PlainTimeImpl(0, 0, 0) : PlainTimeImpl.from(time);
    return new PlainDateTimeImpl(this.year, this.month, this.day,
      t.hour, t.minute, t.second, t.millisecond, t.microsecond, t.nanosecond);
  }
  toString() {
    const s = plainDateBrand(this);
    return padYear(s.year) + '-' + pad2(s.month) + '-' + pad2(s.day);
  }
  toJSON() { return this.toString(); }
  valueOf() { throw new TypeError('PlainDate cannot be converted to a primitive'); }
  static from(item, options) {
    if (item instanceof PlainDateImpl) return item;
    if (item instanceof PlainDateTimeImpl) return item.toPlainDate();
    if (typeof item === 'string') {
      const match = /^([+-]?\d{4,6})-(\d{2})-(\d{2})/.exec(item.trim());
      if (!match) throw new RangeError('Invalid PlainDate: ' + item);
      return new PlainDateImpl(Number(match[1]), Number(match[2]), Number(match[3]));
    }
    if (isObj(item)) {
      const overflow = options && options.overflow === 'reject'
        ? 'reject' : 'constrain';
      const y = temporalInteger(item.year, 'year');
      let m = temporalInteger(item.month, 'month');
      let d = temporalInteger(item.day, 'day');
      if (overflow === 'constrain') {
        m = Math.min(12, Math.max(1, m));
        d = Math.min(daysInMonthOf(y, m), Math.max(1, d));
      }
      return new PlainDateImpl(y, m, d);
    }
    throw new TypeError('Cannot convert to PlainDate');
  }
  static compare(a, b) {
    const da = PlainDateImpl.from(a);
    const db = PlainDateImpl.from(b);
    const diff = daysFromCivil(da.year, da.month, da.day) -
      daysFromCivil(db.year, db.month, db.day);
    return diff < 0 ? -1 : diff > 0 ? 1 : 0;
  }
}
function plainDateBrand(d) {
  const s = plainDateState.get(d);
  if (!s) throw illegal('PlainDate method');
  return s;
}
tag(PlainDateImpl, 'Temporal.PlainDate');

const plainTimeState = new WeakMap();
function timeToNs(s) {
  return (((s.hour * 60 + s.minute) * 60 + s.second) * 1000 +
    s.millisecond) * 1000000 + s.microsecond * 1000 + s.nanosecond;
}
function nsToTime(ns) {
  const dayNs = 86400 * 1000000000;
  let wrapped = ns % dayNs;
  if (wrapped < 0) wrapped += dayNs;
  const hour = Math.floor(wrapped / (3600 * 1000000000));
  wrapped -= hour * 3600 * 1000000000;
  const minute = Math.floor(wrapped / (60 * 1000000000));
  wrapped -= minute * 60 * 1000000000;
  const second = Math.floor(wrapped / 1000000000);
  wrapped -= second * 1000000000;
  const millisecond = Math.floor(wrapped / 1000000);
  wrapped -= millisecond * 1000000;
  const microsecond = Math.floor(wrapped / 1000);
  const nanosecond = wrapped - microsecond * 1000;
  return { hour: hour, minute: minute, second: second,
    millisecond: millisecond, microsecond: microsecond,
    nanosecond: nanosecond };
}
class PlainTimeImpl {
  constructor(hour, minute, second, millisecond, microsecond, nanosecond) {
    const values = [hour, minute, second, millisecond, microsecond, nanosecond];
    const names = ['hour', 'minute', 'second', 'millisecond',
      'microsecond', 'nanosecond'];
    const limits = [23, 59, 59, 999, 999, 999];
    const state = {};
    for (let i = 0; i < names.length; i++) {
      const v = values[i] === undefined ? 0
        : temporalInteger(values[i], names[i]);
      if (v < 0 || v > limits[i]) {
        throw new RangeError(names[i] + ' out of range: ' + v);
      }
      state[names[i]] = v;
    }
    plainTimeState.set(this, state);
  }
  get hour() { return plainTimeBrand(this).hour; }
  get minute() { return plainTimeBrand(this).minute; }
  get second() { return plainTimeBrand(this).second; }
  get millisecond() { return plainTimeBrand(this).millisecond; }
  get microsecond() { return plainTimeBrand(this).microsecond; }
  get nanosecond() { return plainTimeBrand(this).nanosecond; }
  with(fields) {
    const s = plainTimeBrand(this);
    const merged = {};
    const names = ['hour', 'minute', 'second', 'millisecond',
      'microsecond', 'nanosecond'];
    for (const name of names) {
      merged[name] = fields && fields[name] !== undefined ? fields[name] : s[name];
    }
    return new PlainTimeImpl(merged.hour, merged.minute, merged.second,
      merged.millisecond, merged.microsecond, merged.nanosecond);
  }
  add(duration) {
    const s = plainTimeBrand(this);
    const d = durationBrand(DurationImpl.from(duration));
    const t = nsToTime(timeToNs(s) + durationTimeNs(d));
    return new PlainTimeImpl(t.hour, t.minute, t.second, t.millisecond,
      t.microsecond, t.nanosecond);
  }
  subtract(duration) {
    return this.add(DurationImpl.from(duration).negated());
  }
  until(other, options) {
    const s = plainTimeBrand(this);
    const o = PlainTimeImpl.from(other);
    const largestUnit = options && options.largestUnit
      ? options.largestUnit : 'hour';
    const diffNs = timeToNs(plainTimeBrand(o)) - timeToNs(s);
    return durationFromNs(diffNs, largestUnit);
  }
  since(other, options) {
    return PlainTimeImpl.from(other).until(this, options);
  }
  round(options) {
    const s = plainTimeBrand(this);
    const unit = typeof options === 'string' ? options
      : (options && options.smallestUnit) || 'second';
    const mode = options && typeof options === 'object' && options.roundingMode
      ? options.roundingMode : 'halfExpand';
    const divisors = {
      hour: 3600 * 1000000000, minute: 60 * 1000000000,
      second: 1000000000, millisecond: 1000000,
      microsecond: 1000, nanosecond: 1
    };
    if (!divisors[unit]) throw new RangeError('Invalid smallestUnit: ' + unit);
    const increment = options && typeof options === 'object' &&
      options.roundingIncrement ? options.roundingIncrement : 1;
    const step = divisors[unit] * increment;
    const ns = timeToNs(s);
    let rounded;
    if (mode === 'floor' || mode === 'trunc') rounded = Math.floor(ns / step) * step;
    else if (mode === 'ceil') rounded = Math.ceil(ns / step) * step;
    else rounded = Math.round(ns / step) * step;
    const t = nsToTime(rounded);
    return new PlainTimeImpl(t.hour, t.minute, t.second, t.millisecond,
      t.microsecond, t.nanosecond);
  }
  equals(other) {
    return timeToNs(plainTimeBrand(this)) ===
      timeToNs(plainTimeBrand(PlainTimeImpl.from(other)));
  }
  toString() {
    const s = plainTimeBrand(this);
    let out = pad2(s.hour) + ':' + pad2(s.minute) + ':' + pad2(s.second);
    const sub = s.millisecond * 1000000 + s.microsecond * 1000 + s.nanosecond;
    if (sub) {
      let fraction = ('000000000' + sub).slice(-9);
      while (fraction.endsWith('0')) fraction = fraction.slice(0, -1);
      out += '.' + fraction;
    }
    return out;
  }
  toJSON() { return this.toString(); }
  valueOf() { throw new TypeError('PlainTime cannot be converted to a primitive'); }
  static from(item) {
    if (item instanceof PlainTimeImpl) return item;
    if (item instanceof PlainDateTimeImpl) return item.toPlainTime();
    if (typeof item === 'string') {
      const match = /(\d{2}):(\d{2})(?::(\d{2})(?:[.,](\d+))?)?/.exec(item);
      if (!match) throw new RangeError('Invalid PlainTime: ' + item);
      let millisecond = 0, microsecond = 0, nanosecond = 0;
      if (match[4] !== undefined) {
        const fraction = (match[4] + '000000000').slice(0, 9);
        millisecond = Number(fraction.slice(0, 3));
        microsecond = Number(fraction.slice(3, 6));
        nanosecond = Number(fraction.slice(6, 9));
      }
      return new PlainTimeImpl(Number(match[1]), Number(match[2]),
        match[3] === undefined ? 0 : Number(match[3]),
        millisecond, microsecond, nanosecond);
    }
    if (isObj(item)) {
      return new PlainTimeImpl(item.hour || 0, item.minute || 0,
        item.second || 0, item.millisecond || 0, item.microsecond || 0,
        item.nanosecond || 0);
    }
    throw new TypeError('Cannot convert to PlainTime');
  }
  static compare(a, b) {
    const diff = timeToNs(plainTimeBrand(PlainTimeImpl.from(a))) -
      timeToNs(plainTimeBrand(PlainTimeImpl.from(b)));
    return diff < 0 ? -1 : diff > 0 ? 1 : 0;
  }
}
function plainTimeBrand(t) {
  const s = plainTimeState.get(t);
  if (!s) throw illegal('PlainTime method');
  return s;
}
function durationFromNs(diffNs, largestUnit) {
  const units = [
    ['hour', 3600 * 1000000000], ['minute', 60 * 1000000000],
    ['second', 1000000000], ['millisecond', 1000000],
    ['microsecond', 1000], ['nanosecond', 1]
  ];
  const fields = { hours: 0, minutes: 0, seconds: 0, milliseconds: 0,
    microseconds: 0, nanoseconds: 0 };
  const plural = { hour: 'hours', minute: 'minutes', second: 'seconds',
    millisecond: 'milliseconds', microsecond: 'microseconds',
    nanosecond: 'nanoseconds' };
  let started = false;
  let remaining = diffNs;
  for (const pair of units) {
    if (pair[0] === largestUnit) started = true;
    if (!started) continue;
    const value = Math.trunc(remaining / pair[1]);
    fields[plural[pair[0]]] = value;
    remaining -= value * pair[1];
  }
  if (!started) throw new RangeError('Invalid largestUnit: ' + largestUnit);
  return new DurationImpl(0, 0, 0, 0, fields.hours, fields.minutes,
    fields.seconds, fields.milliseconds, fields.microseconds,
    fields.nanoseconds);
}
tag(PlainTimeImpl, 'Temporal.PlainTime');

const plainDateTimeState = new WeakMap();
class PlainDateTimeImpl {
  constructor(year, month, day, hour, minute, second, millisecond,
              microsecond, nanosecond) {
    const date = new PlainDateImpl(year, month, day);
    const time = new PlainTimeImpl(hour || 0, minute || 0, second || 0,
      millisecond || 0, microsecond || 0, nanosecond || 0);
    plainDateTimeState.set(this, { date: date, time: time });
  }
  get year() { return plainDateTimeBrand(this).date.year; }
  get month() { return plainDateTimeBrand(this).date.month; }
  get day() { return plainDateTimeBrand(this).date.day; }
  get hour() { return plainDateTimeBrand(this).time.hour; }
  get minute() { return plainDateTimeBrand(this).time.minute; }
  get second() { return plainDateTimeBrand(this).time.second; }
  get millisecond() { return plainDateTimeBrand(this).time.millisecond; }
  get microsecond() { return plainDateTimeBrand(this).time.microsecond; }
  get nanosecond() { return plainDateTimeBrand(this).time.nanosecond; }
  get calendarId() { plainDateTimeBrand(this); return 'iso8601'; }
  get monthCode() { return 'M' + pad2(this.month); }
  get dayOfWeek() { return plainDateTimeBrand(this).date.dayOfWeek; }
  get dayOfYear() { return plainDateTimeBrand(this).date.dayOfYear; }
  get daysInMonth() { return plainDateTimeBrand(this).date.daysInMonth; }
  get daysInYear() { return plainDateTimeBrand(this).date.daysInYear; }
  get inLeapYear() { return plainDateTimeBrand(this).date.inLeapYear; }
  toPlainDate() { return plainDateTimeBrand(this).date; }
  toPlainTime() { return plainDateTimeBrand(this).time; }
  with(fields) {
    const s = plainDateTimeBrand(this);
    const dateFields = {};
    const timeFields = {};
    for (const name of ['year', 'month', 'day']) {
      if (fields && fields[name] !== undefined) dateFields[name] = fields[name];
    }
    for (const name of ['hour', 'minute', 'second', 'millisecond',
        'microsecond', 'nanosecond']) {
      if (fields && fields[name] !== undefined) timeFields[name] = fields[name];
    }
    const date = s.date.with(dateFields);
    const time = s.time.with(timeFields);
    return date.toPlainDateTime(time);
  }
  withPlainTime(time) {
    const s = plainDateTimeBrand(this);
    const t = time === undefined
      ? new PlainTimeImpl(0, 0, 0) : PlainTimeImpl.from(time);
    return s.date.toPlainDateTime(t);
  }
  add(duration) {
    const s = plainDateTimeBrand(this);
    const d = DurationImpl.from(duration);
    const ds = durationBrand(d);
    const datePart = s.date.add({
      years: ds.years, months: ds.months, weeks: ds.weeks, days: ds.days
    });
    const dayNs = 86400 * 1000000000;
    const totalNs = timeToNs(plainTimeBrand(s.time)) + durationTimeNs(ds);
    const extraDays = Math.floor(totalNs / dayNs);
    const date = extraDays === 0 ? datePart : datePart.add({ days: extraDays });
    const t = nsToTime(totalNs);
    return date.toPlainDateTime(new PlainTimeImpl(t.hour, t.minute, t.second,
      t.millisecond, t.microsecond, t.nanosecond));
  }
  subtract(duration) {
    return this.add(DurationImpl.from(duration).negated());
  }
  until(other, options) {
    const s = plainDateTimeBrand(this);
    const o = PlainDateTimeImpl.from(other);
    const largestUnit = options && options.largestUnit
      ? options.largestUnit : 'day';
    const timeUnits = ['hour', 'minute', 'second', 'millisecond',
      'microsecond', 'nanosecond'];
    const dayNs = 86400 * 1000000000;
    const startDays = daysFromCivil(s.date.year, s.date.month, s.date.day);
    const endDays = daysFromCivil(o.year, o.month, o.day);
    const timeDiff = timeToNs(plainTimeBrand(o.toPlainTime())) -
      timeToNs(plainTimeBrand(s.time));
    if (timeUnits.indexOf(largestUnit) >= 0) {
      return durationFromNs((endDays - startDays) * dayNs + timeDiff,
        largestUnit);
    }
    if (largestUnit === 'day' || largestUnit === 'week') {
      let days = endDays - startDays;
      let remainder = timeDiff;
      if (days > 0 && remainder < 0) { days--; remainder += dayNs; }
      if (days < 0 && remainder > 0) { days++; remainder -= dayNs; }
      const timeDuration = durationFromNs(remainder, 'hour');
      const ts = durationBrand(timeDuration);
      if (largestUnit === 'week') {
        const weeks = Math.trunc(days / 7);
        return new DurationImpl(0, 0, weeks, days - weeks * 7,
          ts.hours, ts.minutes, ts.seconds, ts.milliseconds,
          ts.microseconds, ts.nanoseconds);
      }
      return new DurationImpl(0, 0, 0, days, ts.hours, ts.minutes,
        ts.seconds, ts.milliseconds, ts.microseconds, ts.nanoseconds);
    }
    if (largestUnit === 'month' || largestUnit === 'year') {
      const dateDuration = s.date.until(o.toPlainDate(), { largestUnit: largestUnit });
      const ds = durationBrand(dateDuration);
      let days = ds.days;
      let remainder = timeDiff;
      const totalDays = endDays - startDays;
      if (totalDays > 0 && remainder < 0) { days--; remainder += dayNs; }
      if (totalDays < 0 && remainder > 0) { days++; remainder -= dayNs; }
      const timeDuration = durationFromNs(remainder, 'hour');
      const ts = durationBrand(timeDuration);
      return new DurationImpl(ds.years, ds.months, 0, days, ts.hours,
        ts.minutes, ts.seconds, ts.milliseconds, ts.microseconds,
        ts.nanoseconds);
    }
    throw new RangeError('Invalid largestUnit: ' + largestUnit);
  }
  since(other, options) {
    return PlainDateTimeImpl.from(other).until(this, options);
  }
  equals(other) {
    const o = PlainDateTimeImpl.from(other);
    return this.toPlainDate().equals(o.toPlainDate()) &&
      this.toPlainTime().equals(o.toPlainTime());
  }
  toString() {
    const s = plainDateTimeBrand(this);
    return s.date.toString() + 'T' + s.time.toString();
  }
  toJSON() { return this.toString(); }
  valueOf() {
    throw new TypeError('PlainDateTime cannot be converted to a primitive');
  }
  static from(item) {
    if (item instanceof PlainDateTimeImpl) return item;
    if (typeof item === 'string') {
      const match = /^([+-]?\d{4,6})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2})(?:[.,](\d+))?)?)?/
        .exec(item.trim());
      if (!match) throw new RangeError('Invalid PlainDateTime: ' + item);
      let millisecond = 0, microsecond = 0, nanosecond = 0;
      if (match[7] !== undefined) {
        const fraction = (match[7] + '000000000').slice(0, 9);
        millisecond = Number(fraction.slice(0, 3));
        microsecond = Number(fraction.slice(3, 6));
        nanosecond = Number(fraction.slice(6, 9));
      }
      return new PlainDateTimeImpl(Number(match[1]), Number(match[2]),
        Number(match[3]), match[4] === undefined ? 0 : Number(match[4]),
        match[5] === undefined ? 0 : Number(match[5]),
        match[6] === undefined ? 0 : Number(match[6]),
        millisecond, microsecond, nanosecond);
    }
    if (isObj(item)) {
      return new PlainDateTimeImpl(item.year, item.month, item.day,
        item.hour || 0, item.minute || 0, item.second || 0,
        item.millisecond || 0, item.microsecond || 0, item.nanosecond || 0);
    }
    throw new TypeError('Cannot convert to PlainDateTime');
  }
  static compare(a, b) {
    const da = PlainDateTimeImpl.from(a);
    const db = PlainDateTimeImpl.from(b);
    const dateDiff = PlainDateImpl.compare(da.toPlainDate(), db.toPlainDate());
    if (dateDiff !== 0) return dateDiff;
    return PlainTimeImpl.compare(da.toPlainTime(), db.toPlainTime());
  }
}
function plainDateTimeBrand(d) {
  const s = plainDateTimeState.get(d);
  if (!s) throw illegal('PlainDateTime method');
  return s;
}
tag(PlainDateTimeImpl, 'Temporal.PlainDateTime');

function nowParts() {
  const now = new Date();
  return {
    year: now.getUTCFullYear(), month: now.getUTCMonth() + 1,
    day: now.getUTCDate(), hour: now.getUTCHours(),
    minute: now.getUTCMinutes(), second: now.getUTCSeconds(),
    millisecond: now.getUTCMilliseconds()
  };
}
Temporal = {
  PlainDate: PlainDateImpl,
  PlainTime: PlainTimeImpl,
  PlainDateTime: PlainDateTimeImpl,
  Duration: DurationImpl,
  Now: {
    plainDateISO: function () {
      const p = nowParts();
      return new PlainDateImpl(p.year, p.month, p.day);
    },
    plainTimeISO: function () {
      const p = nowParts();
      return new PlainTimeImpl(p.hour, p.minute, p.second, p.millisecond);
    },
    plainDateTimeISO: function () {
      const p = nowParts();
      return new PlainDateTimeImpl(p.year, p.month, p.day, p.hour,
        p.minute, p.second, p.millisecond);
    },
    timeZoneId: function () { return 'UTC'; }
  }
};
def(Temporal, Symbol.toStringTag, 'Temporal');

// ---- URLPattern (basics) ----
// Pathname patterns with :name, :name?, :name+, :name*, :name(re),
// unnamed (re) groups and * wildcards; other components use the
// same compiler with their own separators. No {..} group syntax.
function escapeRegExpChar(c) {
  return '.+^$()|[]{}?'.indexOf(c) >= 0 ? '\\' + c : c;
}
function compilePattern(pattern, component) {
  const groups = [];
  let wildcardIndex = 0;
  let regex = '';
  const separator = component === 'pathname' ? '/'
    : component === 'hostname' ? '.' : '';
  const defaultCapture = component === 'pathname' ? '[^/]+?'
    : component === 'hostname' ? '[^.]+?' : '.+?';
  let i = 0;
  while (i < pattern.length) {
    const c = pattern[i];
    if (c === '\\' && i + 1 < pattern.length) {
      regex += escapeRegExpChar(pattern[i + 1]);
      i += 2;
      continue;
    }
    if (c === '*') {
      groups.push(String(wildcardIndex++));
      regex += '(.*)';
      i++;
      continue;
    }
    if (c === ':' || c === '(') {
      let name = null;
      let custom = null;
      if (c === ':') {
        let j = i + 1;
        while (j < pattern.length && /[A-Za-z0-9_]/.test(pattern[j])) j++;
        name = pattern.slice(i + 1, j);
        if (!name) throw new TypeError('Invalid URLPattern: empty group name');
        i = j;
        if (pattern[i] === '(') {
          const close = pattern.indexOf(')', i);
          if (close < 0) throw new TypeError('Invalid URLPattern: unclosed group');
          custom = pattern.slice(i + 1, close);
          i = close + 1;
        }
      } else {
        const close = pattern.indexOf(')', i);
        if (close < 0) throw new TypeError('Invalid URLPattern: unclosed group');
        custom = pattern.slice(i + 1, close);
        name = String(wildcardIndex++);
        i = close + 1;
      }
      let modifier = '';
      if (pattern[i] === '?' || pattern[i] === '+' || pattern[i] === '*') {
        modifier = pattern[i];
        i++;
      }
      const capture = '(' + (custom !== null ? custom : defaultCapture) + ')';
      groups.push(name);
      if (modifier === '?') {
        if (separator && regex.endsWith(separator)) {
          regex = regex.slice(0, regex.length - separator.length) +
            '(?:' + separator + capture + ')?';
        } else {
          regex += '(?:' + capture + ')?';
        }
      } else if (modifier === '+' || modifier === '*') {
        if (separator && regex.endsWith(separator)) {
          const base = regex.slice(0, regex.length - separator.length);
          const inner = '[^' + separator + ']+?' +
            '(?:' + separator + '[^' + separator + ']+?)*';
          if (modifier === '+') {
            regex = base + separator + '(' + inner + ')';
          } else {
            regex = base + '(?:' + separator + '(' + inner + '))?';
          }
        } else {
          regex += capture + modifier;
        }
      } else {
        regex += capture;
      }
      continue;
    }
    regex += escapeRegExpChar(c);
    i++;
  }
  return { regex: new RegExp('^' + regex + '$'), groups: groups };
}
const urlPatternState = new WeakMap();
const urlPatternComponents = ['protocol', 'username', 'password',
  'hostname', 'port', 'pathname', 'search', 'hash'];
class URLPatternImpl {
  constructor(input, baseURL) {
    const patterns = {};
    if (typeof input === 'string') {
      if (input.indexOf('://') >= 0 || /^[A-Za-z][A-Za-z0-9+.-]*:/.test(input) &&
          input.indexOf('/') < 0) {
        let rest = input;
        const hashIndex = rest.indexOf('#');
        patterns.hash = hashIndex >= 0 ? rest.slice(hashIndex + 1) : '*';
        if (hashIndex >= 0) rest = rest.slice(0, hashIndex);
        const searchIndex = rest.indexOf('?');
        // A ? may be a modifier; only treat as search delimiter
        // when what follows looks like a query (contains = or & or
        // is at the end after a path). Keep it simple: first ? that
        // is not directly after a :name group.
        patterns.search = '*';
        if (searchIndex >= 0) {
          const before = rest.slice(0, searchIndex);
          if (!/:[A-Za-z0-9_]+$/.test(before)) {
            patterns.search = rest.slice(searchIndex + 1);
            rest = before;
          }
        }
        const schemeIndex = rest.indexOf('://');
        if (schemeIndex >= 0) {
          patterns.protocol = rest.slice(0, schemeIndex);
          rest = rest.slice(schemeIndex + 3);
          const slashIndex = rest.indexOf('/');
          const authority = slashIndex >= 0 ? rest.slice(0, slashIndex) : rest;
          patterns.pathname = slashIndex >= 0 ? rest.slice(slashIndex) : '/';
          let hostPort = authority;
          const atIndex = authority.lastIndexOf('@');
          if (atIndex >= 0) {
            const userInfo = authority.slice(0, atIndex);
            hostPort = authority.slice(atIndex + 1);
            const colonIndex = userInfo.indexOf(':');
            if (colonIndex >= 0) {
              patterns.username = userInfo.slice(0, colonIndex);
              patterns.password = userInfo.slice(colonIndex + 1);
            } else {
              patterns.username = userInfo;
              patterns.password = '';
            }
          } else {
            patterns.username = '';
            patterns.password = '';
          }
          const portIndex = hostPort.lastIndexOf(':');
          if (portIndex >= 0 && /^[0-9:*]+$/.test(hostPort.slice(portIndex + 1))) {
            patterns.hostname = hostPort.slice(0, portIndex);
            patterns.port = hostPort.slice(portIndex + 1);
          } else {
            patterns.hostname = hostPort;
            patterns.port = '';
          }
        } else {
          const colonIndex = rest.indexOf(':');
          patterns.protocol = rest.slice(0, colonIndex);
          patterns.pathname = rest.slice(colonIndex + 1);
          patterns.username = '';
          patterns.password = '';
          patterns.hostname = '';
          patterns.port = '';
        }
      } else {
        for (const component of urlPatternComponents) {
          patterns[component] = '*';
        }
        patterns.pathname = input;
        if (baseURL !== undefined) {
          const base = new URL(String(baseURL));
          patterns.protocol = base.protocol.replace(/:$/, '');
          patterns.hostname = base.hostname;
          patterns.port = base.port;
        }
      }
    } else if (isObj(input)) {
      for (const component of urlPatternComponents) {
        patterns[component] = input[component] !== undefined
          ? String(input[component]) : '*';
      }
      if (patterns.search[0] === '?') patterns.search = patterns.search.slice(1);
      if (patterns.hash[0] === '#') patterns.hash = patterns.hash.slice(1);
      if (patterns.protocol.endsWith(':')) {
        patterns.protocol = patterns.protocol.slice(0, -1);
      }
    } else {
      throw new TypeError('URLPattern input must be a string or object');
    }
    const compiled = {};
    for (const component of urlPatternComponents) {
      compiled[component] = compilePattern(patterns[component], component);
    }
    urlPatternState.set(this, { patterns: patterns, compiled: compiled });
  }
  get protocol() { return urlPatternBrand(this).patterns.protocol; }
  get username() { return urlPatternBrand(this).patterns.username; }
  get password() { return urlPatternBrand(this).patterns.password; }
  get hostname() { return urlPatternBrand(this).patterns.hostname; }
  get port() { return urlPatternBrand(this).patterns.port; }
  get pathname() { return urlPatternBrand(this).patterns.pathname; }
  get search() { return urlPatternBrand(this).patterns.search; }
  get hash() { return urlPatternBrand(this).patterns.hash; }
  test(input, baseURL) {
    return this.exec(input, baseURL) !== null;
  }
  exec(input, baseURL) {
    const s = urlPatternBrand(this);
    let values;
    if (typeof input === 'string') {
      let url;
      try {
        url = baseURL !== undefined ? new URL(input, String(baseURL))
          : new URL(input);
      } catch (e) {
        return null;
      }
      values = {
        protocol: url.protocol.replace(/:$/, ''),
        username: url.username, password: url.password,
        hostname: url.hostname, port: url.port,
        pathname: url.pathname,
        search: url.search ? url.search.slice(1) : '',
        hash: url.hash ? url.hash.slice(1) : ''
      };
    } else if (isObj(input)) {
      values = {};
      for (const component of urlPatternComponents) {
        values[component] = input[component] !== undefined
          ? String(input[component]) : '';
      }
      if (values.search[0] === '?') values.search = values.search.slice(1);
      if (values.hash[0] === '#') values.hash = values.hash.slice(1);
      if (values.protocol.endsWith(':')) {
        values.protocol = values.protocol.slice(0, -1);
      }
    } else {
      throw new TypeError('URLPattern input must be a string or object');
    }
    const result = { inputs: [input] };
    for (const component of urlPatternComponents) {
      const compiled = s.compiled[component];
      const match = compiled.regex.exec(values[component]);
      if (!match) return null;
      const groups = {};
      for (let i = 0; i < compiled.groups.length; i++) {
        groups[compiled.groups[i]] = match[i + 1];
      }
      result[component] = { input: values[component], groups: groups };
    }
    return result;
  }
}
function urlPatternBrand(p) {
  const s = urlPatternState.get(p);
  if (!s) throw illegal('URLPattern method');
  return s;
}
tag(URLPatternImpl, 'URLPattern');
URLPattern = URLPatternImpl;

})();

REXXMAS-ROUND7-BOOTSTRAP-END */
