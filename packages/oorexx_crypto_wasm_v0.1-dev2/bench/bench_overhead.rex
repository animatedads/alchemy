/* Where the per-call time goes, SHA-256: crypto.cls -> broker -> provider -> js.cls -> WASM.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5). */
wasm = value("CRYPTO_WASM",,"ENVIRONMENT"); loader = value("CRYPTO_WASM_LOADER",,"ENVIRONMENT")
installed = .CryptoWasmRuntimeInstaller~install(wasm, loader)
api = installed["target"]~api
msg = left(xrange("00"x, "ff"x), 64); mb1 = xrange("00"x, "ff"x)~copies(4096)
hexMsg = c2x(msg)
target = installed["target"]; contract = .RuntimeOperationContract~new("crypto.sha256.digest/1", "PURE")
req = .Directory~new; req["data_hex"] = .RuntimeExactBytes~new(msg)
/* WebCrypto gets a ready-made 1 MiB buffer: its transport is not counted */
big = .js~Function~new("n", "const u = new Uint8Array(n); for (let i = 0; i < n; i++) u[i] = i & 255; return u")~call(.nil, 1048576)
call t "empty Rexx loop", "NOP"
call t "js.cls call, JS no-op", "JSNOP"
call t "api~sha256hex(hex), 64 B", "API"
call t "provider invoke, 64 B", "TARGET"
call t "crypto.cls .SHA256 digest, 64 B", "FULL"
call t "WebCrypto subtle.digest ~await, 64 B", "SUBTLE"
call t "WebCrypto ~await, 1 MiB, buffer ready", "SUBTLE1M", 20
call t "WASM provider via crypto.cls, 1 MiB", "FULL1M", 20
call t "c2x of 1 MiB (hex transport cost)", "C2X1M", 20
exit 0
t: procedure expose api msg mb1 hexMsg target contract req big
  use arg label, kind, maxN = 3000
  noop = .js~Function~new("return 0")
  call time "R"; n = 0
  do until n >= maxN | time("E") >= 1
    select
      when kind == "NOP" then nop
      when kind == "JSNOP" then x = noop~call(.nil)
      when kind == "API" then x = api~sha256hex(hexMsg)
      when kind == "TARGET" then x = target~runtimeImplementationInvoke("crypto.sha256.digest/1", req, contract)
      when kind == "FULL" then x = .SHA256~new(msg)~digest
      when kind == "SUBTLE" then x = .js~crypto~subtle~digest("SHA-256", .js~bytes(msg))~await
      when kind == "SUBTLE1M" then x = .js~crypto~subtle~digest("SHA-256", big)~await
      when kind == "FULL1M" then x = .SHA256~new(mb1)~digest
      when kind == "C2X1M" then x = c2x(mb1)
    end
    n = n + 1
  end
  say left(label, 44) right(format(time("E") * 1000000 / n,, 1), 12) "us/call  (n="n")"
  return
::requires "CryptoWasmRuntimeProvider.cls"
