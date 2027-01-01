/* the test server of tests/web, as the host gives it: the same answers as the real one that clang's programs were run against */
::class OcTestWeb public
::method answer
  use strict arg r
  if r["host"] == "127.0.0.1" & r["port"] \== "8099" then do; d = .directory~new; d["error"] = -1004; return d; end
  if r["host"] \== "127.0.0.1" then return .nil
  t = "text/plain; charset=utf-8"; p = r["path"]; nl = "0a"x
  select case p
    when "/hello" then return self~out(200, "hello web", t, .array~of(.array~of("X-Served", "yes")))
    when "/json" then return self~out(200, '{"name":"tea","price":2.35,"tags":["a","b"]}', "application/json")
    when "/echo" then do; s = r["method"] p; if r["query"] \== "" then s = s || "?" || r["query"]; s = s || nl; do k over .array~of("Authorization", "Content-Type", "Cookie", "X-App", "X-Thing"); v = r["headers"][k~lower]; if v \== .nil then s = s || k || ":" v || nl; end; return self~out(200, s || r["body"], t); end
    when "/login" then return self~out(200, "in", t, .array~of(.array~of("Set-Cookie", "sid=abc123; Path=/; HttpOnly"), .array~of("Set-Cookie", "deep=1; Path=/deep")))
    when "/redirect" then return self~out(302, "moved", t, .array~of(.array~of("Location", "/hello")))
    when "/after" then return self~out(303, "", t, .array~of(.array~of("Location", "/echo?after")))
    when "/loop" then return self~out(302, "", t, .array~of(.array~of("Location", "/loop")))
    when "/slow" then do; d = self~out(200, "late", t); d["seconds"] = 3; return d; end
    when "/big" then return self~out(200, .array~of("0123456789"~copies(8000), "0123456789"~copies(12000)), "application/octet-stream")
    when "/empty" then return self~out(204, "", "")
    otherwise return self~out(404, "not here", t)
  end
::method out private
  use strict arg status, body, type, more = (.array~new)
  d = .directory~new; d["status"] = status; h = .array~new; if type \== "" then h~append(.array~of("Content-Type", type)); h~appendAll(more); n = 0; if body~isA(.string) then n = body~length; else do x over body; n = n + x~length; end; h~append(.array~of("Content-Length", n)); d["headers"] = h; d["body"] = body; return d
