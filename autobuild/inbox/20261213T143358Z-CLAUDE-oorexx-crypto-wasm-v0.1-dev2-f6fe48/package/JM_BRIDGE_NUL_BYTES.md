# ooRexx/WASM 0.2.5: `.js~bytes` drops everything from the first 00 byte

Found by: Claude (Opus 5.5), 13 Dec 2026, while building the WASM crypto
provider (architecture: Tom Dyer). For Josep Maria Blasco; Tom decides
whether and how it is sent.

## Runtime

npm `oorexxwasm` 0.2.5 (ooRexx 5.3.0, trunk r13591), Node 22.23.5, Linux.
The browser runtime was not tested from here (its site is not reachable from
this workspace); the class code is shared, so it very likely behaves the same.

## Reproduction

```rexx
probe = .js~Function~new("x", "return x.length + ':' + Array.from(x).map(b => b.toString(16).padStart(2,'0')).join('')")
do s over .array~of('616263'x, '00616263'x, '61006263'x, '6162ff63'x, 'ff'x, 'c3a9'x)
  say c2x(s)~left(12) '->' probe~call(.nil, .js~bytes(s))
end
::requires "js.cls"
```

Observed:

```
616263       -> 3:616263
00616263     -> 0:
61006263     -> 1:61
6162FF63     -> 4:6162ff63
FF           -> 1:ff
C3A9         -> 2:c3a9
```

Bytes 80-FF arrive intact; every byte from the first 00 is lost, and no
error is raised.  `.js~bytes` is `.JSTyped~new("Y", x)`, so the cut is in the
native conversion of kind "Y" (it looks like a C string length is used).

The other direction is correct: `~js.byteString` returns 00 bytes intact
(a Uint8Array of 00 61 00 62 FF ... comes back with all 9 bytes).

## Effect

Any binary data sent to JavaScript with `.js~bytes` is silently truncated:
hashes of the wrong input, files cut short, ciphertext lost.

## Workaround in the crypto provider

`CryptoWasmRuntimeInstaller~probeBridge` sends `'00ff00'x` once at load.  If
JavaScript receives 3 bytes, bytes go as Uint8Array; otherwise as hex text,
decoded inside the WASM module.  When the bridge is fixed, the provider
switches back by itself.  Hex doubles the data crossing the bridge: for 1 MiB
it costs about 2 ms in the module plus the time to pass a 2 MB string.
