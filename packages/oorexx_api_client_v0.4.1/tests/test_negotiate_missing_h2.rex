/* Regression for REQ-00014077: optional h2 missing must not abort TLS init. */
parse arg bridgeDir caFile
cfg=.ApiHttpTransportConfig~new
cfg~bridgeDirectory=bridgeDir
cfg~caFile=caFile
cfg~verifyPeer=.true
cfg~readTimeout=5
cfg~writeTimeout=5
cfg~h2BridgeFile=bridgeDir || "/missing-h2-regression.bridge.json"
cfg~httpVersionPolicy="NEGOTIATE"
gate=.ApiTlsNativeGate~new
gate~closeObject("CTX")
gate~closeObject(.nil)
probe=.CloseProbe~new
gate~closeObject(probe)
gate~closeObject(probe)
if probe~count<>1 then do; say "FAIL native close not exactly once"; exit 1; end
ctx=.ApiTlsClientContext~new(cfg)
if ctx~h2Library\==.nil then do; say "FAIL optional H2 not absent"; exit 2; end
if \ctx~sslContext~hasMethod("closed") then do; say "FAIL TLS context not allocated"; exit 3; end
ctx~close
ctx~close
transport=.ApiHttpsTransport~new(cfg)
do i=1 to 2
  resp=transport~execute(.ApiRequest~new("missing-h2-"i,"GET","https://localhost:18443/hello"))
  if \resp~ok then do; say "FAIL HTTPS" resp~errorCode resp~headers["x-oorexx-transport-detail"]; exit 4; end
  if resp~httpVersion<>"HTTP/1.1" | resp~body<>'{"hello":"world"}' then do; say "FAIL fallback" resp~httpVersion resp~body; exit 5; end
end
resp=transport~execute(.ApiRequest~new("bad-host","GET","https://127.0.0.1:18443/hello"))
if resp~errorCode<>"TLS_HANDSHAKE_FAILED" then do; say "FAIL hostname verification" resp~errorCode; exit 6; end
transport~close
transport~close
cfg~httpVersionPolicy="HTTP2_REQUIRED"
signal on syntax name requiredFailure
transport=.ApiHttpsTransport~new(cfg)
say "FAIL required H2 silently downgraded"
exit 7
requiredFailure:
if pos("HTTP/2 native bridge unavailable",condition("O")~message)=0 then do; say "FAIL wrong required H2 error" condition("O")~message; exit 8; end
say "PASS NEGOTIATE missing h2, repeated HTTPS, hostname refusal, idempotent cleanup, HTTP2_REQUIRED refusal"
exit 0
::class CloseProbe
::attribute closed get
::attribute count get
::method init
  expose closed count
  closed=.false; count=0
::method close
  expose closed count
  closed=.true; count+=1
::requires "ApiHttpTransport.cls"
