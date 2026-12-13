/*
 * crypto_wasm_loader.js: loads crypto_wasm.wasm into the realm that runs
 * ooRexx (the browser's Web Worker, or Node), for the Rexx class
 * CryptoWasmRuntimeTarget.  It sets globalThis.OoRexxCryptoWasm.
 *
 * Copyright Tom Dyer, Rasen Falcon, Alchemy project, 2026.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
 *
 * Everything here is synchronous: js.cls calls in the worker return at
 * once, so a Rexx method gets its answer without ~await.  The module needs
 * only two WASI imports: random_get (crypto.getRandomValues) and
 * clock_time_get.  Byte inputs arrive as Uint8Array (.js~bytes in Rexx);
 * digests, MACs and signatures come back as lower-case hex strings, other
 * byte results as Uint8Array (~js.byteString in Rexx); null means failure.
 */
(function (g) {
  'use strict';
  let X = null;                       // the module's exports
  const te = new TextEncoder();
  const td = new TextDecoder();
  const HEX = '0123456789abcdef';

  function u8() { return new Uint8Array(X.memory.buffer); }   // fresh: memory may grow


  function imports() {
    return {
      wasi_snapshot_preview1: {
        random_get(ptr, len) {
          const view = new Uint8Array(X.memory.buffer, ptr, len);
          for (let off = 0; off < len; off += 65536)
            g.crypto.getRandomValues(view.subarray(off, Math.min(len, off + 65536)));
          return 0;
        },
        clock_time_get(id, _precision, out) {
          const ms = id === 0 ? Date.now() : g.performance.now();
          new DataView(X.memory.buffer).setBigUint64(out, BigInt(Math.round(ms * 1e6)), true);
          return 0;
        }
      }
    };
  }

  function putBytes(b) {
    const p = X.cw_alloc(b.length);
    u8().set(b, p);
    return p;
  }
  /* A byte input into module memory: [pointer, byte length].  Hex text is
   * copied with the native TextEncoder.encodeInto and decoded in the module. */
  function putIn(v) {
    if (typeof v !== 'string') return [putBytes(v), v.length];
    const p = X.cw_alloc(v.length);
    const r = te.encodeInto(v, u8().subarray(p, p + v.length));
    if (r.written !== v.length || !X.cw_unhex(p, v.length)) { X.cw_free(p); throw new RangeError('not hex'); }
    return [p, v.length >> 1];
  }
  function putText(s) { return putBytes(te.encode(String(s) + '\0')); }
  function hex(p, n) {
    const m = u8();
    let s = '';
    for (let i = 0; i < n; i++) { const v = m[p + i]; s += HEX[v >> 4] + HEX[v & 15]; }
    return s;
  }
  function text(p) {
    const m = u8();
    let e = p;
    while (m[e]) e++;
    return td.decode(m.subarray(p, e));
  }
  /* Runs fn with allocated pointers and frees them all, whatever happens. */
  function using(ptrs, fn) {
    try { return fn(...ptrs); } finally { for (const p of ptrs) X.cw_free(p); }
  }
  const TEXT_CAP = 8192;

  const api = {
    /* bytes: an ArrayBuffer or typed array of crypto_wasm.wasm. */
    load(bytes) {
      if (X) return api.version();
      const module = new WebAssembly.Module(bytes);
      X = new WebAssembly.Instance(module, imports()).exports;
      if (typeof X._initialize === 'function') X._initialize();
      return api.version();
    },
    ready() { return X !== null; },
    /* the bridge probe: the length JavaScript received */
    probeLength(v) { return v.length; },
    version() { return text(X.cw_version()); },

    sha256hex(data) {
      const [d, n] = putIn(data);
      return using([d, X.cw_alloc(32)], (d, o) => X.cw_sha256(d, n, o) ? hex(o, 32) : null);
    },
    sha512hex(data) {
      const [d, n] = putIn(data);
      return using([d, X.cw_alloc(64)], (d, o) => X.cw_sha512(d, n, o) ? hex(o, 64) : null);
    },
    hmacSha512hex(key, msg) {
      const [k, kn] = putIn(key), [m, mn] = putIn(msg);
      return using([k, m, X.cw_alloc(64)], (k, m, o) => X.cw_hmac_sha512(k, kn, m, mn, o) ? hex(o, 64) : null);
    },
    siphash128hex(key16, data) {
      const [k, kn] = putIn(key16), [d, dn] = putIn(data);
      return using([k, d, X.cw_alloc(16)], (k, d, o) => kn === 16 && X.cw_siphash128(k, d, dn, o) ? hex(o, 16) : null);
    },
    chacha20(key32, nonce12, data) {
      const [k, kn] = putIn(key32), [nc, nn] = putIn(nonce12), [d, dn] = putIn(data);
      return using([k, nc, d, X.cw_alloc(dn)], (k, nc, d, o) =>
        kn === 32 && nn === 12 && X.cw_chacha20(k, nc, d, dn, o) ? u8().slice(o, o + dn) : null);
    },

    sha256open() { return X.cw_sha256_open() || null; },
    sha256update(h, data) {
      const [d, n] = putIn(data);
      return using([d], (d) => X.cw_sha256_update(Number(h), d, n) === 1);
    },
    sha256digesthex(h) {
      return using([X.cw_alloc(32)], (o) => X.cw_sha256_digest(Number(h), o) ? hex(o, 32) : null);
    },
    sha256close(h) { if (Number(h)) X.cw_sha256_close(Number(h)); return true; },

    /* public key (32 bytes) then SHA-512 of the seed (64 bytes), as hex. */
    ed25519keypairhex(seed32) {
      const [s, sn] = putIn(seed32);
      return using([s, X.cw_alloc(96)], (s, o) => sn === 32 && X.cw_ed25519_keypair(s, o) ? hex(o, 96) : null);
    },
    ed25519signhex(seed32, msg) {
      const [s, sn] = putIn(seed32), [m, mn] = putIn(msg);
      return using([s, m, X.cw_alloc(64)], (s, m, o) => sn === 32 && X.cw_ed25519_sign(s, m, mn, o) ? hex(o, 64) : null);
    },
    /* "true", "false", or null for an error. */
    ed25519verify(pub32, sig64, msg) {
      const [p, pn] = putIn(pub32), [s, sn] = putIn(sig64), [m, mn] = putIn(msg);
      const rc = using([p, s, m], (p, s, m) => pn === 32 && sn === 64 ? X.cw_ed25519_verify(p, s, m, mn) : 0);
      return rc === 1 ? 'true' : (rc === 0 ? 'false' : null);
    },

    /* RSA arithmetic on decimal text, as the desktop provider does it. */
    rsaKeypair(p, q, e) {
      return using([putText(p), putText(q), putText(e), X.cw_alloc(TEXT_CAP)],
        (P, Q, E, o) => X.cw_rsa_keypair(P, Q, E, o) ? text(o) : null);
    },
    rsaGenerate(e) {
      return using([putText(e), X.cw_alloc(TEXT_CAP)], (E, o) => X.cw_rsa_generate(E, o) ? text(o) : null);
    },
    rsaModexp(b, e, n) {
      return using([putText(b), putText(e), putText(n), X.cw_alloc(TEXT_CAP)],
        (B, E, N, o) => X.cw_rsa_modexp(B, E, N, o) ? text(o) : null);
    },
    rsaEncrypt(plain, e, n) {
      const [pl, pn] = putIn(plain);
      return using([pl, putText(e), putText(n), X.cw_alloc(TEXT_CAP)],
        (P, E, N, o) => X.cw_rsa_encrypt(P, pn, E, N, o) ? text(o) : null);
    },
    rsaDecrypthex(c, d, n) {
      return using([putText(c), putText(d), putText(n), X.cw_alloc(TEXT_CAP)],
        (C, D, N, o) => X.cw_rsa_decrypt(C, D, N, o) ? text(o) : null);
    },

    /* The compatibility functions of crypto_compat.c: packed ASCII in,
     * text (or, for Ed448, 89 raw bytes) out. */
    compatText(name, packed) {
      const fn = X['compat_' + name];
      if (typeof fn !== 'function') return null;
      const b = te.encode(String(packed));
      return using([putBytes(b), X.cw_alloc(TEXT_CAP)], (i, o) => {
        u8()[o] = 0;
        return fn(i, b.length, o) === 1 ? text(o) : null;
      });
    },
    ed448keypairhex(seed57) {
      const [s, sn] = putIn(seed57);
      return using([s, X.cw_alloc(89)], (s, o) => sn === 57 && X.compat_ed448_keypair(s, 57, o) === 1 ? hex(o, 89) : null);
    }
  };
  g.OoRexxCryptoWasm = api;
  if (typeof module === 'object' && module && module.exports) module.exports = api;
})(globalThis);
