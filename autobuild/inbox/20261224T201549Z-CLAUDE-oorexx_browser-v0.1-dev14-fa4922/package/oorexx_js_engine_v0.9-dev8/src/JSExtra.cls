/* Rexxmas extra platform surface (Round 7 widening): WebSocket
   client via host seam, Storage, crypto.subtle.digest.
   Architecture/invitation Tom Dyer; code Muse (Meta Muse).

   Host contracts (engine does no network / no persistence):
   - engine~registerWebSocketFactory(factory)
       factory~connect(url, protocols, events) -> transport
       transport~sendData(data)  (send is reserved by ooRexx Object machinery)          data: string, or Uint8Array
                                     host wrapper for binary
       transport~close(code, reason)
       events is a JS object; host signals by calling its
       functions through engine~callJS(events~jsGet("onOpen"),
       .nil, .array~new) etc:
         onOpen()  onMessage(data, isBinary)
         onClose(code, reason, wasClean)  onError(message)
       With no factory registered, new WebSocket throws.
   - engine~registerStorage("local"|"session", host)
       host~storageGet(key) -> string or .nil
       host~storageSet(key, value)  host~storageRemove(key)
       host~storageClear()          host~storageKeys() -> array
       Default is in-memory per engine.
   - crypto.subtle.digest(algorithm, data) -> Promise<ArrayBuffer>
       SHA-1/256/384/512, pure JS over BigInt/number arithmetic;
       constants derived from prime roots at first use, no tables.
       importKey/exportKey/sign/verify/encrypt are NOT implemented.
   IndexedDB and Worker are deliberately not implemented. */

::class JSExtra public
::constant module_version "0.9-dev1"
::constant module_lastChanged "2026-12-22"

::method install class unguarded
  use strict arg interp
  interp~declareGlobal("__rexxmasDigestNative", ,
    interp~makeNative("__rexxmasDigestNative", ,
      "platform.internal.digestNative", 2))
  out = interp~runSafe(.JSExtra~bootstrapSource)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("JSExtra bootstrap failed: "out["error"]~string out~allIndexes~toString("L"," "))
  end
  exports = out["value"]
  do name over .array~of("MessageEvent", "CloseEvent", "WebSocket", "Storage", "localStorage", "sessionStorage", "SubtleCrypto")
    interp~declareGlobal(name, exports~jsGet(name), 1)
  end
  return interp

