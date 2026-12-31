/* choice.rex -- rexx choice/choice.rex MODEL FOLDER     The tools of all six plugins at once; thirty tasks; one call for each, and the first tool
 *  that the model calls is what counts. MODEL dry writes the requests and calls nobody. A task with an answer in FOLDER is not asked again.
 *  Keys and limit as in the long trial: CONVO_KEY_CONF, LEDGER, LIMIT_USD. PLUGIN_DIRS names the six plugin folders, with a colon between.
 *  Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31. */
parse arg model folder .
if folder == "" then do; say "rexx choice/choice.rex MODEL FOLDER"; exit 1; end
L = .AgentLoop; parse source . . me; here = filespec("location", me)
dirs = value("PLUGIN_DIRS", , "ENVIRONMENT")~makeArray(":"); if dirs~items \= 6 then do; say "PLUGIN_DIRS needs six folders"; exit 1; end
tools = ""; do d over dirs; t = L~toolsOf(d"/cornerman.plugin.json"); tools = tools","t~substr(2, t~length - 2); end; tools = "["tools~substr(2)"]"
if model \== "dry" then do
  if pos("haiku-5-5", model) + pos("sonnet-5-6", model) = 0 then do; say "no price is known for" model; exit 1; end
  conf = value("CONVO_KEY_CONF", , "ENVIRONMENT"); ledger = value("LEDGER", , "ENVIRONMENT"); limit = value("LIMIT_USD", , "ENVIRONMENT")
  if conf == "" | ledger == "" | \datatype(limit, "N") then do; say "CONVO_KEY_CONF, LEDGER and LIMIT_USD are needed"; exit 1; end
  if pos("haiku", model) > 0 then r = .array~of(.1, .01, .125, .5); else r = .array~of(2, .1, 2.5, 10)
end
x = SysMkDir(folder); mark = ',"cache_control":{"type":"ephemeral"}'
system = "You help a company with its work. You have the tools of Cornerman. Use the tool that fits the request."
do z over .stream~new(here"tasks.txt")~makeArray
  parse var z id "|" . "|" task "|" .
  w = folder"/"id
  if SysFileExists(w".ans") then iterate
  x = L~put(w".ask", '{"model":'L~str(model)',"max_tokens":2000,"system":[{"type":"text","text":'L~str(system) || mark'}],"tools":'tools',"messages":[{"role":"user","content":'L~str(task)'}]}')
  if model == "dry" then iterate
  spent = 0; do s over L~slurp(ledger)~makeArray; if s~word(1)~dataType("N") then spent = spent + s~word(1); end
  if spent >= limit then do; say id "stopped: the limit of" limit "US dollars is reached"; exit 3; end
  out = .array~new; address system 'curl -s --max-time 120 -K "'conf'" -H "anthropic-version: 2023-06-01" -H "content-type: application/json" --data-binary "@'w'.ask" -o "'w'.tmp" -w "%{http_code}" https://api.anthropic.com/v1/messages' with output using (out)
  if out~items = 0 then do; say id "no answer"; exit 2; end
  if out[out~items] \== "200" then do; say id "HTTP" out[out~items] L~slurp(w".tmp")~left(200); exit 2; end
  u = .json~new~fromJson(L~slurp(w".tmp"))["usage"]; a = u["input_tokens"]; b = num(u["cache_read_input_tokens"]); c = num(u["cache_creation_input_tokens"]); big = 1
  if pos("haiku", model) > 0 & a + b + c > 100000 then big = 5
  cost = big * (a * r[1] + b * r[2] + c * r[3] + u["output_tokens"] * r[4]) / 1000000
  s = .stream~new(ledger); s~open("write append"); s~lineOut(cost id); s~close
  address system "mv" '"'w'.tmp" "'w'.ans"'
  say id "done, USD" cost~format(, 5) "tokens" a + b + c u["output_tokens"]
end
exit 0
num: procedure
  use arg v
  if v == .nil then return 0; return v
::requires "AgentLoop.cls"
