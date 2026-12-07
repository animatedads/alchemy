/* Local diagnostic; no production secrets and no Autobuilder timing threshold.
 * Each mode must run in its own process. Use identical message/key inputs. */
parse arg mode n
if n == "" then n = 10
if mode == "native" then guard = .ImapNativeCryptoSwitch~install
else if mode \== "reference" then raise syntax 88.900 array("Unknown benchmark mode")
message = "IMAP-MAILBOX-PROOF:"||"abc123"~copies(40)
key = "000102030405060708090a0b0c0d0e0f"
mac = .SipHash128~new("fixture",key)
expected = .SHA256~new(message)~digest
expectedMac = mac~mac(message)
call time "R"
do i = 1 to n
  if .SHA256~new(message)~digest \== expected then raise syntax 88.900 array("Hash mismatch")
end
say mode "SHA256 bytes="message~length "count="n "ms/op="format(time("E")*1000/n,9,3) "digest="expected
call time "R"
do i = 1 to n
  if mac~mac(message) \== expectedMac then raise syntax 88.900 array("MAC mismatch")
end
say mode "SipHash128 bytes="message~length "count="n "ms/op="format(time("E")*1000/n,9,3) "tag="expectedMac
if mode == "native" then do
  seed = "9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60"
  pub = .Ed25519~keypair(seed)["public"]
  sig = .Ed25519~sign(message,seed)
  call time "R"
  do i = 1 to n
    if .Ed25519~sign(message,seed) \== sig then raise syntax 88.900 array("Signature mismatch")
  end
  say mode "Ed25519 sign count="n "ms/op="format(time("E")*1000/n,9,3)
  call time "R"
  do i = 1 to n
    if \ .Ed25519~verify(message,sig,pub) then raise syntax 88.900 array("Signature verification failed")
  end
  say mode "Ed25519 verify count="n "ms/op="format(time("E")*1000/n,9,3)
  guard~target~close
end
exit 0
::requires "ImapNativeCrypto.cls"