::method bootstrapSource class unguarded
  src = ""
  src = src || "(function() {" || "0a"x
  src = src || "  const exports = {};" || "0a"x
  /* ---- MessageEvent / CloseEvent ---- */
  src = src || "  class MessageEvent extends Event {" || "0a"x
  src = src || "    constructor(type, init) { super(type, init); init = init || {}; Object.defineProperty(this, 'data', {value: init.data === undefined ? null : init.data, enumerable: true}); Object.defineProperty(this, 'origin', {value: init.origin || '', enumerable: true}); }" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  class CloseEvent extends Event {" || "0a"x
  src = src || "    constructor(type, init) { super(type, init); init = init || {}; Object.defineProperty(this, 'code', {value: init.code || 0, enumerable: true}); Object.defineProperty(this, 'reason', {value: init.reason || '', enumerable: true}); Object.defineProperty(this, 'wasClean', {value: !!init.wasClean, enumerable: true}); }" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  exports.MessageEvent = MessageEvent; exports.CloseEvent = CloseEvent;" || "0a"x
  /* ---- WebSocket ---- */
  src = src || "  class WebSocket extends EventTarget {" || "0a"x
  src = src || "    constructor(url, protocols) {" || "0a"x
  src = src || "      super();" || "0a"x
  src = src || "      const factory = globalThis.__rexxmasWebSocketFactory;" || "0a"x
  src = src || "      if (!factory) throw new TypeError('WebSocket: no host factory registered (engine~registerWebSocketFactory)');" || "0a"x
  src = src || "      const u = new URL(String(url));" || "0a"x
  src = src || "      if (u.protocol !== 'ws:' && u.protocol !== 'wss:') throw new SyntaxError('WebSocket URL must use ws: or wss:');" || "0a"x
  src = src || "      this._url = u.href; this._readyState = 0; this._binaryType = 'blob';" || "0a"x
  src = src || "      this._protocol = ''; this._extensions = ''; this._bufferedAmount = 0;" || "0a"x
  src = src || "      this.onopen = null; this.onmessage = null; this.onclose = null; this.onerror = null;" || "0a"x
  src = src || "      const self = this;" || "0a"x
  src = src || "      const events = {" || "0a"x
  src = src || "        onOpen: function() { if (self._readyState !== 0) return; self._readyState = 1; const e = new Event('open'); self.dispatchEvent(e); if (self.onopen) self.onopen(e); }," || "0a"x
  src = src || "        onMessage: function(data, isBinary) { let d = data; if (isBinary && self._binaryType === 'blob' && typeof Blob !== 'undefined' && !(d instanceof Blob)) d = new Blob([d]); const e = new MessageEvent('message', {data: d}); self.dispatchEvent(e); if (self.onmessage) self.onmessage(e); }," || "0a"x
  src = src || "        onClose: function(code, reason, wasClean) { if (self._readyState === 3) return; self._readyState = 3; const e = new CloseEvent('close', {code: code || 1006, reason: reason || '', wasClean: !!wasClean}); self.dispatchEvent(e); if (self.onclose) self.onclose(e); }," || "0a"x
  src = src || "        onError: function(message) { const e = new Event('error'); e.message = String(message || ''); self.dispatchEvent(e); if (self.onerror) self.onerror(e); }" || "0a"x
  src = src || "      };" || "0a"x
  src = src || "      const protos = protocols === undefined ? [] : (Array.isArray(protocols) ? protocols.map(String) : [String(protocols)]);" || "0a"x
  src = src || "      this._transport = factory.connect(this._url, protos, events);" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "    get url() { return this._url; }" || "0a"x
  src = src || "    get readyState() { return this._readyState; }" || "0a"x
  src = src || "    get protocol() { return this._protocol; }" || "0a"x
  src = src || "    get extensions() { return this._extensions; }" || "0a"x
  src = src || "    get bufferedAmount() { return this._bufferedAmount; }" || "0a"x
  src = src || "    get binaryType() { return this._binaryType; }" || "0a"x
  src = src || "    set binaryType(v) { if (v === 'blob' || v === 'arraybuffer') this._binaryType = v; }" || "0a"x
  src = src || "    send(data) {" || "0a"x
  src = src || "      if (this._readyState === 0) throw new DOMException('WebSocket is still CONNECTING', 'InvalidStateError');" || "0a"x
  src = src || "      if (this._readyState !== 1) return;" || "0a"x
  src = src || "      if (typeof data === 'string') { this._transport.sendData(data); return; }" || "0a"x
  src = src || "      if (data instanceof ArrayBuffer) { this._transport.sendData(new Uint8Array(data)); return; }" || "0a"x
  src = src || "      if (ArrayBuffer.isView(data)) { this._transport.sendData(new Uint8Array(data.buffer, data.byteOffset, data.byteLength)); return; }" || "0a"x
  src = src || "      if (typeof Blob !== 'undefined' && data instanceof Blob) { const self = this; data.arrayBuffer().then(function(buf) { if (self._readyState === 1) self._transport.send(new Uint8Array(buf)); }); return; }" || "0a"x
  src = src || "      this._transport.sendData(String(data));" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "    close(code, reason) {" || "0a"x
  src = src || "      if (this._readyState === 3) return;" || "0a"x
  src = src || "      if (code !== undefined && code !== 1000 && (code < 3000 || code > 4999)) throw new DOMException('Invalid WebSocket close code', 'InvalidAccessError');" || "0a"x
  src = src || "      this._readyState = 2;" || "0a"x
  src = src || "      this._transport.close(code === undefined ? 1000 : code, reason === undefined ? '' : String(reason));" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  WebSocket.CONNECTING = 0; WebSocket.OPEN = 1; WebSocket.CLOSING = 2; WebSocket.CLOSED = 3;" || "0a"x
  src = src || "  WebSocket.prototype.CONNECTING = 0; WebSocket.prototype.OPEN = 1; WebSocket.prototype.CLOSING = 2; WebSocket.prototype.CLOSED = 3;" || "0a"x
  src = src || "  exports.WebSocket = WebSocket;" || "0a"x
  /* ---- Storage ---- */
  src = src || "  class Storage {" || "0a"x
  src = src || "    constructor(name) { this._name = name; this._map = new Map(); }" || "0a"x
  src = src || "    _host() { return globalThis['__rexxmasStorage_' + this._name] || null; }" || "0a"x
  src = src || "    get length() { const h = this._host(); return h ? h.storageKeys().length : this._map.size; }" || "0a"x
  src = src || "    key(i) { const h = this._host(); const keys = h ? h.storageKeys() : Array.from(this._map.keys()); i = Math.floor(Number(i)); return (i >= 0 && i < keys.length) ? String(keys[i]) : null; }" || "0a"x
  src = src || "    getItem(k) { k = String(k); const h = this._host(); if (h) { const v = h.storageGet(k); return (v === null || v === undefined) ? null : String(v); } return this._map.has(k) ? this._map.get(k) : null; }" || "0a"x
  src = src || "    setItem(k, v) { k = String(k); v = String(v); const h = this._host(); if (h) { h.storageSet(k, v); return; } this._map.set(k, v); }" || "0a"x
  src = src || "    removeItem(k) { k = String(k); const h = this._host(); if (h) { h.storageRemove(k); return; } this._map.delete(k); }" || "0a"x
  src = src || "    clear() { const h = this._host(); if (h) { h.storageClear(); return; } this._map.clear(); }" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  function storageProxy(storage) {" || "0a"x
  src = src || "    return new Proxy(storage, {" || "0a"x
  src = src || "      get: function(t, p) { if (typeof p === 'string' && !(p in t)) { const v = t.getItem(p); return v === null ? undefined : v; } const v = t[p]; return typeof v === 'function' ? v.bind(t) : v; }," || "0a"x
  src = src || "      set: function(t, p, v) { if (typeof p === 'string' && !(p in t)) { t.setItem(p, v); return true; } t[p] = v; return true; }," || "0a"x
  src = src || "      deleteProperty: function(t, p) { if (typeof p === 'string' && !(p in t)) t.removeItem(p); return true; }," || "0a"x
  src = src || "      has: function(t, p) { if (typeof p === 'string' && !(p in t)) return t.getItem(p) !== null; return p in t; }" || "0a"x
  src = src || "    });" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  exports.Storage = Storage;" || "0a"x
  src = src || "  exports.localStorage = storageProxy(new Storage('local'));" || "0a"x
  src = src || "  exports.sessionStorage = storageProxy(new Storage('session'));" || "0a"x
  /* ---- crypto.subtle.digest ---- */
  src = src || .JSExtra~digestSource
  src = src || .JSExtra~unicodeSource
  src = src || "  return exports;" || "0a"x
  src = src || "})();" || "0a"x
  return src

::method digestSource class unguarded
  src = ""
  src = src || "  const PRIMES = [2,3,5,7,11,13,17,19,23,29,31,37,41,43,47,53,59,61,67,71,73,79,83,89,97,101,103,107,109,113,127,131,137,139,149,151,157,163,167,173,179,181,191,193,197,199,211,223,227,229,233,239,241,251,257,263,269,271,277,281,283,293,307,311,313,317,331,337,347,349,353,359,367,373,379,383,389,397,401,409];" || "0a"x
  src = src || "  function iroot(n, k) { /* floor k-th root of BigInt n */" || "0a"x
  src = src || "    if (n < 2n) return n;" || "0a"x
  src = src || "    let bits = 0n; let t = n; while (t > 0n) { bits++; t >>= 1n; }" || "0a"x
  src = src || "    let x = 1n << ((bits + BigInt(k) - 1n) / BigInt(k) + 1n);" || "0a"x
  src = src || "    const kk = BigInt(k);" || "0a"x
  src = src || "    while (true) { const y = ((kk - 1n) * x + n / (x ** (kk - 1n))) / kk; if (y >= x) break; x = y; }" || "0a"x
  src = src || "    while (x ** kk > n) x--; while ((x + 1n) ** kk <= n) x++;" || "0a"x
  src = src || "    return x;" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  function fracRoot(p, k, bits) { const scaled = iroot(BigInt(p) << BigInt(bits * k), k); return scaled & ((1n << BigInt(bits)) - 1n); }" || "0a"x
  src = src || "  function rotr32(x, n) { return ((x >>> n) | (x << (32 - n))) >>> 0; }" || "0a"x
  src = src || "  function sha256(bytes) {" || "0a"x
  src = src || "    const K = PRIMES.slice(0, 64).map(function(p) { return Number(fracRoot(p, 3, 32)); });" || "0a"x
  src = src || "    let H = PRIMES.slice(0, 8).map(function(p) { return Number(fracRoot(p, 2, 32)); });" || "0a"x
  src = src || "    const ml = bytes.length; const total = Math.ceil((ml + 9) / 64) * 64;" || "0a"x
  src = src || "    const msg = new Uint8Array(total); msg.set(bytes); msg[ml] = 0x80;" || "0a"x
  src = src || "    const dv = new DataView(msg.buffer); dv.setUint32(total - 4, ml * 8); dv.setUint32(total - 8, Math.floor(ml / 536870912));" || "0a"x
  src = src || "    const w = new Array(64);" || "0a"x
  src = src || "    for (let off = 0; off < total; off += 64) {" || "0a"x
  src = src || "      for (let i = 0; i < 16; i++) w[i] = dv.getUint32(off + i * 4);" || "0a"x
  src = src || "      for (let i = 16; i < 64; i++) { const s0 = rotr32(w[i-15],7) ^ rotr32(w[i-15],18) ^ (w[i-15] >>> 3); const s1 = rotr32(w[i-2],17) ^ rotr32(w[i-2],19) ^ (w[i-2] >>> 10); w[i] = (w[i-16] + s0 + w[i-7] + s1) >>> 0; }" || "0a"x
  src = src || "      let a=H[0],b=H[1],c=H[2],d=H[3],e=H[4],f=H[5],g=H[6],h=H[7];" || "0a"x
  src = src || "      for (let i = 0; i < 64; i++) {" || "0a"x
  src = src || "        const S1 = rotr32(e,6) ^ rotr32(e,11) ^ rotr32(e,25); const ch = (e & f) ^ (~e & g);" || "0a"x
  src = src || "        const t1 = (h + S1 + ch + K[i] + w[i]) >>> 0;" || "0a"x
  src = src || "        const S0 = rotr32(a,2) ^ rotr32(a,13) ^ rotr32(a,22); const maj = (a & b) ^ (a & c) ^ (b & c);" || "0a"x
  src = src || "        const t2 = (S0 + maj) >>> 0;" || "0a"x
  src = src || "        h=g; g=f; f=e; e=(d+t1)>>>0; d=c; c=b; b=a; a=(t1+t2)>>>0;" || "0a"x
  src = src || "      }" || "0a"x
  src = src || "      H = [(H[0]+a)>>>0,(H[1]+b)>>>0,(H[2]+c)>>>0,(H[3]+d)>>>0,(H[4]+e)>>>0,(H[5]+f)>>>0,(H[6]+g)>>>0,(H[7]+h)>>>0];" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "    const out = new Uint8Array(32); const odv = new DataView(out.buffer);" || "0a"x
  src = src || "    H.forEach(function(v, i) { odv.setUint32(i * 4, v); }); return out;" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  function sha512(bytes, outLen, hStart) {" || "0a"x
  src = src || "    const MASK = (1n << 64n) - 1n;" || "0a"x
  src = src || "    const K = PRIMES.slice(0, 80).map(function(p) { return fracRoot(p, 3, 64); });" || "0a"x
  src = src || "    let H = PRIMES.slice(hStart, hStart + 8).map(function(p) { return fracRoot(p, 2, 64); });" || "0a"x
  src = src || "    const rotr = function(x, n) { const nn = BigInt(n); return ((x >> nn) | (x << (64n - nn))) & MASK; };" || "0a"x
  src = src || "    const ml = bytes.length; const total = Math.ceil((ml + 17) / 128) * 128;" || "0a"x
  src = src || "    const msg = new Uint8Array(total); msg.set(bytes); msg[ml] = 0x80;" || "0a"x
  src = src || "    const dv = new DataView(msg.buffer);" || "0a"x
  src = src || "    dv.setBigUint64(total - 8, BigInt(ml) * 8n);" || "0a"x
  src = src || "    const w = new Array(80);" || "0a"x
  src = src || "    for (let off = 0; off < total; off += 128) {" || "0a"x
  src = src || "      for (let i = 0; i < 16; i++) w[i] = dv.getBigUint64(off + i * 8);" || "0a"x
  src = src || "      for (let i = 16; i < 80; i++) { const s0 = rotr(w[i-15],1) ^ rotr(w[i-15],8) ^ (w[i-15] >> 7n); const s1 = rotr(w[i-2],19) ^ rotr(w[i-2],61) ^ (w[i-2] >> 6n); w[i] = (w[i-16] + s0 + w[i-7] + s1) & MASK; }" || "0a"x
  src = src || "      let a=H[0],b=H[1],c=H[2],d=H[3],e=H[4],f=H[5],g=H[6],h=H[7];" || "0a"x
  src = src || "      for (let i = 0; i < 80; i++) {" || "0a"x
  src = src || "        const S1 = rotr(e,14) ^ rotr(e,18) ^ rotr(e,41); const ch = (e & f) ^ (~e & MASK & g);" || "0a"x
  src = src || "        const t1 = (h + S1 + ch + K[i] + w[i]) & MASK;" || "0a"x
  src = src || "        const S0 = rotr(a,28) ^ rotr(a,34) ^ rotr(a,39); const maj = (a & b) ^ (a & c) ^ (b & c);" || "0a"x
  src = src || "        const t2 = (S0 + maj) & MASK;" || "0a"x
  src = src || "        h=g; g=f; f=e; e=(d+t1)&MASK; d=c; c=b; b=a; a=(t1+t2)&MASK;" || "0a"x
  src = src || "      }" || "0a"x
  src = src || "      H = H.map(function(v, i) { return (v + [a,b,c,d,e,f,g,h][i]) & MASK; });" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "    const out = new Uint8Array(64); const odv = new DataView(out.buffer);" || "0a"x
  src = src || "    H.forEach(function(v, i) { odv.setBigUint64(i * 8, v); }); return out.slice(0, outLen);" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  function sha1(bytes) {" || "0a"x
  src = src || "    let h0=0x67452301,h1=0xEFCDAB89,h2=0x98BADCFE,h3=0x10325476,h4=0xC3D2E1F0;" || "0a"x
  src = src || "    const ml = bytes.length; const total = Math.ceil((ml + 9) / 64) * 64;" || "0a"x
  src = src || "    const msg = new Uint8Array(total); msg.set(bytes); msg[ml] = 0x80;" || "0a"x
  src = src || "    const dv = new DataView(msg.buffer); dv.setUint32(total - 4, ml * 8);" || "0a"x
  src = src || "    const w = new Array(80); const rotl = function(x, n) { return ((x << n) | (x >>> (32 - n))) >>> 0; };" || "0a"x
  src = src || "    for (let off = 0; off < total; off += 64) {" || "0a"x
  src = src || "      for (let i = 0; i < 16; i++) w[i] = dv.getUint32(off + i * 4);" || "0a"x
  src = src || "      for (let i = 16; i < 80; i++) w[i] = rotl(w[i-3] ^ w[i-8] ^ w[i-14] ^ w[i-16], 1);" || "0a"x
  src = src || "      let a=h0,b=h1,c=h2,d=h3,e=h4;" || "0a"x
  src = src || "      for (let i = 0; i < 80; i++) {" || "0a"x
  src = src || "        let f, k;" || "0a"x
  src = src || "        if (i < 20) { f = (b & c) | (~b & d); k = 0x5A827999; }" || "0a"x
  src = src || "        else if (i < 40) { f = b ^ c ^ d; k = 0x6ED9EBA1; }" || "0a"x
  src = src || "        else if (i < 60) { f = (b & c) | (b & d) | (c & d); k = 0x8F1BBCDC; }" || "0a"x
  src = src || "        else { f = b ^ c ^ d; k = 0xCA62C1D6; }" || "0a"x
  src = src || "        const tmp = (rotl(a,5) + f + e + k + w[i]) >>> 0;" || "0a"x
  src = src || "        e=d; d=c; c=rotl(b,30); b=a; a=tmp;" || "0a"x
  src = src || "      }" || "0a"x
  src = src || "      h0=(h0+a)>>>0; h1=(h1+b)>>>0; h2=(h2+c)>>>0; h3=(h3+d)>>>0; h4=(h4+e)>>>0;" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "    const out = new Uint8Array(20); const odv = new DataView(out.buffer);" || "0a"x
  src = src || "    [h0,h1,h2,h3,h4].forEach(function(v, i) { odv.setUint32(i * 4, v); }); return out;" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  const nativeDigest = (typeof __rexxmasDigestNative === 'function') ? __rexxmasDigestNative : null;" || "0a"x
  src = src || "  class SubtleCrypto {" || "0a"x
  src = src || "    digest(algorithm, data) {" || "0a"x
  src = src || "      const name = String(typeof algorithm === 'string' ? algorithm : (algorithm && algorithm.name)).toUpperCase();" || "0a"x
  src = src || "      let bytes;" || "0a"x
  src = src || "      if (data instanceof ArrayBuffer) bytes = new Uint8Array(data);" || "0a"x
  src = src || "      else if (ArrayBuffer.isView(data)) bytes = new Uint8Array(data.buffer, data.byteOffset, data.byteLength);" || "0a"x
  src = src || "      else return Promise.reject(new TypeError('digest data must be a BufferSource'));" || "0a"x
  src = src || "      let out;" || "0a"x
  src = src || "      try {" || "0a"x
  src = src || "        if (nativeDigest) { const accelerated = nativeDigest(name, bytes); if (accelerated) return Promise.resolve(accelerated.buffer.slice(accelerated.byteOffset, accelerated.byteOffset + accelerated.byteLength)); }" || "0a"x
  src = src || "        if (name === 'SHA-256') out = sha256(bytes);" || "0a"x
  src = src || "        else if (name === 'SHA-512') out = sha512(bytes, 64, 0);" || "0a"x
  src = src || "        else if (name === 'SHA-384') out = sha512(bytes, 48, 8);" || "0a"x
  src = src || "        else if (name === 'SHA-1') out = sha1(bytes);" || "0a"x
  src = src || "        else return Promise.reject(new DOMException('Unsupported digest algorithm: ' + name, 'NotSupportedError'));" || "0a"x
  src = src || "      } catch (e) { return Promise.reject(e); }" || "0a"x
  src = src || "      return Promise.resolve(out.buffer.slice(out.byteOffset, out.byteOffset + out.byteLength));" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  exports.SubtleCrypto = SubtleCrypto;" || "0a"x
  src = src || "  if (typeof crypto !== 'undefined') crypto.subtle = new SubtleCrypto();" || "0a"x
  return src

/* Unicode correctness over the byte-string model: strings hold
   UTF-8 bytes, length/indices are byte offsets (deviation from
   UTF-16 code units, stated in README). These helpers decode
   code points from the bytes so iteration, codePointAt,
   fromCodePoint, slice/at boundaries, normalize, Segmenter and
   locale case behave correctly for Greek/Cyrillic/Turkish text. */
::method unicodeSource class unguarded
  src = ""
  src = src || "  function utf8DecodeAt(str, i) {" || "0a"x
  src = src || "    const b0 = str.charCodeAt(i);" || "0a"x
  src = src || "    if (b0 < 0x80) return {cp: b0, len: 1};" || "0a"x
  src = src || "    let need = 0, cp = 0;" || "0a"x
  src = src || "    if ((b0 & 0xE0) === 0xC0) { need = 1; cp = b0 & 0x1F; }" || "0a"x
  src = src || "    else if ((b0 & 0xF0) === 0xE0) { need = 2; cp = b0 & 0x0F; }" || "0a"x
  src = src || "    else if ((b0 & 0xF8) === 0xF0) { need = 3; cp = b0 & 0x07; }" || "0a"x
  src = src || "    else return {cp: b0, len: 1};" || "0a"x
  src = src || "    for (let k = 1; k <= need; k++) {" || "0a"x
  src = src || "      if (i + k >= str.length) return {cp: b0, len: 1};" || "0a"x
  src = src || "      const bx = str.charCodeAt(i + k);" || "0a"x
  src = src || "      if ((bx & 0xC0) !== 0x80) return {cp: b0, len: 1};" || "0a"x
  src = src || "      cp = (cp << 6) | (bx & 0x3F);" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "    return {cp: cp, len: need + 1};" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  function utf8Encode(cp) {" || "0a"x
  src = src || "    if (cp < 0x80) return String.fromCharCode(cp);" || "0a"x
  src = src || "    if (cp < 0x800) return String.fromCharCode(0xC0 | (cp >> 6), 0x80 | (cp & 0x3F));" || "0a"x
  src = src || "    if (cp < 0x10000) return String.fromCharCode(0xE0 | (cp >> 12), 0x80 | ((cp >> 6) & 0x3F), 0x80 | (cp & 0x3F));" || "0a"x
  src = src || "    return String.fromCharCode(0xF0 | (cp >> 18), 0x80 | ((cp >> 12) & 0x3F), 0x80 | ((cp >> 6) & 0x3F), 0x80 | (cp & 0x3F));" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  function codePoints(str) { const out = []; let i = 0; while (i < str.length) { const d = utf8DecodeAt(str, i); out.push({cp: d.cp, index: i, len: d.len, str: str.slice(i, i + d.len)}); i += d.len; } return out; }" || "0a"x
  src = src || "  function snapForward(str, i) { if (i <= 0) return 0; if (i >= str.length) return str.length; let j = i; while (j < str.length && (str.charCodeAt(j) & 0xC0) === 0x80) j++; return j; }" || "0a"x
  src = src || "  function snapBack(str, i) { if (i <= 0) return 0; if (i > str.length) i = str.length; let j = i; while (j > 0 && j < str.length && (str.charCodeAt(j) & 0xC0) === 0x80) j--; if (j === str.length) { let k = j - 1; while (k > 0 && (str.charCodeAt(k) & 0xC0) === 0x80) k--; return k; } return j; }" || "0a"x
  src = src || "  String.prototype.codePointAt = function(pos) { const s = String(this); pos = Math.floor(Number(pos)) || 0; if (pos < 0 || pos >= s.length) return undefined; return utf8DecodeAt(s, snapBack(s, pos)).cp; };" || "0a"x
  src = src || "  String.fromCodePoint = function() { let out = ''; for (let i = 0; i < arguments.length; i++) { const cp = Number(arguments[i]); if (!Number.isInteger(cp) || cp < 0 || cp > 0x10FFFF) throw new RangeError('Invalid code point ' + arguments[i]); out += utf8Encode(cp); } return out; };" || "0a"x
  src = src || "  String.prototype[Symbol.iterator] = function() { const cps = codePoints(String(this)); let i = 0; return { next: function() { return i < cps.length ? {value: cps[i++].str, done: false} : {value: undefined, done: true}; }, [Symbol.iterator]: function() { return this; } }; };" || "0a"x
  src = src || "  const origSlice = String.prototype.slice;" || "0a"x
  src = src || "  String.prototype.slice = function(start, end) { const s = String(this); let a = start === undefined ? 0 : Math.floor(Number(start)) || 0; let b = end === undefined ? s.length : Math.floor(Number(end)) || 0; if (a < 0) a = Math.max(s.length + a, 0); if (b < 0) b = Math.max(s.length + b, 0); a = snapForward(s, Math.min(a, s.length)); b = snapForward(s, Math.min(b, s.length)); return origSlice.call(s, a, b); };" || "0a"x
  src = src || "  String.prototype.at = function(i) { const s = String(this); i = Math.floor(Number(i)) || 0; if (i < 0) { const cps = codePoints(s); const idx = cps.length + i; return (idx >= 0 && idx < cps.length) ? cps[idx].str : undefined; } if (i >= s.length) return undefined; const at = snapBack(s, i); const d = utf8DecodeAt(s, at); return s.slice(at, at + d.len); };" || "0a"x
  src = src || "  function padImpl(s, target, pad, atStart) { s = String(s); target = Math.floor(Number(target)) || 0; if (s.length >= target) return s; pad = pad === undefined ? ' ' : String(pad); if (pad === '') return s; let fill = ''; while (fill.length < target - s.length) fill += pad; fill = fill.slice(0, snapBack(fill, target - s.length) || (target - s.length)); while (fill.length < target - s.length) fill += ' '; return atStart ? fill + s : s + fill; }" || "0a"x
  src = src || "  String.prototype.padStart = function(target, pad) { return padImpl(this, target, pad, true); };" || "0a"x
  src = src || "  String.prototype.padEnd = function(target, pad) { return padImpl(this, target, pad, false); };" || "0a"x
  /* case mapping */
  src = src || "  function mapCase(str, upper, locale) {" || "0a"x
  src = src || "    const tr = locale && /^tr|^az/i.test(String(locale));" || "0a"x
  src = src || "    const cps = codePoints(String(str)); let out = '';" || "0a"x
  src = src || "    for (let idx = 0; idx < cps.length; idx++) {" || "0a"x
  src = src || "      let cp = cps[idx].cp;" || "0a"x
  src = src || "      if (upper) {" || "0a"x
  src = src || "        if (tr && cp === 0x69) { out += utf8Encode(0x130); continue; }" || "0a"x
  src = src || "        if (cp === 0x131) { out += 'I'; continue; }" || "0a"x
  src = src || "        if (cp === 0xDF) { out += 'SS'; continue; }" || "0a"x
  src = src || "        if (cp >= 0x61 && cp <= 0x7A) cp -= 0x20;" || "0a"x
  src = src || "        else if (cp >= 0xE0 && cp <= 0xFE && cp !== 0xF7) cp -= 0x20;" || "0a"x
  src = src || "        else if (cp >= 0x3B1 && cp <= 0x3C1) cp -= 0x20;" || "0a"x
  src = src || "        else if (cp >= 0x3C3 && cp <= 0x3CB) cp -= 0x20;" || "0a"x
  src = src || "        else if (cp === 0x3C2) cp = 0x3A3;" || "0a"x
  src = src || "        else if (cp >= 0x430 && cp <= 0x44F) cp -= 0x20;" || "0a"x
  src = src || "        else if (cp >= 0x450 && cp <= 0x45F) cp -= 0x50;" || "0a"x
  src = src || "        else if (cp === 0xFF) cp = 0x178;" || "0a"x
  src = src || "        else if (cp === 0x153) cp = 0x152;" || "0a"x
  src = src || "      } else {" || "0a"x
  src = src || "        if (tr && cp === 0x49) { out += utf8Encode(0x131); continue; }" || "0a"x
  src = src || "        if (cp === 0x130) { out += tr ? 'i' : 'i' + utf8Encode(0x307); continue; }" || "0a"x
  src = src || "        if (cp >= 0x41 && cp <= 0x5A) cp += 0x20;" || "0a"x
  src = src || "        else if (cp >= 0xC0 && cp <= 0xDE && cp !== 0xD7) cp += 0x20;" || "0a"x
  src = src || "        else if (cp >= 0x391 && cp <= 0x3A1) cp += 0x20;" || "0a"x
  src = src || "        else if (cp >= 0x3A3 && cp <= 0x3AB) { cp += 0x20; if (cp === 0x3C3) { const next = cps[idx + 1]; const prev = cps[idx - 1]; const isLetter = function(c) { return c && ((c.cp >= 0x391 && c.cp <= 0x3CB) || (c.cp >= 0x41 && c.cp <= 0x7A)); }; if (isLetter(prev) && !isLetter(next)) cp = 0x3C2; } }" || "0a"x
  src = src || "        else if (cp >= 0x410 && cp <= 0x42F) cp += 0x20;" || "0a"x
  src = src || "        else if (cp >= 0x400 && cp <= 0x40F) cp += 0x50;" || "0a"x
  src = src || "        else if (cp === 0x178) cp = 0xFF;" || "0a"x
  src = src || "        else if (cp === 0x152) cp = 0x153;" || "0a"x
  src = src || "      }" || "0a"x
  src = src || "      out += utf8Encode(cp);" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "    return out;" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  String.prototype.toUpperCase = function() { return mapCase(this, true, null); };" || "0a"x
  src = src || "  String.prototype.toLowerCase = function() { return mapCase(this, false, null); };" || "0a"x
  src = src || "  String.prototype.toLocaleUpperCase = function(locale) { return mapCase(this, true, locale); };" || "0a"x
  src = src || "  String.prototype.toLocaleLowerCase = function(locale) { return mapCase(this, false, locale); };" || "0a"x
  /* normalize: decomposition/composition for Latin-1 + Greek tonos */
  src = src || "  const DECOMP = {};" || "0a"x
  src = src || "  (function() {" || "0a"x
  src = src || "    const marks = [0x300,0x301,0x302,0x303,0x308,0x30A];" || "0a"x
  src = src || "    const bases = [[0x41,6],[0x45,4],[0x49,4],[0x4F,6],[0x55,4],[0x61,6],[0x65,4],[0x69,4],[0x6F,6],[0x75,4]];" || "0a"x
  src = src || "    let start = 0xC0;" || "0a"x
  src = src || "    const starts = [0xC0,0xC8,0xCC,0xD2,0xD9,0xE0,0xE8,0xEC,0xF2,0xF9];" || "0a"x
  src = src || "    bases.forEach(function(pair, bi) { for (let k = 0; k < pair[1]; k++) { const mark = (pair[0] === 0x41 || pair[0] === 0x61 || pair[0] === 0x4F || pair[0] === 0x6F) ? marks[k] : [0x300,0x301,0x302,0x308][k]; DECOMP[starts[bi] + k] = [pair[0], mark]; } });" || "0a"x
  src = src || "    DECOMP[0xC7] = [0x43, 0x327]; DECOMP[0xE7] = [0x63, 0x327];" || "0a"x
  src = src || "    DECOMP[0xD1] = [0x4E, 0x303]; DECOMP[0xF1] = [0x6E, 0x303];" || "0a"x
  src = src || "    DECOMP[0xDD] = [0x59, 0x301]; DECOMP[0xFD] = [0x79, 0x301]; DECOMP[0xFF] = [0x79, 0x308];" || "0a"x
  src = src || "    DECOMP[0x178] = [0x59, 0x308];" || "0a"x
  src = src || "    const greek = [[0x386,0x391],[0x388,0x395],[0x389,0x397],[0x38A,0x399],[0x38C,0x39F],[0x38E,0x3A5],[0x38F,0x3A9],[0x3AC,0x3B1],[0x3AD,0x3B5],[0x3AE,0x3B7],[0x3AF,0x3B9],[0x3CC,0x3BF],[0x3CD,0x3C5],[0x3CE,0x3C9]];" || "0a"x
  src = src || "    greek.forEach(function(p) { DECOMP[p[0]] = [p[1], 0x301]; });" || "0a"x
  src = src || "    DECOMP[0x390] = [0x3CA, 0x301]; DECOMP[0x3B0] = [0x3CB, 0x301];" || "0a"x
  src = src || "    DECOMP[0x3CA] = [0x3B9, 0x308]; DECOMP[0x3CB] = [0x3C5, 0x308];" || "0a"x
  src = src || "    DECOMP[0x3AA] = [0x399, 0x308]; DECOMP[0x3AB] = [0x3A5, 0x308];" || "0a"x
  src = src || "    DECOMP[0x130] = [0x69, 0x307];" || "0a"x
  src = src || "  })();" || "0a"x
  src = src || "  function decomposeCps(cps) { const out = []; cps.forEach(function(c) { if (DECOMP[c.cp]) { DECOMP[c.cp].forEach(function(p) { if (DECOMP[p]) decomposeCps([{cp: p}]).forEach(function(x) { out.push(x); }); else out.push(p); }); } else out.push(c.cp); }); return out; }" || "0a"x
  src = src || "  String.prototype.normalize = function(form) {" || "0a"x
  src = src || "    form = form === undefined ? 'NFC' : String(form);" || "0a"x
  src = src || "    if (['NFC','NFD','NFKC','NFKD'].indexOf(form) < 0) throw new RangeError('Invalid normalization form: ' + form);" || "0a"x
  src = src || "    let cps = decomposeCps(codePoints(String(this)));" || "0a"x
  src = src || "    if (form === 'NFD' || form === 'NFKD') return cps.map(utf8Encode).join('');" || "0a"x
  src = src || "    const COMPOSE = {}; Object.keys(DECOMP).forEach(function(k) { const d = DECOMP[k]; if (!DECOMP[d[0]]) COMPOSE[d[0] + ',' + d[1]] = Number(k); });" || "0a"x
  src = src || "    const out = [];" || "0a"x
  src = src || "    cps.forEach(function(cp) { if (out.length && COMPOSE[out[out.length - 1] + ',' + cp]) out[out.length - 1] = COMPOSE[out[out.length - 1] + ',' + cp]; else out.push(cp); });" || "0a"x
  src = src || "    return out.map(utf8Encode).join('');" || "0a"x
  src = src || "  };" || "0a"x
  /* Intl.Segmenter */
  src = src || "  function isCombining(cp) { return (cp >= 0x300 && cp <= 0x36F) || (cp >= 0x1AB0 && cp <= 0x1AFF) || (cp >= 0x1DC0 && cp <= 0x1DFF) || (cp >= 0x20D0 && cp <= 0x20FF) || (cp >= 0xFE00 && cp <= 0xFE0F) || (cp >= 0xFE20 && cp <= 0xFE2F) || (cp >= 0x1F3FB && cp <= 0x1F3FF); }" || "0a"x
  src = src || "  function isWordCp(cp) { return (cp >= 0x30 && cp <= 0x39) || (cp >= 0x41 && cp <= 0x5A) || (cp >= 0x61 && cp <= 0x7A) || cp === 0x5F || (cp >= 0xC0 && cp <= 0x2FF && cp !== 0xD7 && cp !== 0xF7) || (cp >= 0x370 && cp <= 0x1FFF) || (cp >= 0x3040 && cp <= 0x30FF) || (cp >= 0x3400 && cp <= 0x9FFF) || (cp >= 0xAC00 && cp <= 0xD7AF); }" || "0a"x
  src = src || "  class Segmenter {" || "0a"x
  src = src || "    constructor(locale, options) { options = options || {}; this._locale = locale === undefined ? 'en-GB' : String(locale); this._granularity = options.granularity || 'grapheme'; if (['grapheme','word','sentence'].indexOf(this._granularity) < 0) throw new RangeError('Invalid granularity: ' + this._granularity); }" || "0a"x
  src = src || "    resolvedOptions() { return {locale: this._locale, granularity: this._granularity}; }" || "0a"x
  src = src || "    segment(input) {" || "0a"x
  src = src || "      const str = String(input); const cps = codePoints(str); const segs = [];" || "0a"x
  src = src || "      if (this._granularity === 'word') {" || "0a"x
  src = src || "        let i = 0;" || "0a"x
  src = src || "        while (i < cps.length) { const word = isWordCp(cps[i].cp); let j = i + 1; if (word) { while (j < cps.length && (isWordCp(cps[j].cp) || isCombining(cps[j].cp))) j++; } else if (cps[i].cp === 0x20 || cps[i].cp === 0x9 || cps[i].cp === 0xA) { while (j < cps.length && (cps[j].cp === 0x20 || cps[j].cp === 0x9 || cps[j].cp === 0xA)) j++; } const seg = cps.slice(i, j).map(function(c) { return c.str; }).join(''); segs.push({segment: seg, index: cps[i].index, isWordLike: word}); i = j; }" || "0a"x
  src = src || "      } else if (this._granularity === 'sentence') {" || "0a"x
  src = src || "        let start = 0;" || "0a"x
  src = src || "        for (let i = 0; i < cps.length; i++) { if ('.!?'.indexOf(cps[i].str) >= 0) { let j = i + 1; while (j < cps.length && cps[j].cp === 0x20) j++; const seg = cps.slice(start, j).map(function(c) { return c.str; }).join(''); segs.push({segment: seg, index: cps[start].index}); start = j; i = j - 1; } }" || "0a"x
  src = src || "        if (start < cps.length) segs.push({segment: cps.slice(start).map(function(c) { return c.str; }).join(''), index: cps[start].index});" || "0a"x
  src = src || "      } else {" || "0a"x
  src = src || "        let i = 0;" || "0a"x
  src = src || "        while (i < cps.length) { let j = i + 1;" || "0a"x
  src = src || "          if (cps[i].cp >= 0x1F1E6 && cps[i].cp <= 0x1F1FF && j < cps.length && cps[j].cp >= 0x1F1E6 && cps[j].cp <= 0x1F1FF) j++;" || "0a"x
  src = src || "          while (j < cps.length && (isCombining(cps[j].cp) || cps[j].cp === 0x200D)) { const zwj = cps[j].cp === 0x200D; j++; if (zwj && j < cps.length) j++; }" || "0a"x
  src = src || "          segs.push({segment: cps.slice(i, j).map(function(c) { return c.str; }).join(''), index: cps[i].index}); i = j; }" || "0a"x
  src = src || "      }" || "0a"x
  src = src || "      const result = { containing: function(idx) { idx = Math.floor(Number(idx)) || 0; for (let k = 0; k < segs.length; k++) { if (idx >= segs[k].index && idx < segs[k].index + segs[k].segment.length) return segs[k]; } return undefined; } };" || "0a"x
  src = src || "      result[Symbol.iterator] = function() { let i = 0; return { next: function() { return i < segs.length ? {value: segs[i++], done: false} : {value: undefined, done: true}; } }; };" || "0a"x
  src = src || "      return result;" || "0a"x
  src = src || "    }" || "0a"x
  src = src || "  }" || "0a"x
  src = src || "  if (typeof Intl !== 'undefined' && !Intl.Segmenter) Intl.Segmenter = Segmenter;" || "0a"x
  return src
