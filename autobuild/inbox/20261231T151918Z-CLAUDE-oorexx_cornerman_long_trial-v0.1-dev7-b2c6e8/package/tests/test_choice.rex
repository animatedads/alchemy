/* test_choice.rex -- CT01 to CT05: the tasks, the request that would be sent, and the marking. No key, nobody is called.
 *  Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31. */
parse source . . me; base = me~left(me~lastPos("/tests/") - 1); fails = 0
root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT")
P = root"/packages/oorexx_cornerman_"
dirs = P"rules_v0.1-dev28:"P"vat_v0.1-dev12:"P"effects_v0.1-dev8:"P"cases_v0.1-dev6:"P"grounds_v0.1-dev12:"P"sheet_v0.1-dev3"
x = value("PLUGIN_DIRS", dirs, "ENVIRONMENT")
names = .set~new; do d over dirs~makeArray(":"); s = .stream~new(d"/cornerman.plugin.json"); s~open("read"); m = .json~new~fromJson(s~charIn(1, s~chars)); s~close; do t over m["tools"]; names~put(t["name"]); end; end
per. = 0; good = .true; n = 0
do z over .stream~new(base"/choice/tasks.txt")~makeArray
  parse var z id "|" tool "|" task "|" why; n = n + 1; parse var tool p "." .; per.p = per.p + 1
  if \names~hasIndex(tool) | task~pos(tool) > 0 | why == "" then do; good = .false; say "   " id tool; end
end
call ok "CT01 30 tasks, each with a tool that exists and is not named in the task", n = 30 & good
call ok "CT02 five tasks for each of the six plugins", per.["rules"] = 5 & per.["vat"] = 5 & per.["effects"] = 5 & per.["cases"] = 5 & per.["grounds"] = 5 & per.["sheet"] = 5
w = "/tmp/choice-test"SysQueryProcess("PID"); address system 'rexx "'base'/choice/choice.rex" dry "'w'"'
s = .stream~new(w"/C30.ask"); s~open("read"); q = .json~new~fromJson(s~charIn(1, s~chars)); s~close
call ok "CT03 a request carries all" names~items "tools and the task", rc = 0 & q["tools"]~items = names~items & names~items = 92 & q["messages"][1]["content"]~pos("records officer") > 0
call ans "C01", '{"type":"tool_use","name":"rules_call"}'; call ans "C02", '{"type":"tool_use","name":"rules_words"}'; call ans "C03", '{"type":"tool_use","name":"rules_compare"}'
call ans "C04", '{"type":"tool_use","name":"cases_open"}'; call ans "C05", '{"type":"text","text":"no"}'
out = .array~new; address system 'rexx "'base'/choice/mark.rex" "'w'"' with output using (out)
call ok "CT04 each kind of answer is marked", out~items = 31 & out[31] == "CHOICE: RIGHT 1 WORDS 1 PLUGIN 1 WRONG 1 NONE 1 MISSING 25"
address system 'rexx "'base'/choice/choice.rex" claude-opus-5-6 "'w'"' with output using (out)
call ok "CT05 a model without a price is not run", rc = 1
address system 'rm -rf "'w'"'
say "NOT" fails "FAIL"; exit fails > 0
ok: procedure expose fails
  use arg label, good
  if good then say "PASS" label; else do; say "FAIL" label; fails = fails + 1; end
  return
ans: procedure expose w
  use arg id, part
  s = .stream~new(w"/"id".ans"); s~open("write replace"); s~charOut('{"content":['part']}'); s~close; return
::requires "json.cls"
