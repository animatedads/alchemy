/* teach_pipe.rex -- test harness only: the Teach server side behind a pipe, one JSON request per line in,
 * "<http status> <json>" per line out, for tests/interop/InteropTest.java (the real Java client).
 * Routes as a door would call them: /teach/pair, /teach/sync, /teach/erase; and test-only operations that
 * stand in for the signed-in web page: /_test/issueCode, /_test/agent, /_test/mcp.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 19 Dec 2026.
 * Usage: rexx tests/with_crypto.rex tests/interop/teach_pipe.rex STOREDIR                               */
numeric digits 20
use arg storeDir
storeDir = storeDir~strip
log = .CmTeachLog~new(storeDir || ".log", .false)
st = .CmTeachStore~new(storeDir, .nil, log)
http = .CmTeachHttp~new(st)
mcp = .CmTeachMcp~new(st)
in = .stream~new("STDIN")
do forever
  line = in~lineIn
  if in~state == "NOTREADY" & line == "" then leave
  if line~strip == "" then iterate
  req = .CmTeachJson~parse(line)
  path = req["path"]
  body = req["body"]
  select
    when path == "/_test/issueCode" then do
      a = st~issueCode(body["account"], body["profile"])
      say 200 .CmTeachJson~write(a)
    end
    when path == "/_test/agent" then do
      d = .Directory~new
      d["token"] = st~issueAgentToken(body["account"])
      say 200 .CmTeachJson~write(d)
    end
    when path == "/_test/mcp" then do
      a = mcp~call(body["token"], body["tool"], body["args"])
      say 200 .CmTeachJson~write(a)
    end
    otherwise do
      r = http~handle("POST", path, .CmTeachJson~text(req["auth"]), .CmTeachJson~write(body))
      say r[1] r[2]
    end
  end
  call lineout "STDOUT"
end
exit 0
::requires "CmTeachMcp.cls"
::requires "CmTeachLog.cls"
