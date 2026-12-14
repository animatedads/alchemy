/* captcha_server.rex -- run the dual-lane CAPTCHA on the estate HTTPS server.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
 *
 * usage: rexx captcha_server.rex CERT KEY PORT STATE_DIR HTTPS_BRIDGE_DIR CRYPTO_DIRECT_BRIDGE_JSON
 */
parse arg cert key port stateDir httpsBridge cryptoBridge
if cryptoBridge = "" then do
  say "usage: rexx captcha_server.rex CERT KEY PORT STATE_DIR HTTPS_BRIDGE_DIR CRYPTO_DIRECT_BRIDGE_JSON"
  exit 2
end
signal on syntax name serverFailed
signal on halt name serverHalted

/* All crypto the package supports goes through Foreign Runtime/OpenSSL. */
installed = .CryptoForeignRuntimeInstaller~install(cryptoBridge)

config = .CaptchaConfig~new
config~stateDir = stateDir
/* the default policy for accounts without their own (e.g. CAPTCHA_POLICY=fiendish) */
if value("CAPTCHA_POLICY", , "ENVIRONMENT") \= "" then config~defaultPolicy = value("CAPTCHA_POLICY", , "ENVIRONMENT")
service = .CaptchaService~new(config)

here = .context~package~name
home = here~left(here~lastPos("/") - 1)
home = home~left(home~lastPos("/") - 1)
app = .CaptchaHttpApplication~new(service, home || "/www/captcha.html", home || "/www/captcha-widget.js")

http = .HttpsServerConfig~new
http~certificateFile = cert
http~privateKeyFile = key
http~port = port
http~bridgeDirectory = httpsBridge
http~maxBodyBytes = 1100000
server = .HttpsServer~new(http)
app~mount(server)
say "CAPTCHA_READY port=" || port "state=" || stateDir "jail=" || service~judge~sandbox~name "module=" || .CaptchaService~module_version
server~serve
exit 0

serverHalted:
  say "CAPTCHA_STOPPING rc=" || rc "sigl=" || sigl condition("C") condition("D")
  if symbol("SERVICE") = "VAR" then service~stop
  if symbol("SERVER") = "VAR" then server~stop
  exit 0

serverFailed:
  say "CAPTCHA_SERVER_FAILED rc=" || rc "sigl=" || sigl condition("C") condition("D")
  if symbol("SERVICE") = "VAR" then service~stop
  exit 3

::requires "CaptchaHttp.cls"
::requires "CryptoForeignRuntimeProvider.cls"
::requires "https_server.cls"
