/* serve.rex -- the desk behind pipes, for client_server.py: one request a line (verb,
 *  path, origin, body in hex), one answer a line (status, headers, body in hex).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-23T12:00:00Z", "t")
do r over .array~of('{"id":"a","rule":"if age < 18 then permitted -> no"}', '{"id":"b","rule":"if age >= 18 and place != \"FR\" then permitted -> yes"}', '{"id":"c","from":"2027-02-01","rule":"if age >= 18 and place = \"FR\" then permitted -> no"}'); e = k~putRule("g", "", r, ""); end
D = '{"endpoint":"checkPermitted","title":"May they buy?","parameters":[{"name":"age","type":"NUMBER","min":0,"max":120,"required":true,"title":"Age in years"},{"name":"place","type":"STRING","values":["UK","FR"]},{"name":"gift","type":"BOOLEAN"}],"groups":["g"],"returns":[{"name":"permitted","type":"STRING","values":["yes","no"]}],"data":{"about":"PEOPLE","effect":"MINOR"},"public":{"sites":["http://127.0.0.1:SHOP"],"results":["permitted"]}}'
e = k~putEndpoint(D~changeStr("SHOP", arg(1)), ""); if e~hasIndex("error") then say .RulesSay~json(e); e = k~release("checkPermitted", "", ""); e = k~promote("checkPermitted", "live", .true, ""); e = k~promote("checkPermitted", "prod", .true, "")
do l over "html python javascript php curl oorexx"~makeArray(" "); say "SNIPPET" l k~snippet("checkPermitted", l)["code"]~c2x; end; say "READY"
do forever
  l = lineIn(); if l == "" then leave; parse var l verb path origin body
  if path~left(12) == "/api/public/" then a = k~publicFor(verb, path, origin, body~x2c)
  else do; x = k~bodyFor(verb, path, body~x2c); a = .array~of(x[1], .array~of(.array~of("content-type", "application/json")), x[2]); end
  h = ""; do y over a[2]; h = h || y[1] || ":" y[2] || "0A"x; end; say a[1] "-" || h~c2x "-" || a[3]~c2x
end
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
