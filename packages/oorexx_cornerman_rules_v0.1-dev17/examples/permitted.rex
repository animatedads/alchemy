/* permitted.rex -- a whole endpoint, from first rule to coverage page.
 *  rexx examples/permitted.rex [page.html]   from the package directory
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg page
k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-23T12:00:00Z", "tom, through claude")
call do_ k~putRule("licensing", "", '{"id":"minors","title":"No sale to minors","source":"House policy 4.1","rule":"if age < 18 then permitted -> no","regions":["UK"],"until":"2027-06-30"}', "first version")
call do_ k~putRule("licensing", "", '{"id":"minors-eu","title":"No sale to minors in the EU","source":"House policy 4.2","rule":"if age < 18 then permitted -> no","regions":["EU"],"from":"2027-02-01"}', "EU launch")
call do_ k~putRule("licensing", "", '{"id":"adults","title":"Adults may buy","source":"House policy 4","rule":"if age >= 18 then permitted -> yes"}', "first version")
call do_ k~putRule("licensing", "", '{"id":"harm","title":"Refer a likely harm","source":"House policy 9","rule":"if harm in (\"likely\", \"highly likely\", \"almost certain\") then permitted -> refer"}', "first version")
call do_ k~putEndpoint('{"endpoint":"checkPermitted","title":"May this sale go ahead?","parameters":[{"name":"age","type":"NUMBER","min":0,"max":120,"whole":true,"required":true},{"name":"place","type":"STRING","required":true},{"name":"note","type":"STRING","title":"What the buyer said"}],"groups":["licensing"],"regions":{"parameter":"place","areas":{"UK":["England","Scotland","Wales"],"EU":["France","Spain"]}},"questions":[{"name":"harm","ask":"How likely is it that the buyer means to harm somebody?","answer":"LIKELIHOOD","sends":["note"],"from":{"kind":"LLM"},"callerMayAnswer":true,"ifNoAnswer":"unlikely"}]}', "first version")
call do_ k~release("checkPermitted", "", "first release"); call do_ k~promote("checkPermitted", "live", .true, "EU gap is known"); call do_ k~promote("checkPermitted", "prod", .false, "go")
do i = 1 to 12; p = word("England Scotland France Wales", i // 4 + 1); a = k~call("checkPermitted", '{"age":' || (12 + i * 3) || ',"place":"' || p || '"}'); end
say .RulesSay~json(k~call("checkPermitted", '{"age":44,"place":"Wales","note":"It is a present"}', '{"harm":"remote chance"}'))
if page \== "" then do; h = k~coverage("checkPermitted", "prod", "", .true); s = .stream~new(page); s~open("write replace"); s~charOut(h["html"]); s~close; say "page:" page; end
exit
do_: use arg r; if r~hasIndex("error") then do; say r["error"] r["detail"]; exit 1; end; say .RulesSay~json(r)~left(160)~strip; return
::requires "RulesDesk.cls"
