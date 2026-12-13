const fs = require('fs');
const W = require('../js/crypto_wasm_loader.js');
const h = (s) => Uint8Array.from(Buffer.from(s, 'hex'));
const t = (s) => new TextEncoder().encode(s);
console.log('version', W.load(fs.readFileSync(__dirname + '/../native/crypto_wasm.wasm')));
const checks = [
  ['sha256 abc', W.sha256hex(t('abc')), 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'],
  ['sha512 abc', W.sha512hex(t('abc')), 'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f'],
  // RFC 4231 test case 1
  ['hmac-sha512 rfc4231#1', W.hmacSha512hex(h('0b'.repeat(20)), t('Hi There')), '87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cdedaa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854'],
  // RFC 8032 7.1 test 1
  ['ed25519 pub rfc8032#1', W.ed25519keypairhex(h('9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60')).slice(0, 64), 'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a'],
  ['ed25519 sig rfc8032#1', W.ed25519signhex(h('9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60'), new Uint8Array(0)), 'e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b'],
  ['ed25519 verify', W.ed25519verify(h('d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a'), h('e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b'), new Uint8Array(0)), 'true'],
  // RFC 8439 2.4.2: key 00..1f, nonce 000000000000004a00000000, counter 1
  ['chacha20 rfc8439 2.4.2', Buffer.from(W.chacha20(h('000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f'), h('000000000000004a00000000'), t("Ladies and Gentlemen of the class of '99: If I could offer you only one tip for the future, sunscreen would be it."))).toString('hex').slice(0, 64), '6e2e359a2568f98041ba0728dd0d6981e97e7aec1d4360c20a27afccfd9fae0b'],
  // SipHash-2-4-128 reference vector: key 00..0f, message empty
  ['siphash128 empty', W.siphash128hex(h('000102030405060708090a0b0c0d0e0f'), new Uint8Array(0)), 'a3817f04ba25a8e66df67214c7550293'],
];
let bad = 0;
for (const [n, got, want] of checks) { const ok = got === want; if (!ok) bad++; console.log((ok ? 'PASS ' : 'FAIL ') + n + (ok ? '' : ' got=' + got)); }
const s = W.sha256open(); W.sha256update(s, t('a')); W.sha256update(s, t('b'));
const mid = W.sha256digesthex(s); W.sha256update(s, t('c'));
const fin = W.sha256digesthex(s); W.sha256close(s);
const sOk = mid === W.sha256hex(t('ab')) && fin === checks[0][2]; if (!sOk) bad++;
console.log((sOk ? 'PASS' : 'FAIL') + ' sha256 stream non-destructive digest');
const r = W.rsaGenerate('65537'); const [n, e, d] = r.split('|');
const c = W.rsaEncrypt(t('hello'), e, n); const back = W.rsaDecrypthex(c, d, n);
const rOk = back === Buffer.from('hello').toString('hex') && n.length > 600; if (!rOk) bad++;
console.log((rOk ? 'PASS' : 'FAIL') + ' rsa generate/encrypt/decrypt round trip, n digits=' + n.length);
console.log(bad ? 'FAILED ' + bad : 'ALL PASS');
process.exit(bad ? 1 : 0);
