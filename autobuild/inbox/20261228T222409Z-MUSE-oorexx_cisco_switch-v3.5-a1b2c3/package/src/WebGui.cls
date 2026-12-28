/* WebGui.cls - web GUI stub v2.1. No actual web server.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   HttpRequest object to switch endpoint returns status/body. */
::class HttpRequest public
::method init
  expose method path user pass body
  use arg method, path, user, pass, body
  if method = "" then method = "GET"
  if path = "" then path = "/"
::method method; expose method; return method
::method path; expose path; return path
::method user; expose user; return user
::method pass; expose pass; return pass
::method body; expose body; return body
::class WebGuiStub public
::method init
  expose httpEnabled httpsEnabled authMode certTicks javaPlugin -
    expressSetup asdmPreview
  httpEnabled = .false; httpsEnabled = .false
  authMode = "local"; certTicks = 0; javaPlugin = .false
  expressSetup = .false; asdmPreview = .false
::method setHttp; expose httpEnabled; use arg httpEnabled
::method setHttps
  expose httpsEnabled certTicks; use arg httpsEnabled, sw
  if httpsEnabled then do
    certTicks = 30
    if sw \= .nil then do i = 1 to 30; sw~advanceTick; end
    return "ip http secure-server self-signed cert generated CPU spike 30 ticks"
  end
  return "ip http secure-server disabled"
::method setAuth; expose authMode; use arg authMode
::method setJavaPlugin; expose javaPlugin; use arg javaPlugin
::method handle
  use arg pat, toks, sw
  select
    when pat = "ip http server" then do
      self~setHttp(.true); return "ip http server Enabled (stub, no real server)"
    end
    when pat = "no ip http server" then do
      self~setHttp(.false); return ""
    end
    when pat = "ip http secure-server" then return self~setHttps(.true, sw)
    when pat = "ip http authentication *" then do
      self~setAuth(toks[4]); return "ip http authentication" toks[4]
    end
    otherwise return "% WebGui unhandled" pat
  end
::method handleRequest
  expose httpEnabled httpsEnabled authMode javaPlugin
  use arg req, sw
  if \httpEnabled, \httpsEnabled then -
    return "503 GUI disabled (CLI: ip http server not enabled)"
  if req~path = "/java" | req~path~pos("sdm") > 0 then do
    if \javaPlugin then -
      return "404 Java plugin required (CLI says Enabled)"
  end
  if authMode = "aaa", sw~aaaModule = .nil then -
    return "401 GUI authentication aaa mismatch: AAA module/server absent, cannot login GUI"
  if authMode = "local", req~user = "" then -
    return "401 GUI login required (authentication local)"
  if req~method = "POST", req~path = "/config" then do
    block = "! GUI-generated ugly CLI block" || "0a"x || req~body
    sw~record("CLI [gui:"req~user"]" block)
    sw~applyGuiBlock(req~body)
    return "200 GUI change applied; ugly CLI block journalled as GUI session"
  end
  return "200 Express Setup / Device Manager stub body-token"
::method expressSetupWipe
  use arg sw
  sw~applyGuiBlock("hostname Switch")
  return "% Express Setup MODE button: config wiped, management 10.0.0.1/24"
::method generatedAclParse
  use arg text
  if text~pos("SDM_") > 0 | text~pos("CCP_") > 0 then -
    return "% Refuse parse hand-edited CCP/SDM generated ACL names (SDM_/CCP_)"
  return "parse ok"
::method asdmPreview
  use arg cmd
  return "ASDM preview commands:" cmd "(not applied until Send)"
