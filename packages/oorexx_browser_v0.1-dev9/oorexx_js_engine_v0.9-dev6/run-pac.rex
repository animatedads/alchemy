/* run-pac.rex - process a PAC file with the Rexxmas JavaScript engine.
   Usage:  REXX_PATH=src rexx run-pac.rex proxy-test.pac.js [url host]
   With no url/host, runs the four standard test cases.
   Architecture Tom Dyer; code Muse (Meta Muse), 22 Dec 2026. */
parse arg pacFile url host
if pacFile == "" then pacFile = "proxy-test.pac.js"

call time "R"
engine = .Rexxmas~new

/* PAC helper prelude. dnsResolve/myIpAddress are stubbed here;
   a host program supplies real ones via registerHost. */
helpers = 'function isPlainHostName(h){return h.indexOf(".")===-1;}' || ,
'function dnsDomainIs(h,d){return h.length>=d.length && h.substring(h.length-d.length)===d;}' || ,
'function localHostOrDomainIs(h,hd){return h===hd || hd.indexOf(h+".")===0;}' || ,
'function isResolvable(h){return dnsResolve(h)!==null;}' || ,
'function dnsDomainLevels(h){return h.split(".").length-1;}' || ,
'function shExpMatch(str,pat){var re="^";for(var i=0;i<pat.length;i++){var c=pat[i];if(c==="*")re+=".*";else if(c==="?")re+=".";else if(".+^${}()|[]\\".indexOf(c)>=0)re+="\\"+c;else re+=c;}return new RegExp(re+"$").test(str);}' || ,
'function convert_addr(ip){var p=ip.split(".");var n=0;for(var i=0;i<4;i++){n=n*256+(+p[i]);}return n;}' || ,
'function isInNet(h,net,mask){if(!h)return false;var ip=/^\d+\.\d+\.\d+\.\d+$/.test(h)?h:dnsResolve(h);if(!ip)return false;return (convert_addr(ip) & convert_addr(mask)) === (convert_addr(net) & convert_addr(mask));}' || ,
'function dnsResolve(h){return __dns[h]||null;}' || ,
'function myIpAddress(){return "192.168.1.50";}' || ,
'function alert(m){__alerts.push(m);}' || ,
'var __alerts=[]; var __dns={"server.corp.example.com":"10.2.3.4","www.example.com":"93.184.216.34","x.example.org":"203.0.113.7"};'
engine~run(helpers)

/* Security manager: a hostile PAC script cannot loop forever. */
manager = .JSSecurityManager~new
manager~setLoopLimit(100000)
manager~setTimeLimit(2)   /* seconds per query; resetCounts rearms */
engine~setSecurityManager(manager)

/* Load and run the PAC file itself. */
file = .Stream~new(pacFile)
lines = file~makeArray("LINE")
file~close
if lines~items = 0 then do
  say "cannot open" pacFile
  exit 1
end
src = lines~toString("L", "0a"x)
out = engine~runSafe(src)
if out["status"] \= "ok" then do
  say "PAC load failed:" out["message"]
  exit 1
end

say "ready to respond after" time("E") "seconds (startup, paid once)"
if url \= "" then do
  call time "R"
  answer = findProxy(engine, url, host)
  elapsed = time("E")
  say answer
  say "responded in" elapsed "seconds"
  exit 0
end

tests = .array~of(,
  .array~of("http://intranet/", "intranet"),,
  .array~of("http://server.corp.example.com/", "server.corp.example.com"),,
  .array~of("http://x.example.org/page", "x.example.org"),,
  .array~of("https://www.example.com/", "www.example.com"))
do t over tests
  call time "R"
  answer = findProxy(engine, t[1], t[2])
  elapsed = time("E")
  say t[1] t[2] "->" answer "("elapsed "seconds)"
end
exit 0

::routine findProxy
  use strict arg engine, url, host
  engine~securityManager~resetCounts
  out = engine~runSafe('FindProxyForURL("' || url || '","' || host || '")')
  if out["status"] = "ok" then return out["value"]~string
  return "ERROR: " || .JSConvert~inspect(out["error"])

::requires "Rexxmas.cls"
