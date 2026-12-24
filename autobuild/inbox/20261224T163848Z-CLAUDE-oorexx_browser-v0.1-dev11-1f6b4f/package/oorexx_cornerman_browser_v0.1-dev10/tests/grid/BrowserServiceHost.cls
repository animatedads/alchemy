/* BrowserServiceHost.cls - the MI's side for BrowserService: UmiAccount with its
   transport here, and the page in this MI's µMI. BROWSER_ROOT names the folder of the
   browser's packages, BROWSER_SITE the test site's port. Architecture: Tom Dyer.
   Code: Claude (Opus 5.6), 24 Dec 2026, lane cornerman-browser.            */
::class BrowserServiceHost public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute address get
::method init
  expose account address answer base
  use strict arg open
  root = value("BROWSER_ROOT", , "ENVIRONMENT")
  port = value("BROWSER_SITE", , "ENVIRONMENT")
  work = value("GRID_WORK", , "ENVIRONMENT")
  if work == "" then work = "/tmp"
  base = "http://127.0.0.1:" || port
  rules = .SessionRules~new("site 127.0.0.1" || "0a"x || "private 127.0.0.1:" || port)
  folder = work || "/browser-umi." || SysQueryProcess("PID") || "." || random(1, 999999)
  account = .UmiAccount~new(.UmiHost~new("browser", folder, 64), .UmiBundle~make(root), rules)
  address = open
  answer = .directory~new
  if open \== "" then self~order("fetch", "url", base || open)
::method order private
  expose account answer address base
  use strict arg verb, name = "", value = ""
  args = .directory~new
  if name \== "" then args[name] = value
  answer = account~perform(verb, args)
  if answer["page"]~isA(.Directory) then address = answer["page"]["url"]~changeStr(base, "")
::method do
  expose answer base
  use strict arg request
  parse var request verb rest
  select
    when verb == "FETCH" then self~order("fetch", "url", base || rest)
    when verb == "READ" then self~order("read")
    when verb == "CLICK" then do
      ref = "p0e0"
      if answer["elements"]~isA(.Array) then do e over answer["elements"]
        if e["label"] == rest then ref = e["ref"]
      end
      self~order("click", "ref", ref)
    end
    otherwise return "ERR FETCH, CLICK or READ"
  end
  title = ""
  if answer["page"]~isA(.Directory) then title = answer["page"]["title"]
  return answer["code"] || "|" || title || "|" || answer["screen"]~string~space~left(120)~strip
::requires "UmiBundle.cls"
::requires "UmiAccount.cls"
::requires "UmiHost.cls"
