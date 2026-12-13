// Classic worker, as the ooRexx/WASM runtime's: importScripts, fetch, synchronous instantiate.
importScripts('crypto_wasm_loader.js');
const W = self.OoRexxCryptoWasm;
const h = (s) => s;                      // hex text goes straight in (the Rexx transport)
const t = (s) => new TextEncoder().encode(s);
(async () => {
  const out = [];
  try {
    const buf = await (await fetch('crypto_wasm.wasm')).arrayBuffer();
    const t0 = performance.now();
    out.push('version ' + W.load(buf));
    out.push('load_ms ' + (performance.now() - t0).toFixed(1));
    const chk = (n, got, want) => out.push((got === want ? 'PASS ' : 'FAIL ') + n + (got === want ? '' : ' got=' + got));
    chk('sha256 abc', W.sha256hex(t('abc')), 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
    chk('sha256 hex transport with 00 bytes', W.sha256hex('00610062ff00010203'), '6b7f2d24560b2fc85dfb3d33882e5b6b4e88608c88e04bcd2c4e6cde6fd75640');
    chk('hmac-sha512 rfc4231#1', W.hmacSha512hex(h('0b'.repeat(20)), t('Hi There')), '87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cdedaa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854');
    chk('ed25519 sig rfc8032#1', W.ed25519signhex(h('9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60'), new Uint8Array(0)), 'e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b');
    chk('siphash128 empty', W.siphash128hex(h('000102030405060708090a0b0c0d0e0f'), new Uint8Array(0)), 'a3817f04ba25a8e66df67214c7550293');
    const c = W.chacha20(h('000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f'), h('000000000000004a00000000'), t("Ladies and Gentlemen of the class of '99: If I could offer you only one tip for the future, sunscreen would be it."));
    chk('chacha20 rfc8439', Array.from(c.slice(0, 8)).map(b => b.toString(16).padStart(2, '0')).join(''), '6e2e359a2568f980');
    const g0 = performance.now(); const r = W.rsaGenerate('65537'); const [n, e, d] = r.split('|');
    out.push('rsa2048_generate_ms ' + (performance.now() - g0).toFixed(0));
    chk('rsa round trip (randomness from getRandomValues)', W.rsaDecrypthex(W.rsaEncrypt(t('hello'), e, n), d, n), '68656c6c6f');
    const big = new Uint8Array(1 << 20); for (let i = 0; i < big.length; i++) big[i] = i & 255;
    let s = performance.now(); for (let i = 0; i < 10; i++) W.sha256hex(big); out.push('sha256_1MiB_wasm_ms ' + ((performance.now() - s) / 10).toFixed(2));
    s = performance.now(); for (let i = 0; i < 10; i++) await crypto.subtle.digest('SHA-256', big); out.push('sha256_1MiB_webcrypto_ms ' + ((performance.now() - s) / 10).toFixed(2));
    const small = new Uint8Array(64);
    s = performance.now(); for (let i = 0; i < 2000; i++) W.siphash128hex('000102030405060708090a0b0c0d0e0f', small); out.push('siphash_64B_wasm_us ' + ((performance.now() - s) * 1000 / 2000).toFixed(2));
    s = performance.now(); for (let i = 0; i < 200; i++) W.ed25519signhex('9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60', small); out.push('ed25519_sign_wasm_us ' + ((performance.now() - s) * 1000 / 200).toFixed(1));
  } catch (err) { out.push('ERROR ' + err); }
  postMessage(out);
})();
