const fs = require('fs'); const W = require('../js/crypto_wasm_loader.js');
W.load(fs.readFileSync(__dirname + '/../native/crypto_wasm.wasm'));
const u = new Uint8Array(1 << 20); for (let i = 0; i < u.length; i++) u[i] = i & 255;
const hex = Buffer.from(u).toString('hex');
function t(label, fn, n = 20) { fn(); const s = process.hrtime.bigint(); for (let i = 0; i < n; i++) fn(); console.log(label.padEnd(40), (Number(process.hrtime.bigint() - s) / 1e3 / n).toFixed(0).padStart(8), 'us'); }
t('WASM sha256, Uint8Array in', () => W.sha256hex(u));
t('WASM sha256, hex text in (decode+hash)', () => W.sha256hex(hex));
t('node:crypto sha256 (native, ref)', () => require('crypto').createHash('sha256').update(u).digest('hex'));
(async () => { const s = process.hrtime.bigint(); for (let i = 0; i < 20; i++) await crypto.subtle.digest('SHA-256', u); console.log('WebCrypto subtle.digest (await)'.padEnd(40), (Number(process.hrtime.bigint() - s) / 1e3 / 20).toFixed(0).padStart(8), 'us'); })();
