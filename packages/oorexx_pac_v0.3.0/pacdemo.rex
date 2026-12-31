/*----------------------------------------------------------------------------*/
/*                                                                            */
/* Copyright (c) 2026 Tom Dyer. All rights reserved.                          */
/*                                                                            */
/* This program and the accompanying materials are made available under       */
/* the terms of the Common Public License v1.0 which accompanies this         */
/* distribution. A copy is also available at the following address:           */
/* https://www.oorexx.org/license.html                                        */
/*                                                                            */
/* Redistribution and use in source and binary forms, with or                 */
/* without modification, are permitted provided that the following            */
/* conditions are met:                                                        */
/*                                                                            */
/* Redistributions of source code must retain the above copyright             */
/* notice, this list of conditions and the following disclaimer.              */
/* Redistributions in binary form must reproduce the above copyright          */
/* notice, this list of conditions and the following disclaimer in            */
/* the documentation and/or other materials provided with the distribution.   */
/*                                                                            */
/* Neither the name of Rexx Language Association nor the names                */
/* of its contributors may be used to endorse or promote products             */
/* derived from this software without specific prior written permission.      */
/*                                                                            */
/* THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS        */
/* "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT          */
/* LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS          */
/* FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT   */
/* OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,      */
/* SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED   */
/* TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA,        */
/* OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY     */
/* OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING    */
/* NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS         */
/* SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.               */
/*                                                                            */
/*----------------------------------------------------------------------------*/
/* pacdemo.rex - shows pac.cls choosing proxies, and refusing to loop         */
/*                                                                            */
/* Architecture and direction: Tom Dyer                                       */
/* Code: Claude (Opus 5.6). Gap list for 0.2.0: Josep Maria Blasco            */
/*                                                                            */
/* Run:  rexx pacdemo.rex                                                     */
/* It opens no connection: names are looked up in a small table below.        */
/* Ends with 0 if every check passes, or with 1.                              */

signal on syntax name failed
demo = .Demo~new
say "pac.cls" .PacScript~module_version "("  || .PacScript~module_lastChanged || ")"

demo~heading("1. A company's proxy file: arrays, a Map, switch, regular expressions, loops")
pac = .PacScript~new(.resources~company~makeString, .DemoResolver~new)
demo~answer(pac, "http://intranet/", "intranet", "DIRECT")
demo~answer(pac, "https://mail.corp.example/", "mail.corp.example", "DIRECT")
demo~answer(pac, "https://db7.lab.example/", "db7.lab.example", "PROXY lab-proxy.example:8080")
demo~answer(pac, "https://printer.example/", "printer.example", "DIRECT")
demo~answer(pac, "http://10.1.2.3/", "10.1.2.3", "DIRECT")
demo~answer(pac, "https://cdn.video.example/", "cdn.video.example", "PROXY media.example:3128; DIRECT")
demo~answer(pac, "ftp://files.example/", "files.example", "PROXY ftp-proxy.example:2121")
demo~answer(pac, "https://www.example.org/", "www.example.org", "PROXY p1.example:8080; PROXY p2.example:8080")

demo~heading("2. Every way to loop for ever is refused when the file is loaded")
demo~refused("while (true)", "while (true) {}", "PAC-LOOP")
demo~refused("do ... while", "do { } while (true);", "PAC-LOOP")
demo~refused("for (;;)", "for (;;) {}", "PAC-LOOP")
demo~refused("arrow function", "var f = x => x(x); f(f);", "PAC-UNSUPPORTED")
demo~refused("function value", "var f = FindProxyForURL; f(url, host);", "PAC-UNSUPPORTED")
demo~refused("recursion", "return FindProxyForURL(url, host);", "PAC-LOOP")
demo~refused("recursion, two", "return a(); } function a() { return b(); } function b() { return a();", "PAC-LOOP")
demo~refused("eval", "eval('while(true){}');", "PAC-UNSUPPORTED")
demo~refused("timer", "setTimeout('x', 0);", "PAC-UNSUPPORTED")
demo~refused("regex load bomb", "/" || "(?:"~copies(15) || "){255}"~copies(15) || "/.test(host);", "PAC-LIMIT")

demo~heading("3. A loop that cheats on its counter or its bound is stopped on that pass")
demo~stopped("counter reset", "for (var i = 0; i < 5; i++) { i = 0; }", "PAC-LOOP")
demo~stopped("bound moves", "var n = 5; for (var i = 0; i < n; i++) { n++; }", "PAC-LOOP")
demo~stopped("reset by a call", "for (k = 0; k < 5; k++) { r(); } } function r() { k = 0;", "PAC-LOOP")

