/* captcha_site.rex -- operator tool: register the sites that embed the captcha.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
 *
 * usage:
 *   rexx captcha_site.rex STATE_DIR add NAME ORIGIN[,ORIGIN...]
 *   rexx captcha_site.rex STATE_DIR list
 *   rexx captcha_site.rex STATE_DIR remove SITE_KEY
 *   rexx captcha_site.rex STATE_DIR policy SITE_KEY SPEC     (SPEC: gentle | standard | fiendish[;key=value...]; "-" for the default)
 * The secret is printed once by "add" and never stored (only its SHA-256).
 * A running server picks up sites.book changes on its next request.
 */
parse arg stateDir command rest
if stateDir = "" | command = "" then do
  say "usage: rexx captcha_site.rex STATE_DIR add NAME ORIGIN[,ORIGIN...] | list | remove SITE_KEY | policy SITE_KEY SPEC"
  exit 2
end
signal on syntax name siteFailed
/* SHA-256 through Foreign Runtime/OpenSSL; native ooRexx is fallover only */
installed = .CryptoForeignRuntimeInstaller~install(.CryptoForeignRuntimeInstaller~defaultDirectBridge)
call SysMkDir stateDir
book = .CaptchaSiteBook~new(stateDir || "/sites.book")
select
  when command = "add" then do
    /* NAME may contain spaces; the origins list is the last word */
    origins = rest~word(rest~words)
    name = rest~subword(1, rest~words - 1)
    if name = "" then do
      say "usage: rexx captcha_site.rex STATE_DIR add NAME ORIGIN[,ORIGIN...]"
      exit 2
    end
    entropy = .CaptchaEntropy~new
    r = book~add(name, origins, entropy)
    say "SITE_ADDED key=" || r["siteKey"] "name=" || name "origins=" || origins
    say "SITE_SECRET" r["secret"]
    say "Keep the secret in the site's backend only; it is shown once and not stored."
  end
  when command = "list" then do
    do site over book~sites
      if site~policy = "" then p = "(default policy)"
      else p = site~policy
      say site~siteKey site~name site~origins~makeString("L", ",") p
    end
  end
  when command = "remove" then do
    if book~remove(rest~strip) then say "SITE_REMOVED" rest~strip
    else say "SITE_UNKNOWN" rest~strip
  end
  when command = "policy" then do
    parse var rest siteKey spec
    spec = spec~strip
    if spec = "-" then spec = ""
    pol = book~setPolicy(siteKey, spec)
    if pol == .nil then say "SITE_POLICY" siteKey "default"
    else do
      say "SITE_POLICY" siteKey pol~spec
      do n over pol~notes
        say "  note:" n
      end
    end
  end
  otherwise do
    say "unknown command:" command
    exit 2
  end
end
exit 0

siteFailed:
  say "CAPTCHA_SITE_FAILED rc=" || rc "sigl=" || sigl condition("C") condition("D")
  exit 3

::requires "CaptchaSites.cls"
::requires "CryptoForeignRuntimeProvider.cls"
