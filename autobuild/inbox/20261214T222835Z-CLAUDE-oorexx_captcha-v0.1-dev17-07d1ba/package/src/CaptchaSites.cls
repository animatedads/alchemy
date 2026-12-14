/* CaptchaSites.cls -- the account is the site that embeds the captcha.
 *
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 14 Dec 2026.
 *
 * A site registers once (operator tool bin/captcha_site.rex) and gets:
 *   siteKey  public; goes in the embed (<div class="rf-captcha" data-site=..>)
 *            and is the account every pass for that site is issued to
 *   secret   shown once; only its SHA-256 is kept; the site's backend sends
 *            it with the visitor's token to /captcha/siteverify
 *   origins  the page origins allowed to run the widget for that site
 * siteverify checks the secret, that the token was issued for this site,
 * and spends the token, so one pass admits one form submission.
 *
 * sites.book, one line per site:  siteKey|name|origin,origin|secretSha256|policy
 * policy (dev16, Tom Dyer: users decide by policy how fiendish the games
 * are, server side): a CaptchaPolicy spec, empty for the server's default.
 */

::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaPolicy.cls"

::class CaptchaSite public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"
::attribute siteKey
::attribute name
::attribute origins
::attribute secretSha256
::attribute policy

::method allowsOrigin
  expose origins
  use strict arg origin
  if origin = "" then return .true
  do allowed over origins
    if allowed == origin then return .true
  end
  return .false


::class CaptchaSiteBook public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"

::method init
  expose file sites
  use strict arg file
  sites = .directory~new
  self~load

::method load
  expose file sites
  sites = .directory~new
  if \SysFileExists(file) then return 0
  s = .stream~new(file)
  s~open("read")
  do while s~lines > 0
    line = s~linein~strip
    if line = "" then iterate
    if line~left(1) = "#" then iterate
    parse var line siteKey "|" name "|" originList "|" secretSha256 "|" policy
    site = .CaptchaSite~new
    site~policy = policy~strip
    site~siteKey = siteKey
    site~name = name
    site~origins = .array~new
    do origin over originList~makeArray(",")
      if origin~strip \= "" then site~origins~append(origin~strip)
    end
    site~secretSha256 = secretSha256~lower
    sites[siteKey] = site
  end
  s~close
  return sites~items

::method save
  expose file sites
  s = .stream~new(file)
  s~open("write replace")
  s~lineout("# siteKey|name|origins|secretSha256|policy -- oorexx_captcha site book")
  do key over sites~allIndexes~sort
    site = sites[key]
    s~lineout(site~siteKey || "|" || site~name || "|" || site~origins~makeString("L", ",") || "|" || site~secretSha256 || "|" || site~policy)
  end
  s~close
  return .true

/* Returns a Directory with siteKey and secret; the secret is not stored. */
::method add
  expose sites
  use strict arg name, originList, entropy
  name = name~strip
  if name = "" | name~pos("|") > 0 then raise syntax 88.900 array("site name required, no '|'")
  origins = .array~new
  do origin over originList~makeArray(",")
    origin = origin~strip
    if origin = "" then iterate
    if origin~left(8) \= "https://" then if origin~left(16) \= "http://localhost" then raise syntax 88.900 array("origin must be https://host[:port]: " || origin)
    if origin~right(1) = "/" then raise syntax 88.900 array("origin has no path or trailing /: " || origin)
    origins~append(origin)
  end
  if origins~items = 0 then raise syntax 88.900 array("at least one origin required")
  site = .CaptchaSite~new
  site~siteKey = "sk_" || entropy~hex(10)
  site~name = name
  site~origins = origins
  secret = "ss_" || entropy~hex(24)
  site~secretSha256 = .SHA256~new(secret)~digest~lower
  site~policy = ""
  sites[site~siteKey] = site
  self~save
  out = .directory~new
  out["siteKey"] = site~siteKey
  out["secret"] = secret
  return out

/* Set a site's policy (a CaptchaPolicy spec; "" for the server default).
 * Returns the policy, normalised; raises syntax 88.900 on a bad spec. */
::method setPolicy
  expose sites
  use strict arg siteKey, spec
  site = sites[siteKey]
  if site == .nil then raise syntax 88.900 array("no site" siteKey)
  spec = spec~strip
  if spec~pos("|") > 0 then raise syntax 88.900 array("a policy has no '|'")
  if spec = "" then do
    site~policy = ""
    self~save
    return .nil
  end
  pol = .CaptchaPolicy~new(spec)
  site~policy = pol~spec
  self~save
  return pol

::method remove
  expose sites
  use strict arg siteKey
  if \sites~hasIndex(siteKey) then return .false
  sites~remove(siteKey)
  self~save
  return .true

::method site
  expose sites
  use strict arg siteKey
  return sites[siteKey]

::method sites
  expose sites
  return sites~allItems

::method checkSecret
  use strict arg siteKey, secret
  site = self~site(siteKey)
  if site == .nil then return .false
  return .CryptoUtils~secureEquals(.SHA256~new(secret)~digest~lower, site~secretSha256)