-- since 0.3.0 such a for is not refused at load: the cap of 1,000 passes ends it
demo~stopped("for, no step", "for (var i = 0; i < 5; ) {}", "PAC-LOOP")
demo~stopped("for, wrong way", "for (var i = 0; i < 5; i--) {}", "PAC-LOOP")
demo~stopped("list grows", "var a = [1]; for (var x of a) a.push(x);", "PAC-LOOP")
demo~stopped("length grows", "var a = [1]; for (var i = 0; i < a.length; i++) a.push(i);", "PAC-LOOP")
demo~stopped("hidden by try", "try { for (var i = 0; i < 9; i++) i = 0; } catch (e) {} return 'DIRECT';", "PAC-LOOP")

demo~heading("4. Finite but greedy: ended by the work, string or lookup limits")
demo~stopped("1e9 passes", "for (var i = 0; i < 1000000000; i++) {}", "PAC-LIMIT")
demo~stopped("nested loops", "for (var i=0;i<9999;i++) for (var j=0;j<9999;j++) for (var k=0;k<9999;k++) {}", "PAC-LIMIT")
demo~stopped("doubling string", "var s = 'x'; for (var i = 0; i < 99; i++) s += s;", "PAC-LIMIT")
demo~finishes("runaway regex", "if (/^(a+)+$/.test('" || "a"~copies(200) || "!')) return 'PROXY a:1'; return 'DIRECT';", "DIRECT")

demo~heading("5. Computed names are not looked up, and no error turns into DIRECT")
demo~stopped("computed name", "dnsResolve(host + '.leak.example'); return 'DIRECT';", "PAC-DNS")
demo~stopped("own address", "isResolvable(myIpAddress() + '.leak.example'); return 'DIRECT';", "PAC-DNS")
demo~stopped("no answer", "if (false) return 'DIRECT';", "PAC-RUN")
demo~stopped("not a proxy", "return 'WHATEVER x';", "PAC-RUN")

demo~heading("6. New in 0.2.0")
demo~finishes("IPv6 network", "return isInNetEx('v6.example', '2001:db8::/32') ? 'PROXY six:1' : 'DIRECT';", "PROXY six:1")
demo~finishes("sortIpAddressList", "return sortIpAddressList('10.2.3.9;::1;9.9.9.9') == '::1;9.9.9.9;10.2.3.9' ? 'PROXY y:1' : 'DIRECT';", "PROXY y:1")
demo~finishes("array filled", "var a = new Array(); a[0] = 'p'; a.push('q'); return 'PROXY ' + a.join('-') + ':1';", "PROXY p-q:1")
demo~finishes("assign in if", "var ip; if ((ip = dnsResolve(host)) != null) return 'PROXY ' + ip + ':1'; return 'DIRECT';", "PROXY 192.0.2.10:1")
demo~finishes("match groups", "var m = url.match(/^(\w+):..([^\/]+)/); return 'PROXY ' + m[2] + ':1';", "PROXY www.example.org:1")
demo~finishes("replace, flag g", "return 'PROXY ' + host.replace(/\./g, '-') + ':1';", "PROXY www-example-org:1")
demo~finishes("step 2, two starts", "var t = 0; for (var i = 0, n = 10; i < n; i += 2) t += i; return 'PROXY p:' + t;", "PROXY p:20")
demo~finishes("hash of the host", "var h = 0; for (var i = 0; i < host.length; i++) h = ((h << 5) - h + host.charCodeAt(i)) | 0; return 'PROXY p' + (h & 1) + ':1';", "PROXY p")
demo~finishes("try and typeof", "try { if (typeof nope == 'undefined') null.x; } catch (e) { return 'PROXY c:1'; }", "PROXY c:1")
demo~finishes("unknown part", "return 'QUIC q:1; PROXY p:1';", "PROXY p:1")
demo~finishes("empty answer", "return '';", "DIRECT")

demo~heading("New in 0.3.0")
demo~finishes("while", "var i = 0; while (i < 1000) i++; return 'PROXY p:' + i;", "PROXY p:1000")
demo~stopped("while, pass 1001", "var i = 0; while (i < 1001) i++; return 'DIRECT';", "PAC-LOOP")
demo~finishes("do ... while", "var i = 0; do { i++; } while (i < 3); return 'PROXY p:' + i;", "PROXY p:3")
demo~finishes("for (;;) with break", "var i = 0; for (;;) { if (++i == 3) break; } return 'PROXY p:' + i;", "PROXY p:3")
demo~finishes("Math", "return 'PROXY p:' + Math.max(Math.floor(2.5), Math.round(3.5), 1);", "PROXY p:4")
demo~finishes("hasOwnProperty.call", "var t = {a: 1}; return Object.prototype.hasOwnProperty.call(t, 'a') ? 'PROXY y:1' : 'DIRECT';", "PROXY y:1")
demo~finishes("hexadecimal", "return '0xff' == 255 && parseInt('0x1f') == 31 ? 'PROXY y:1' : 'DIRECT';", "PROXY y:1")
demo~finishes("typeof (name)", "return typeof(nope) == 'undefined' ? 'PROXY y:1' : 'DIRECT';", "PROXY y:1")
demo~finishes("for in over a Map", "var n = 0; for (var k in new Map([[1, 2]])) n++; return 'PROXY p:' + n;", "PROXY p:0")
demo~refused("0.1 + 0.2", "return 0.1 + 0.2 == 0.3 ? 'PROXY y:1' : 'DIRECT';", "PAC-UNSUPPORTED")

