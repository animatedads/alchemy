/* Independent known vectors, distinguish actual reference execution and fallback. */
n=0
expected="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
h=.HFGpuReceiptHash~digest("abc")
call check h["DIGEST"]==expected,"known SHA-256"
call check h["PATH"]=="OO_REXX_SHA256","uninstalled facade records fallback"
call check \.HFGpuReceiptHash~install("/no/such/crypto.bridge.json"),"missing definition is not called acceleration"
available=.HFGpuReceiptHash~install
h=.HFGpuReceiptHash~digest("abc")
call check h["DIGEST"]==expected,"configured facade known SHA-256"
if available then do
  call check h["PATH"]=="FOREIGN_OPENSSL_SHA256","broker confirms native provider"
  call time "R"
  h=.HFGpuReceiptHash~digest("00ff"x~copies(131072))
  say "256 KiB hash elapsed seconds" time("E")
  call check h["DIGEST"]=="088045b924dd7ed92b6798832e0f8a748a31e0003d63831c6a947619ddada48d","256 KiB exact binary SHA-256"
  call check h["PATH"]=="FOREIGN_OPENSSL_SHA256","binary digest actually used OpenSSL"
end
else do
  call check h["PATH"]=="OO_REXX_SHA256","no false acceleration on unavailable host"
  say "SKIP: Foreign Runtime unavailable; native fallback qualified only"
end
say "PASS" n "receipt hash assertions"
exit 0

check: procedure expose n
  use strict arg yes,label
  if \yes then do
    say "FAIL:" label
    exit 1
  end
  n+=1
  say "PASS:" label
  return
::requires "HFGpuReceiptHash.cls"