demo~heading("7. 20,000 hosts in one list, the last one asked for")
names = .array~new
do i = 1 to 20000
  names~append('"h' || i || '.big.example"')
end
big = "var hosts = [" || names~toString("L", ",") || "];" -
      "function FindProxyForURL(url, host) {" -
      "for (var i = 0; i < hosts.length; i++) { if (host == hosts[i]) return 'DIRECT'; }" -
      "return 'PROXY p:1'; }"
call time "R"
pac = .PacScript~new(big)
say "  loaded in" time("E")~format(, 2) "seconds"
demo~answer(pac, "https://h20000.big.example/", "h20000.big.example", "DIRECT")

exit demo~summary

failed:
  say "The demo itself failed: rc" rc "line" sigl condition("C") condition("D")
  say condition("O")~message
  exit 1

::requires "pac.cls"

/*----------------------------------------------------------------------------*/
::class DemoResolver                                 -- stands in for ooSockets' own
::method module_version class
  return "0.2.0"
::method module_lastChanged class
  return "2026-12-25"
::method init
  expose table
  table = .stringTable~new
  table["printer.example"] = "10.20.30.40"
  table["www.example.org"] = "192.0.2.10"
::method dnsResolve
  expose table
  use strict arg name
  return table[name]                                 -- .nil: no such name
::method dnsResolveEx                                -- IPv4 and IPv6; an Array
  use strict arg name
  if name == "v6.example" then return .array~of("2001:db8::5")
  return self~dnsResolve(name)
::method myIpAddress
  return "10.9.8.7"

/*----------------------------------------------------------------------------*/
::class Demo
::method module_version class
  return "0.2.0"
::method module_lastChanged class
  return "2026-12-25"

::method init
  expose passed bad
  passed = 0; bad = 0

::method heading
  use strict arg text
  say
  say text

::method result private
  expose passed bad
  use strict arg ok, name, text, seconds
  if ok then do
    passed += 1; mark = "ok  "
  end
  else do
    bad += 1; mark = "FAIL"
  end
  say " " mark name~left(20) seconds~format(3, 3)"s " text

::method answer
  use strict arg pac, url, host, expected
  call time "R"
  got = pac~findProxy(url, host)
  self~result(got == expected, host, got, time("E"))

-- the message of the error that a script gives, at load or at run, or its answer
::method try private
  use strict arg body, expected
  signal on syntax name caught
  stage = "at load"
  pac = .PacScript~new("function FindProxyForURL(url, host) {" body "}", .DemoResolver~new)
  stage = "at run"
  pac~maxSteps = 100000                              -- a small limit: a quick demo
  return .array~of("answer", pac~findProxy("https://www.example.org/", "www.example.org"))
caught:                                              -- expected here: shown by the caller
  return .array~of(stage, condition("O")~additional[1])   -- "PAC-...: ..."

::method refused
  use strict arg name, body, kind
  self~check(name, body, kind, "at load")
::method stopped
  use strict arg name, body, kind
  self~check(name, body, kind, "at run")
::method finishes
  use strict arg name, body, expected
  self~check(name, body, expected, "answer")

::method check private
  use strict arg name, body, start, stage
  call time "R"
  r = self~try(body, start)
  seconds = time("E")
  ok = (r[1] == stage)
  if ok then ok = r[2]~abbrev(start)
  self~result(ok, name, r[1]":" r[2], seconds)

::method summary
  expose passed bad
  say
  say passed "passed," bad "failed"
  return bad > 0

/*----------------------------------------------------------------------------*/
::resource company
// The kind of file that companies serve
var OFFICE = "PROXY p1.example:8080; PROXY p2.example:8080";
var direct = [".corp.example", ".local"];
const media = new Map([["cdn.video.example", true], ["img.video.example", true]]);

function endsWithAny(host, list) {
  for (var i = 0; i < list.length; i++) {
    if (dnsDomainIs(host, list[i])) return true;
  }
  return false;
}

function FindProxyForURL(url, host) {
  host = host.toLowerCase();
  if (isPlainHostName(host) || endsWithAny(host, direct)) return "DIRECT";
  if (/^db\d+\.lab\.example$/i.test(host)) return "PROXY lab-proxy.example:8080";
  if (media.has(host)) return "PROXY media.example:3128; DIRECT";
  switch (url.substring(0, url.indexOf(":"))) {
    case "ftp":
      return "PROXY ftp-proxy.example:2121";
    case "http":
    case "https":
      break;
    default:
      return "DIRECT";
  }
  for (const net of [["10.0.0.0", "255.0.0.0"], ["192.168.0.0", "255.255.0.0"]]) {
    if (isInNet(host, net[0], net[1])) return "DIRECT";
  }
  return OFFICE;
}
::END
