/* FcRosetta.cls -- free-coder: Rosetta Code task statements -> Plan42 (Haiku) -> Python (local 1.3B)
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 18 Dec 2026.
 * Rasen Falcon lane: free-coder.
 *
 * Tom's scope (18 Dec 2026): no grading yet.  For every Rosetta Code task we store
 *   1. the Plan42 specification Claude Haiku writes from the task statement,
 *   2. the Python the local DeepSeek-Coder 1.3B (OpenVINO bridge, Arc GPU) generates from it, and
 *   3. (dev2, Tom) a unittest file the 1.3B writes in a second, separate request.
 * dev2 also records, when the path to plan42c.py is given, what Plan42 makes of Haiku's spec:
 * plan42c --validate (rc 0 valid, rc 4 with the unknown ops: the "needs node X" census) and
 * --compatibility for python3 (native / emulated / unresolved), as the plan42-harvest chat
 * advised (REQ-00012509).  These are records, not grades: nothing is run against the tests.
 *
 * Rosetta Code content is GFDL 1.2.  Only the task statements are read (never the code
 * samples), and the statement text is never stored: a record keeps the task name, its URL
 * and the statement's SHA-256.
 *
 * Reused estate components (nothing here re-implements them):
 *   oorexx_ai_provider_anthropic v0.5   AnthropicMessageClient: key from the Secret Broker,
 *                                       handed to curl on stdin, never on argv or disk
 *   oorexx_ai_provider_openai_compat v0.6  OpenAICompatProviderAdapter for the local bridge
 *   oorexx_plan42_harvest v0.1-dev1     P42hLogging (oorexx_logging v0.7 progress log), P42hHasher
 *                                       (estate crypto, Foreign Runtime), P42hJson, P42hShell
 *                                       (published on main 18 Dec 2026; dev5's copy dropped in dev6)
 *
 * Classes
 *   FcRosettaTask      one task folder: id, URL, statement path
 *   FcRosettaTasks     lists Task/<id>/00-TASK.txt under a RosettaCodeData checkout
 *   FcFence            takes the first fenced code block out of a model reply
 *   FcJsonBrackets     finds the first unbalanced bracket in JSON text, by line and column (dev7)
 *   FcPriceCard        USD per million tokens for the models a run may use; the cost cap's arithmetic (dev8)
 *   FcCreditRun        credit.sh's work: kit check, 5-task check, the four capped runs, status, stop (dev9)
 *   FcCorpusReport     credit.sh report: every run's records combined; best spec per task, gaps, census (dev12)
 *   FcPlan42Writer     Haiku: task statement -> Plan42 JSON text
 *   FcPythonLowerer    local bridge: Plan42 JSON text -> Python text
 *   FcTestWriter       local bridge, second request: Plan42 + Python -> unittest text (dev2)
 *   FcPlan42Check      plan42c.py --validate and --compatibility python3 (dev2)
 *   FcStore            output folder: per-task files, records, index
 *   FcRosettaRun       the run: resume, retries, progress log, totals
 *
 * dev7 (Tom, 18 Dec 2026, after the 5-task trial on his PC):
 *   - JSON repair turn.  Both 15-puzzle specs came back complete (end_turn) but with one closing
 *     brace too many in a long one-line expression.  A reply that is not JSON now gets one repair
 *     request: the bracket diagnosis (FcJsonBrackets, line and column) and the broken text, same
 *     cached system prompt, no task statement.  Both replies are kept (plan42.reply.txt and
 *     plan42.repair.reply.txt); plan42.json is written only from JSON.
 *   - Resume: a stored non-JSON reply is no longer "done".  Without plan42.repair.reply.txt the
 *     run repairs it (no fresh Haiku write); with it, it is kept and not asked again.
 *   - Bridge prompt gate.  The bridge hung (300 s timeouts, then dead for every later request)
 *     on the largest prompt in both trials: 100-prisoners, about 2,400 and 3,100 input tokens.
 *     A bridge request whose estimated prompt is over bridgeMaxPromptTokens (default 2000,
 *     estimate = characters / 2.5; 0 = no gate) is not sent: the record says skipped too_long.
 *
 * dev8 (Tom, 24 Dec 2026: "use a script to generate $90 of plan42" before the API credit expires):
 *   - Spec label.  Plan42 dev20 and later reject a spec whose "spec" label is older than its nodes.
 *     The label now comes from the node specification's own "Version:" line (1.9 on dev26), put
 *     into the system prompt where prompts/plan42_system.txt says {SPEC_LABEL}.
 *   - Any Claude model: haikuModel= names it (claude-haiku-5-5, claude-sonnet-5-5, claude-opus-5-5).
 *   - Cost cap.  FcPriceCard prices every reply from its token counts (Anthropic's published rates,
 *     24 Dec 2026); the run stops before the next task once maxCostUsd is reached.  A model with no
 *     price is refused, because the cap could not work.  The estate catalog's figure is kept as
 *     catalog_cost_usd beside it.
 *   - every=N (every Nth task) and shard=K/N (task i when i mod N = K-1), so several processes
 *     can share the corpus, each with its own output folder.
 *
 * dev9 (Tom, 24 Dec 2026: "one script and one delivery where I can paste in a new api key"):
 *   credit.sh asks for the key (echo off) and runs FcCreditRun: it checks every item of kit, runs
 *   5 tasks on Haiku and stops unless at least one spec passes --validate, then starts the four
 *   capped runs (Haiku $5, Sonnet shard 1/2 $30, Sonnet shard 2/2 $30, Opus every 4th $23) and
 *   records their process ids.  "status" reports each run's tasks, spend and state; "stop" ends them.
 *
 * dev11 (Tom's live run, 24 Dec 2026):
 *   - Thinking.  The API refused thinking {type:between_tools} for Opus 5.5 ("Use
 *     thinking.type.adaptive and to minimize thinking, set output_config.effort to low"); the estate
 *     client's thinkingOff sends between_tools for Sonnet and Opus 5.5 (its rule of 3 Nov 2026).
 *     The writer now asks Sonnet and Opus for adaptive thinking at effort LOW (the client's
 *     thinkingAdaptive); Haiku keeps thinking disabled, which the API accepts.
 *   - Background start.  credit.sh hung after starting the first run: the launcher captured the
 *     output of "nohup ... &", and the background run kept the capture pipe open.  Runs are now
 *     started with no capture; the pid goes to <work>/<run>.pid.  Whether a run is going is
 *     found from the process table (pgrep on its output folder), so a run started any way is seen,
 *     and start leaves a running run alone instead of starting it twice.
 *
 * dev12 (Tom, 24 Dec 2026, while the credit runs ran: "find something else useful to do"):
 *   ./credit.sh report reads every run folder's tasks/<task>/record.json (so it works mid-run) and
 *   writes <work>/corpus/: summary.md (per run: specs, JSON, valid, repaired, failed, cost, cost a
 *   valid spec; coverage by how many runs gave a valid spec), best.jsonl (per task the valid spec
 *   of the first run in preference order: Opus, Sonnet, Haiku), gaps.txt (tasks with no valid
 *   spec in any run, one per line) and census.tsv (every unknown op, capability, field and label
 *   problem from plan42.validate.txt, counted, with the models that used it: what Plan42 lacks).
 *   fc_rosetta.rex taskList=FILE runs only the tasks listed (gaps.txt, for a targeted run).
 *
 * dev13 (Tom, 24 Dec 2026: "we should probably add the capabilities instead"):
 *   Most invalid specs (Haiku's above all) name one or two reasonable capabilities Plan42 lacks
 *   (preferred.math.sqrt, pow, file.rename ...).  Those go to Plan42; the stored specs are then
 *   checked again for nothing: fc_rosetta revalidate=1 re-runs plan42c on a spec that already has
 *   a result (the earlier result is kept in the record as plan42c_before), and ./credit.sh
 *   revalidate does that for every run folder (only the tasks it holds, through taskList), then
 *   writes the corpus report again.  No API call is made.
 *
 * dev14 (Tom's test run of dev13, 27 Dec 2026): dev12's header note named a path with a slash
 *   and an asterisk in it, which ooRexx reads as a nested comment that never closes, so the whole
 *   file was one unclosed comment (Error 6.1).  The note is reworded; every Rexx file of the
 *   package is now checked for comment balance before it is packed.
 *
 * Estate rules kept: expose first; no labels inside DO; nested IF (no short-circuit);
 * every call's arguments on one line; no CATCH/FINALLY (r13196); module_version and
 * module_lastChanged on every class.
 */

::class FcRosettaBuild public
::constant VERSION "0.1-dev17"
::constant LAST_CHANGED "2026-12-31"
::method module_version class
  return self~VERSION
::method module_lastChanged class
  return self~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged


::class FcRosettaTask public
::attribute id get
::attribute url get
::attribute statementPath get

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose id url statementPath
  use strict arg id, url, statementPath

::method statement
  expose statementPath
  text = .P42hShell~readText(statementPath)
  if text == .nil then return ""
  return text

/* A Plan42 module name: the task id with anything but letters and digits as "_". */
::method moduleName
  expose id
  name = id~translate("_", xrange("00"x, "/") || xrange(":", "@") || xrange("[", "`") || xrange("{", "ff"x), "_")
  if name~left(1)~datatype("W") then name = "T_" || name
  return name


::class FcRosettaTasks public

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

/* Every Task/<id> folder that has a 00-TASK.txt, sorted by id.  The URL comes from the
   "from:" line of 00-META.yaml when present. */
::method scan class
  use strict arg rosettaRoot
  tasks = .array~new
  ids = .array~new
  call SysFileTree rosettaRoot || "/Task/*", "dirs.", "DO"
  do i = 1 to dirs.0
    ids~append(filespec("name", dirs.i))
  end
  ids = ids~sort
  do taskId over ids
    folder = rosettaRoot || "/Task/" || taskId
    statementPath = folder || "/00-TASK.txt"
    if SysFileExists(statementPath) then do
      url = self~urlFrom(folder || "/00-META.yaml")
      tasks~append(.FcRosettaTask~new(taskId, url, statementPath))
    end
  end
  return tasks

::method urlFrom class
  use strict arg metaPath
  lines = .P42hShell~readLines(metaPath)
  if lines == .nil then return ""
  do line over lines
    if line~strip~left(5) = "from:" then return line~strip~substr(6)~strip
  end
  return ""


::class FcFence public

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

/* The first ``` fenced block (any language tag).  closed is .false when the reply was cut
   off inside the block.  With no fence at all the whole reply is returned, closed .false. */
::method extract class
  use strict arg text
  answer = .directory~new
  answer["fenced"] = .false
  answer["closed"] = .false
  answer["code"] = text
  lines = text~changeStr("0d0a"x, "0a"x)~makeArray("0a"x)
  inside = .false
  found = .false
  closed = .false
  body = .array~new
  do line over lines
    if found then iterate
    if line~strip~left(3) == "```" then do
      if \inside then inside = .true
      else do
        closed = .true
        found = .true
      end
      iterate
    end
    if inside then body~append(line)
  end
  if inside then do
    answer["fenced"] = .true
    answer["closed"] = closed
    answer["code"] = body~makeString("L", "0a"x) || "0a"x
  end
  return answer


/* dev7: where a JSON text's brackets stop balancing.  Strings (with backslash escapes) are
   skipped.  Answers "" when every bracket closes in order, otherwise one sentence giving line
   and column, for the repair request and the log. */
::class FcJsonBrackets public

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method diagnose class
  use strict arg text
  stack = .queue~new
  inString = .false
  escaped = .false
  line = 1
  col = 0
  do i = 1 to text~length
    ch = text~subchar(i)
    if ch == "0a"x then do
      line = line + 1
      col = 0
      iterate
    end
    col = col + 1
    if inString then do
      if escaped then escaped = .false
      else do
        if ch == "\" then escaped = .true
        else do
          if ch == '"' then inString = .false
        end
      end
      iterate
    end
    if ch == '"' then inString = .true
    if ch == "{" then stack~push("{" line col)
    if ch == "[" then stack~push("[" line col)
    if ch == "}" then do
      problem = self~closing(stack, "}", line, col)
      if problem \== "" then return problem
    end
    if ch == "]" then do
      problem = self~closing(stack, "]", line, col)
      if problem \== "" then return problem
    end
  end
  if inString then return "the text ends inside a string"
  if stack~items > 0 then do
    parse value stack~peek with opener oLine oCol
    return "the text ends with" stack~items "bracket(s) still open; the innermost is '"opener"' opened at line" oLine "column" oCol
  end
  return ""

::method closing class private
  use strict arg stack, ch, line, col
  if stack~items = 0 then return "line" line "column" col": '"ch"' has nothing open to close"
  parse value stack~pull with opener oLine oCol
  want = "}"
  if opener == "[" then want = "]"
  if ch == want then return ""
  return "line" line "column" col": '"ch"' closes the '"opener"' opened at line" oLine "column" oCol"; one closing bracket too many, or one missing, in the lines just before it"


/* dev8: list prices, USD per million tokens, from Anthropic's pricing page (24 Dec 2026).
   Haiku 5.5's rates are those for prompts up to 100,000 tokens; the system prompt here is about
   18,000.  cache_write is the 5-minute cache write.  A model not listed has no price: the caller
   must refuse it, because a cost cap cannot be kept without one. */
::class FcPriceCard public

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method rates class
  use strict arg model
  m = model~lower
  if m~left(16) == "claude-haiku-5-5" then return .array~of(0.10, 0.50, 0.125, 0.01)
  if m~left(17) == "claude-sonnet-5-5" then return .array~of(2, 10, 2.50, 0.10)
  if m~left(15) == "claude-opus-5-5" then return .array~of(4, 20, 5, 0.20)
  return .nil

::method knows class
  use strict arg model
  return self~rates(model) \== .nil

/* in, out, cacheWrite, cacheRead are token counts. */
::method costUsd class
  use strict arg model, in, out, cacheWrite, cacheRead
  r = self~rates(model)
  if r == .nil then return ""
  return (in * r[1] + out * r[2] + cacheWrite * r[3] + cacheRead * r[4]) / 1000000


::class FcPlan42Writer public
::attribute client get
::attribute model get
::attribute systemText get
::attribute maxTokens get

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

/* instructions: the free-coder prompt (prompts/plan42_system.txt); nodeSpec: Plan42's own
   node specification, appended verbatim.  The whole system prompt is sent with
   cache_control so every task after the first reads it from the cache. */
::method init
  expose client model systemText maxTokens
  use strict arg client, model, instructions, nodeSpec, maxTokens = 8192
  /* dev8: the label Haiku must write is the node specification's own version */
  label = .FcPlan42Writer~specLabel(nodeSpec)
  systemText = instructions~changeStr("{SPEC_LABEL}", label) || "0a"x || "0a"x || "Plan42 node specification follows." || "0a"x || "0a"x || nodeSpec

/* dev8: the version on the node specification's "Version:" line ("Version: 1.9 (dev25, ...)" gives
   1.9).  Answers "" when there is no such line. */
::method specLabel class
  use strict arg nodeSpec
  do line over nodeSpec~changeStr("0d0a"x, "0a"x)~makeArray("0a"x)
    if line~strip~left(8)~caselessEquals("Version:") then return line~strip~substr(9)~strip~word(1)
  end
  return ""

::method write
  expose client model systemText maxTokens
  use strict arg task
  request = .AnthropicMessageRequest~new(model, systemText, .true, maxTokens)
  prompt = "Module name:" task~moduleName || "0a"x || "Task:" task~id || "0a"x || "0a"x || task~statement
  request~addText(prompt)
  self~thinkingFor(request)
  return client~send(request)

/* dev11: Haiku 5.5 takes thinking disabled; Sonnet 5.5 and Opus 5.5 refuse both disabled and
   between_tools, and take adaptive thinking with output_config.effort low. */
::method thinkingFor
  expose model
  use strict arg request
  if model~lower~left(16) == "claude-haiku-5-5" then request~thinkingOff
  else request~thinkingAdaptive("LOW")

/* dev7: one repair request for a reply that is not JSON.  Same cached system prompt; the task
   statement is not sent again, only the broken text and what is wrong with it. */
::method repair
  expose client model systemText maxTokens
  use strict arg task, badText, problem
  request = .AnthropicMessageRequest~new(model, systemText, .true, maxTokens)
  nl = "0a"x
  prompt = "Repair. Your Plan42 specification for task" task~id "(module" task~moduleName") is not valid JSON." || nl || "Problem found:" problem || nl || nl
  prompt = prompt || "Return the whole corrected specification in one ```json block and nothing else. Keep its content and fix the JSON. Where an expression nests more than four levels deep, compute its inner parts first into variables with declare or assign nodes." || nl || nl
  prompt = prompt || "Your specification:" || nl || badText
  request~addText(prompt)
  self~thinkingFor(request)
  return client~send(request)


::class FcPythonLowerer public
::attribute provider get
::attribute model get
::attribute instructions get
::attribute maxTokens get

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose provider model instructions maxTokens
  use strict arg provider, model, instructions, maxTokens = 1024

::method prompt
  expose instructions
  use strict arg plan42Text
  return instructions || "0a"x || "0a"x || "Plan42 specification:" || "0a"x || plan42Text

::method lower
  expose provider model maxTokens
  use strict arg plan42Text
  request = .AIProviderRequest~new(model, self~prompt(plan42Text), maxTokens)
  return provider~complete(request)


::class FcTestWriter public
::attribute provider get
::attribute model get
::attribute instructions get
::attribute maxTokens get

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose provider model instructions maxTokens
  use strict arg provider, model, instructions, maxTokens = 1024

::method prompt
  expose instructions
  use strict arg plan42Text, pythonText
  return instructions || "0a"x || "0a"x || "Plan42 specification:" || "0a"x || plan42Text || "0a"x || "0a"x || "Python module under test (python.py):" || "0a"x || pythonText

::method write
  expose provider model maxTokens
  use strict arg plan42Text, pythonText
  request = .AIProviderRequest~new(model, self~prompt(plan42Text, pythonText), maxTokens)
  return provider~complete(request)


/* Runs the estate's plan42c.py (dev9 or later) on one stored spec.  Parse only, python3 -I.
   validate: rc 0 every node known, rc 4 with a JSON list of unknown ops (kept as written).
   compatibility: the python3 target's status, from the --compatibility JSON file. */
::class FcPlan42Check public
::attribute plan42c get

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose plan42c
  use strict arg plan42c

::method validate
  expose plan42c
  use strict arg specPath
  r = .P42hShell~run("python3 -I" .P42hShell~q(plan42c) .P42hShell~q(specPath) "--validate")
  answer = .directory~new
  answer["rc"] = r["rc"]
  answer["valid"] = .P42hJson~bool(r["rc"] = 0)
  answer["output"] = r["out"]~makeString("L", "0a"x)
  return answer

/* dev5: the Python plan42c itself generates is kept (outPath), as a deterministic reference
   beside the 1.3B's python.py. */
::method compatibility
  expose plan42c
  use strict arg specPath, compatPath, outPath
  r = .P42hShell~run("python3 -I" .P42hShell~q(plan42c) .P42hShell~q(specPath) "--target python3 --compatibility" .P42hShell~q(compatPath) "-o" .P42hShell~q(outPath))
  answer = .directory~new
  answer["rc"] = r["rc"]
  answer["status"] = .P42hJson~str("unknown")
  text = .P42hShell~readText(compatPath)
  if text \== .nil then do
    signal on syntax name badCompat
    parsed = .P42hJson~parse(text)
    signal off syntax
    if parsed~isA(.MapCollection) then do
      if parsed["status"] \== .nil then answer["status"] = .P42hJson~str(parsed["status"])
    end
  end
  return answer
badCompat:
  signal off syntax
  return answer


::class FcStore public
::attribute root get

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose root
  use strict arg root
  call fcMkDirs root || "/tasks"

::method folder
  expose root
  use strict arg task
  path = root || "/tasks/" || task~id
  call fcMkDirs path
  return path

::method path
  expose root
  use strict arg task, name
  return root || "/tasks/" || task~id || "/" || name

::method has
  use strict arg task, name
  return SysFileExists(self~path(task, name))

::method put
  use strict arg task, name, text
  ignore = self~folder(task)
  return .P42hShell~writeText(self~path(task, name), text)

::method get
  use strict arg task, name
  return .P42hShell~readText(self~path(task, name))

::method putRecord
  use strict arg task, record
  return self~put(task, "record.json", .P42hJson~encode(record) || "0a"x)

::method getRecord
  use strict arg task
  text = self~get(task, "record.json")
  if text == .nil then return .directory~new
  signal on syntax name badRecord
  parsed = .P42hJson~parse(text)
  signal off syntax
  if parsed~isA(.MapCollection) then return parsed
  return .directory~new
badRecord:
  signal off syntax
  return .directory~new

/* index.jsonl: one record per task, rebuilt from the per-task record.json files. */
::method writeIndex
  expose root
  use strict arg tasks
  out = .MutableBuffer~new
  count = 0
  do task over tasks
    if self~has(task, "record.json") then do
      out~append(.P42hJson~encode(self~getRecord(task)), "0a"x)
      count = count + 1
    end
  end
  ignore = .P42hShell~writeText(root || "/index.jsonl", out~string)
  return count


::class FcRosettaRun public
::attribute totals get

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose writer lowerer testWriter checker store hasher catalog logging stages totals settings
  use strict arg writer, lowerer, testWriter, checker, store, hasher, catalog, logging, stages, settings
  totals = .directory~new
  do key over .array~of("tasks", "plan42_written", "plan42_kept", "plan42_failed", "plan42_not_json", "plan42_repaired", "plan42_repair_not_json", "plan42_repair_failed", "validated", "valid", "invalid", "python_written", "python_kept", "python_failed", "python_skipped", "python_too_long", "unittest_written", "unittest_kept", "unittest_failed", "unittest_skipped", "unittest_too_long", "cost_usd", "haiku_in", "haiku_out", "haiku_cache_read", "haiku_cache_write")
    totals[key] = 0
  end

::method run
  expose writer lowerer testWriter checker store hasher catalog logging stages totals settings
  use strict arg tasks
  plog = logging~for(self, "RUN")
  plog~log(.Log~INFO, "free-coder rosetta" .FcRosettaBuild~VERSION "tasks" tasks~items "stages" stages "out" store~root)
  plog~log(.Log~INFO, "hashes:" hasher~providerNote)
  consecutiveFailures = 0
  n = 0
  do task over tasks
    if settings["maxCostUsd"] > 0 then do
      if totals["cost_usd"] >= settings["maxCostUsd"] then do
        plog~log(.Log~WARN, "stopping: cost cap reached, spent" format(totals["cost_usd"], , 4) "USD of maxCostUsd" settings["maxCostUsd"])
        leave
      end
    end
    n = n + 1
    totals["tasks"] = totals["tasks"] + 1
    outcome = self~one(task, n, tasks~items, plog)
    if outcome = "FAILED" then consecutiveFailures = consecutiveFailures + 1
    else consecutiveFailures = 0
    if consecutiveFailures >= settings["stopAfterFailures"] then do
      plog~log(.Log~ERROR, "stopping: last" consecutiveFailures "tasks failed in a row (key, quota or bridge?)")
      leave
    end
  end
  indexed = store~writeIndex(tasks)
  plog~log(.Log~INFO, "index.jsonl records" indexed)
  summary = ""
  do key over totals~allIndexes~sort
    summary = summary key"="totals[key]
  end
  plog~log(.Log~INFO, "totals" summary)
  return totals

/* One task: Plan42 (unless kept from an earlier run), then Python (unless kept).
   Answers OK, KEPT or FAILED. */
::method one
  expose writer lowerer testWriter checker store hasher catalog logging stages totals settings
  use strict arg task, n, of, plog
  record = store~getRecord(task)
  record["task"] = .P42hJson~str(task~id)
  record["url"] = task~url
  record["licence_note"] = "Rosetta Code statements are GFDL 1.2; statement text not stored"
  record["tool"] = "oorexx_freecoder_rosetta" .FcRosettaBuild~VERSION
  failed = .false
  kept = .true
  if stages~caselessPos("PLAN42") > 0 then do
    /* dev7: plan42.json is done.  A non-JSON reply is repaired once (no fresh Haiku write);
       after its repair reply is stored it is kept and not asked again. */
    if store~has(task, "plan42.json") then totals["plan42_kept"] = totals["plan42_kept"] + 1
    else do
      if store~has(task, "plan42.reply.txt") then do
        if store~has(task, "plan42.repair.reply.txt") then totals["plan42_kept"] = totals["plan42_kept"] + 1
        else do
          if settings["repairs"] > 0 then do
            kept = .false
            ok = self~repair(task, record, n, of, plog)
            if \ok then failed = .true
          end
          else totals["plan42_kept"] = totals["plan42_kept"] + 1
        end
      end
      else do
        kept = .false
        ok = self~plan42(task, record, n, of, plog)
        if \ok then failed = .true
      end
    end
  end
  if stages~caselessPos("VALIDATE") > 0 then do
    if checker \== .nil then do
      if store~has(task, "plan42.json") then do
        needCheck = \store~has(task, "plan42.validate.txt")
        if settings["revalidate"] = 1 then do
          if \needCheck then do
            if record["plan42c"] \== .nil then record["plan42c_before"] = record["plan42c"]
          end
          needCheck = .true
        end
        if needCheck then do
          kept = .false
          self~check(task, record, n, of, plog)
        end
      end
    end
  end
  if stages~caselessPos("PYTHON") > 0 then do
    if store~has(task, "python.py") then totals["python_kept"] = totals["python_kept"] + 1
    else do
      /* plan42.json is written only when Haiku's reply parsed as a JSON object */
      if store~has(task, "plan42.json") then do
        kept = .false
        ok = self~python(task, record, n, of, plog)
        if \ok then failed = .true
      end
      else totals["python_skipped"] = totals["python_skipped"] + 1
    end
  end
  if stages~caselessPos("UNITTEST") > 0 then do
    if store~has(task, "test_python.py") then totals["unittest_kept"] = totals["unittest_kept"] + 1
    else do
      if store~has(task, "python.py") then do
        kept = .false
        ok = self~unittest(task, record, n, of, plog)
        if \ok then failed = .true
      end
      else totals["unittest_skipped"] = totals["unittest_skipped"] + 1
    end
  end
  ignore = store~putRecord(task, record)
  if failed then return "FAILED"
  if kept then return "KEPT"
  return "OK"

::method plan42
  expose writer lowerer testWriter checker store hasher catalog logging stages totals settings
  use strict arg task, record, n, of, plog
  record["statement_sha256"] = hasher~sha256(task~statement)
  t0 = .DateTime~new
  answer = self~askHaiku(task, .nil, "", n, of, plog)
  reply = answer["reply"]
  record["haiku"] = self~haikuEntry(reply, answer["attempts"], t0)
  if \reply~ok then do
    totals["plan42_failed"] = totals["plan42_failed"] + 1
    plog~log(.Log~ERROR, n"/"of task~id "plan42 FAILED" reply~code)
    return .false
  end
  fence = .FcFence~extract(reply~text)
  specText = fence["code"]
  isJson = self~parsesAsJson(specText)
  if isJson then ignore = store~put(task, "plan42.json", specText)
  else ignore = store~put(task, "plan42.reply.txt", reply~text)
  record["plan42"] = self~specEntry(fence, specText)
  record["plan42_json"] = .P42hJson~bool(isJson)
  totals["plan42_written"] = totals["plan42_written"] + 1
  if \isJson then totals["plan42_not_json"] = totals["plan42_not_json"] + 1
  plog~log(.Log~INFO, n"/"of task~id "plan42" specText~length "bytes json="isJson "out" reply~outputTokens "stop" reply~stopReason "cache_read" reply~cacheReadTokens record["haiku"]["wall_ms"]"ms spent" format(totals["cost_usd"], , 4) "USD")
  if isJson then return .true
  if settings["repairs"] > 0 then return self~repair(task, record, n, of, plog)
  return .true

/* dev7: one repair request for a stored non-JSON reply (plan42.reply.txt).  The repair reply
   is kept as plan42.repair.reply.txt whatever it holds; plan42.json only when it parses.  A
   failed call (transport, quota) stores nothing, so a resumed run asks again. */
::method repair
  expose writer lowerer testWriter checker store hasher catalog logging stages totals settings
  use strict arg task, record, n, of, plog
  original = store~get(task, "plan42.reply.txt")
  if original == .nil then original = ""
  badText = .FcFence~extract(original)["code"]
  problem = .FcJsonBrackets~diagnose(badText)
  if problem == "" then problem = "no bracket mismatch found; the text is not one JSON object"
  plog~log(.Log~INFO, n"/"of task~id "plan42 repair:" problem)
  t0 = .DateTime~new
  answer = self~askHaiku(task, badText, problem, n, of, plog)
  reply = answer["reply"]
  h = self~haikuEntry(reply, answer["attempts"], t0)
  h["problem"] = problem
  record["haiku_repair"] = h
  if \reply~ok then do
    totals["plan42_repair_failed"] = totals["plan42_repair_failed"] + 1
    plog~log(.Log~ERROR, n"/"of task~id "plan42 repair FAILED" reply~code)
    return .false
  end
  ignore = store~put(task, "plan42.repair.reply.txt", reply~text)
  fence = .FcFence~extract(reply~text)
  specText = fence["code"]
  isJson = self~parsesAsJson(specText)
  record["plan42_repaired"] = .P42hJson~bool(isJson)
  if isJson then do
    ignore = store~put(task, "plan42.json", specText)
    if record["plan42"] \== .nil then record["plan42_unrepaired"] = record["plan42"]
    record["plan42"] = self~specEntry(fence, specText)
    record["plan42_json"] = .P42hJson~bool(.true)
    totals["plan42_repaired"] = totals["plan42_repaired"] + 1
  end
  else totals["plan42_repair_not_json"] = totals["plan42_repair_not_json"] + 1
  plog~log(.Log~INFO, n"/"of task~id "plan42 repair" specText~length "bytes json="isJson "out" reply~outputTokens "stop" reply~stopReason "cache_read" reply~cacheReadTokens h["wall_ms"]"ms")
  return .true

/* One Haiku request with retries: a fresh write when badText is .nil, otherwise a repair.
   Answers a directory: reply, attempts. */
::method askHaiku
  expose writer settings
  use strict arg task, badText, problem, n, of, plog
  reply = .nil
  attempt = 0
  do while attempt < settings["retries"] + 1
    attempt = attempt + 1
    if badText == .nil then reply = writer~write(task)
    else reply = writer~repair(task, badText, problem)
    if reply~ok then leave
    plog~log(.Log~WARN, n"/"of task~id "haiku attempt" attempt "failed:" reply~code reply~message)
    if self~retryable(reply~code) then call SysSleep settings["retrySeconds"]
    else leave
  end
  answer = .directory~new
  answer["reply"] = reply
  answer["attempts"] = attempt
  return answer

/* The record entry for one Haiku reply; adds its tokens and cost to the totals. */
::method haikuEntry
  expose catalog totals writer
  use strict arg reply, attempts, t0
  h = .directory~new
  h["model"] = .P42hJson~str(reply~model)
  h["ok"] = .P42hJson~bool(reply~ok)
  h["code"] = .P42hJson~str(reply~code)
  h["stop_reason"] = .P42hJson~str(reply~stopReason)
  h["input_tokens"] = reply~inputTokens
  h["output_tokens"] = reply~outputTokens
  h["cache_read_tokens"] = reply~cacheReadTokens
  h["cache_write_tokens"] = reply~cacheWriteTokens
  /* dev5: wall time measured here.  The estate Anthropic client's latencyMs reads only the
     microseconds field of its TimeSpan (147 ms reported for a 4-second call on Tom's PC). */
  h["client_latency_ms"] = reply~latencyMs
  h["wall_ms"] = (.DateTime~new - t0)~totalMicroseconds % 1000
  h["attempts"] = attempts
  /* dev8: the price card prices every model the run may use (the cost cap depends on it); the
     estate catalog's own figure is kept beside it */
  cost = .FcPriceCard~costUsd(reply~model, reply~inputTokens, reply~outputTokens, reply~cacheWriteTokens, reply~cacheReadTokens)
  if cost == "" then cost = .FcPriceCard~costUsd(writer~model, reply~inputTokens, reply~outputTokens, reply~cacheWriteTokens, reply~cacheReadTokens)
  if cost \== "" then do
    h["cost_usd"] = format(cost, , 6)
    totals["cost_usd"] = totals["cost_usd"] + cost
  end
  catalogCost = reply~costUsd(catalog)
  if catalogCost \== "" then h["catalog_cost_usd"] = format(catalogCost, , 6)
  totals["haiku_in"] = totals["haiku_in"] + reply~inputTokens
  totals["haiku_out"] = totals["haiku_out"] + reply~outputTokens
  totals["haiku_cache_read"] = totals["haiku_cache_read"] + reply~cacheReadTokens
  totals["haiku_cache_write"] = totals["haiku_cache_write"] + reply~cacheWriteTokens
  return h

::method specEntry
  expose hasher
  use strict arg fence, specText
  p = .directory~new
  p["fenced"] = .P42hJson~bool(fence["fenced"])
  p["closed"] = .P42hJson~bool(fence["closed"])
  p["bytes"] = specText~length
  p["sha256"] = hasher~sha256(specText)
  return p

/* dev7: bridge prompt gate.  Estimated tokens = characters / 2.5, rounded up (measured on
   Tom's PC: about 2.8 characters a token, so this over-estimates).  0 = no gate. */
::method tooLong
  expose settings
  use strict arg prompt
  limit = settings["bridgeMaxPromptTokens"]
  if limit = 0 then return .false
  return self~estimateTokens(prompt) > limit

::method estimateTokens
  use strict arg prompt
  return (prompt~length * 2 + 4) % 5

::method skippedEntry
  expose settings
  use strict arg model, prompt
  e = .directory~new
  e["model"] = .P42hJson~str(model)
  e["skipped"] = "too_long"
  e["estimated_prompt_tokens"] = self~estimateTokens(prompt)
  e["limit"] = settings["bridgeMaxPromptTokens"]
  return e

::method python
  expose writer lowerer testWriter checker store hasher catalog logging stages totals settings
  use strict arg task, record, n, of, plog
  specText = store~get(task, "plan42.json")
  prompt = lowerer~prompt(specText)
  if self~tooLong(prompt) then do
    record["lower"] = self~skippedEntry(lowerer~model, prompt)
    totals["python_too_long"] = totals["python_too_long"] + 1
    plog~log(.Log~INFO, n"/"of task~id "python skipped: prompt about" self~estimateTokens(prompt) "tokens, over bridgeMaxPromptTokens" settings["bridgeMaxPromptTokens"])
    return .true
  end
  reply = lowerer~lower(specText)
  l = .directory~new
  l["model"] = .P42hJson~str(lowerer~model)
  l["ok"] = .P42hJson~bool(reply~ok)
  l["code"] = .P42hJson~str(reply~code)
  if reply~ok then do
    l["input_tokens"] = reply~usage~inputTokens
    l["output_tokens"] = reply~usage~outputTokens
    /* the bridge reports finish_reason "stop" even when cut off at max_tokens */
    l["at_token_limit"] = .P42hJson~bool(reply~usage~outputTokens >= lowerer~maxTokens)
  end
  record["lower"] = l
  if \reply~ok then do
    totals["python_failed"] = totals["python_failed"] + 1
    plog~log(.Log~ERROR, n"/"of task~id "python FAILED" reply~code)
    plog~log(.Log~ERROR, "bridge error: see journalctl --user -u deepseek-coder-gpu; after CL_OUT_OF_RESOURCES restart the bridge, the GPU driver may hang")
    return .false
  end
  fence = .FcFence~extract(reply~text)
  code = fence["code"]
  ignore = store~put(task, "python.py", code)
  l["fenced"] = .P42hJson~bool(fence["fenced"])
  l["closed"] = .P42hJson~bool(fence["closed"])
  l["bytes"] = code~length
  l["sha256"] = hasher~sha256(code)
  totals["python_written"] = totals["python_written"] + 1
  plog~log(.Log~INFO, n"/"of task~id "python" code~length "bytes out" reply~usage~outputTokens)
  return .true

::method check
  expose writer lowerer testWriter checker store hasher catalog logging stages totals settings
  use strict arg task, record, n, of, plog
  v = checker~validate(store~path(task, "plan42.json"))
  ignore = store~put(task, "plan42.validate.txt", v["output"] || "0a"x)
  c = checker~compatibility(store~path(task, "plan42.json"), store~path(task, "plan42.compat.json"), store~path(task, "python.plan42c.py"))
  pc = .directory~new
  pc["validate_rc"] = v["rc"]
  pc["valid"] = v["valid"]
  pc["python3_compat_rc"] = c["rc"]
  pc["python3_status"] = c["status"]
  pc["plan42c"] = .P42hJson~str(checker~plan42c)
  pc["python_bytes"] = 0
  generated = store~get(task, "python.plan42c.py")
  if generated \== .nil then do
    pc["python_bytes"] = generated~length
    pc["python_sha256"] = hasher~sha256(generated)
  end
  record["plan42c"] = pc
  totals["validated"] = totals["validated"] + 1
  if v["rc"] = 0 then totals["valid"] = totals["valid"] + 1
  else totals["invalid"] = totals["invalid"] + 1
  plog~log(.Log~INFO, n"/"of task~id "plan42c validate rc" v["rc"] "python3" c["status"]~string "python.plan42c.py" pc["python_bytes"] "bytes")
  return .true

::method unittest
  expose writer lowerer testWriter checker store hasher catalog logging stages totals settings
  use strict arg task, record, n, of, plog
  specText = store~get(task, "plan42.json")
  pythonText = store~get(task, "python.py")
  prompt = testWriter~prompt(specText, pythonText)
  if self~tooLong(prompt) then do
    record["unittest"] = self~skippedEntry(testWriter~model, prompt)
    totals["unittest_too_long"] = totals["unittest_too_long"] + 1
    plog~log(.Log~INFO, n"/"of task~id "unittest skipped: prompt about" self~estimateTokens(prompt) "tokens, over bridgeMaxPromptTokens" settings["bridgeMaxPromptTokens"])
    return .true
  end
  reply = testWriter~write(specText, pythonText)
  u = .directory~new
  u["model"] = .P42hJson~str(testWriter~model)
  u["ok"] = .P42hJson~bool(reply~ok)
  u["code"] = .P42hJson~str(reply~code)
  u["note"] = "model-written test: stored, not run; its expectations are unverified"
  if reply~ok then do
    u["input_tokens"] = reply~usage~inputTokens
    u["output_tokens"] = reply~usage~outputTokens
    u["at_token_limit"] = .P42hJson~bool(reply~usage~outputTokens >= testWriter~maxTokens)
  end
  record["unittest"] = u
  if \reply~ok then do
    totals["unittest_failed"] = totals["unittest_failed"] + 1
    plog~log(.Log~ERROR, n"/"of task~id "unittest FAILED" reply~code)
    plog~log(.Log~ERROR, "bridge error: see journalctl --user -u deepseek-coder-gpu; after CL_OUT_OF_RESOURCES restart the bridge, the GPU driver may hang")
    return .false
  end
  fence = .FcFence~extract(reply~text)
  code = fence["code"]
  ignore = store~put(task, "test_python.py", code)
  u["fenced"] = .P42hJson~bool(fence["fenced"])
  u["closed"] = .P42hJson~bool(fence["closed"])
  u["bytes"] = code~length
  u["sha256"] = hasher~sha256(code)
  totals["unittest_written"] = totals["unittest_written"] + 1
  plog~log(.Log~INFO, n"/"of task~id "unittest" code~length "bytes out" reply~usage~outputTokens)
  return .true

::method retryable
  use strict arg code
  c = code~upper
  if c~pos("RATE") > 0 then return .true
  if c~pos("OVERLOADED") > 0 then return .true
  if c~pos("TRANSPORT") > 0 then return .true
  if c~pos("API_ERROR") > 0 then return .true
  return .false

::method parsesAsJson
  use strict arg text
  signal on syntax name notJson
  parsed = .P42hJson~parse(text)
  signal off syntax
  if parsed == .nil then return .false
  return parsed~isA(.MapCollection)
notJson:
  signal off syntax
  return .false


/* dev9: the API-credit runs Tom asked for on 24 Dec 2026, driven by credit.sh.  settings holds
   root, rosetta, nodespec, plan42c, work, curl, retrySeconds, background (1 = nohup, 0 = in turn,
   for the offline test), check (1 = the 5-task check first).  The key is in the environment only. */
::class FcCreditRun public

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

/* The four runs: $88 of the $99.31 credit (24 Dec 2026). */
::method plan class
  runs = .array~new
  runs~append(self~entry("p42-haiku", "claude-haiku-5-5", "", 5))
  runs~append(self~entry("p42-sonnet-1", "claude-sonnet-5-5", "shard=1/2", 30))
  runs~append(self~entry("p42-sonnet-2", "claude-sonnet-5-5", "shard=2/2", 30))
  runs~append(self~entry("p42-opus", "claude-opus-5-5", "every=4", 23))
  return runs

/* dev15: the newest Plan42 bridge under a packages folder: the highest v0.1-devN (N compared as a
 * number, so dev10 beats dev9) that holds tools/plan42c.py.  "" when there is none. */
::method latestPlan42 class
  use strict arg packagesDir
  ignore = SysFileTree(packagesDir || "/plan42_alchemy_bridge_v0.1-dev*", "found.", "DO")
  best = ""
  bestN = -1
  do i = 1 to found.0
    path = found.i
    n = path~substr(path~lastPos("-dev") + 4)
    if \n~datatype("W") then iterate
    if \SysFileExists(path || "/tools/plan42c.py") then iterate
    if n > bestN then do
      bestN = n
      best = path
    end
  end
  return best

::method entry class private
  use strict arg name, model, extra, cap
  e = .directory~new
  e["name"] = name
  e["model"] = model
  e["extra"] = extra
  e["cap"] = cap
  return e

::method init
  expose settings logging
  use strict arg settings, logging

::method pidFile
  expose settings
  return settings["work"] || "/p42-runs.txt"

/* The run.sh command for one run; it never holds the key. */
::method command
  expose settings
  use strict arg run, extra = ""
  q = .P42hShell
  c = "bash" q~q(settings["root"] || "/run.sh") q~q(settings["rosetta"]) q~q(settings["nodespec"]) q~q(settings["work"] || "/" || run["name"])
  c = c "plan42c=" || q~q(settings["plan42c"]) "stages=plan42,validate haikuModel=" || run["model"] "maxCostUsd=" || run["cap"]
  if run["extra"] \== "" then c = c run["extra"]
  if extra \== "" then c = c extra
  if settings["curl"] \== "" then c = c "curl=" || q~q(settings["curl"])
  if settings["retrySeconds"] \== "" then c = c "retrySeconds=" || settings["retrySeconds"]
  return c

::method start
  expose settings logging
  plog = logging~for(self, "CREDIT")
  plog~log(.Log~INFO, "free-coder credit runs" .FcRosettaBuild~VERSION "work" settings["work"])
  if \self~kitReady(plog) then return 66
  runs = .FcCreditRun~plan
  doCheck = settings["check"] = 1
  if self~alive(runs[1]) then do
    plog~log(.Log~INFO, "check skipped:" runs[1]["name"] "is already running")
    doCheck = .false
  end
  if doCheck then do
    first = runs[1]
    check = .directory~new
    check["name"] = first["name"]
    check["model"] = first["model"]
    check["extra"] = ""
    check["cap"] = 1
    plog~log(.Log~INFO, "check: 5 tasks on" first["model"] "before any paid run")
    address system self~command(check, "limit=5")
    checkRc = rc
    counts = self~validCounts(settings["work"] || "/" || first["name"])
    plog~log(.Log~INFO, "check: rc" checkRc";" counts[1] "of" counts[2] "specs pass plan42c --validate")
    if counts[1] = 0 then do
      plog~log(.Log~ERROR, "check failed: no spec passed --validate (key, model or node specification?); no paid run started. See" settings["work"] || "/" || first["name"] || "/run.log")
      return 65
    end
  end
  lines = .array~new
  do run over runs
    pid = "-"
    if self~alive(run) then do
      plog~log(.Log~INFO, "left alone:" run["name"] "is already running")
      iterate
    end
    if settings["background"] = 1 then do
      /* dev11: no output capture here; a captured pipe stays open in the background run */
      out = settings["work"] || "/" || run["name"] || ".out"
      pidPath = settings["work"] || "/" || run["name"] || ".pid"
      address system "nohup" self~command(run) ">" .P42hShell~q(out) "2>&1 < /dev/null & echo $! >" .P42hShell~q(pidPath)
      got = .P42hShell~readText(pidPath)
      if got \== .nil then pid = got~strip
      plog~log(.Log~INFO, "started" run["name"] run["model"] run["extra"] "cap" run["cap"] "USD, pid" pid)
    end
    else do
      plog~log(.Log~INFO, "running" run["name"] run["model"] run["extra"] "cap" run["cap"] "USD (in turn)")
      address system self~command(run)
      plog~log(.Log~INFO, "finished" run["name"] "rc" rc)
    end
    lines~append(run["name"] pid settings["work"] || "/" || run["name"] run["model"] run["cap"])
  end
  ignore = .P42hShell~writeText(self~pidFile, lines~makeString("L", "0a"x) || "0a"x)
  plog~log(.Log~INFO, "watch with: ./credit.sh status    stop with: ./credit.sh stop")
  return 0

/* Every item checked before any call; each is logged.  The key is reported present, never shown. */
::method kitReady
  expose settings
  use strict arg plog
  ok = .true
  if value("ANTHROPIC_API_KEY", , "ENVIRONMENT") = "" then do
    plog~log(.Log~ERROR, "kit: no API key in the environment")
    ok = .false
  end
  else plog~log(.Log~INFO, "kit: API key present (not shown)")
  if SysIsFileDirectory(settings["rosetta"] || "/Task") then plog~log(.Log~INFO, "kit: Rosetta tasks" settings["rosetta"])
  else do
    plog~log(.Log~ERROR, "kit: no Task folder under" settings["rosetta"])
    ok = .false
  end
  spec = .P42hShell~readText(settings["nodespec"])
  if spec == .nil then do
    plog~log(.Log~ERROR, "kit: node specification not found:" settings["nodespec"])
    ok = .false
  end
  else do
    label = .FcPlan42Writer~specLabel(spec)
    if label = "" then do
      plog~log(.Log~ERROR, "kit: node specification has no Version: line:" settings["nodespec"])
      ok = .false
    end
    else plog~log(.Log~INFO, "kit: node specification" settings["nodespec"] "(spec label" label")")
  end
  if SysFileExists(settings["plan42c"]) then plog~log(.Log~INFO, "kit: plan42c" settings["plan42c"])
  else do
    plog~log(.Log~ERROR, "kit: plan42c not found:" settings["plan42c"])
    ok = .false
  end
  if SysFileExists(settings["root"] || "/run.sh") then nop
  else do
    plog~log(.Log~ERROR, "kit: run.sh not found in" settings["root"])
    ok = .false
  end
  return ok

/* (valid, records) from a run's index.jsonl: valid = plan42c --validate rc 0. */
::method validCounts
  use strict arg outDir
  valid = 0
  total = 0
  lines = .P42hShell~readLines(outDir || "/index.jsonl")
  if lines == .nil then return .array~of(0, 0)
  do line over lines
    if line~strip = "" then iterate
    total = total + 1
    rec = self~parseOrNil(line)
    if rec \== .nil then do
      pc = rec["plan42c"]
      if pc \== .nil then do
        if pc["validate_rc"] = 0 then valid = valid + 1
      end
    end
  end
  return .array~of(valid, total)

::method parseOrNil
  use strict arg text
  signal on syntax name bad
  parsed = .P42hJson~parse(text)
  signal off syntax
  if parsed~isA(.MapCollection) then return parsed
  return .nil
bad:
  signal off syntax
  return .nil

::method pids
  lines = .P42hShell~readLines(self~pidFile)
  if lines == .nil then return .array~new
  return lines

/* dev11: a run is going when a process's command line holds its output folder followed by
   " plan42c=" (how command() builds it).  The first character is bracketed so the pattern
   cannot match the shell that runs pgrep. */
::method pattern
  expose settings
  use strict arg run
  dir = settings["work"] || "/" || run["name"]
  return "[" || dir~left(1) || "]" || dir~substr(2) || " plan42c="

::method alive
  use strict arg run
  r = .P42hShell~run("pgrep -f" .P42hShell~q(self~pattern(run)))
  return r["rc"] = 0

/* Per run: tasks with a folder, specs that pass --validate, the last "spent" figure, and state. */
::method status
  expose settings logging
  plog = logging~for(self, "CREDIT")
  total = 0
  do run over .FcCreditRun~plan
    dir = settings["work"] || "/" || run["name"]
    call SysFileTree dir || "/tasks/*", "found.", "DO"
    counts = self~validCounts(dir)
    spent = self~lastSpent(dir || "/run.log")
    total = total + spent
    s = "not started"
    if SysFileExists(dir || "/run.log") then s = "stopped or finished"
    if self~alive(run) then s = "running"
    plog~log(.Log~INFO, run["name"] run["model"] "tasks" found.0 "valid" counts[1] "(index, written at the end)" "spent" format(spent, , 4) "of" run["cap"] "USD;" s)
  end
  plog~log(.Log~INFO, "total spent" format(total, , 4) "USD (list prices; each run's figure counts from its last start)")
  return 0

::method lastSpent
  use strict arg logPath
  text = .P42hShell~readText(logPath)
  if text == .nil then return 0
  at = text~lastPos("spent ")
  if at = 0 then return 0
  parse value text~substr(at + 6) with amount .
  if datatype(amount, "N") then return amount
  return 0

/* dev13: plan42c again over every run folder's stored specs (a newer plan42c, or Plan42 with
   more capabilities), then the corpus report.  Only tasks the folder holds (taskList); a run
   still going is left alone.  No API call. */
::method revalidate
  expose settings logging
  plog = logging~for(self, "CREDIT")
  plog~log(.Log~INFO, "revalidate with" settings["plan42c"])
  if \SysFileExists(settings["plan42c"]) then do
    plog~log(.Log~ERROR, "plan42c not found:" settings["plan42c"])
    return 66
  end
  do name over .FcCorpusReport~defaultRuns
    run = .directory~new
    run["name"] = name
    dir = settings["work"] || "/" || name
    if \SysIsFileDirectory(dir || "/tasks") then iterate
    if self~alive(run) then do
      plog~log(.Log~WARN, "left alone:" name "is still running; revalidate it when it has finished")
      iterate
    end
    call SysFileTree dir || "/tasks/*", "found.", "DO"
    ids = .array~new
    do i = 1 to found.0
      if SysFileExists(found.i || "/plan42.json") then ids~append(filespec("name", found.i))
    end
    listPath = dir || "/revalidate.tasks"
    ignore = .P42hShell~writeText(listPath, ids~makeString("L", "0a"x) || "0a"x)
    q = .P42hShell
    c = "bash" q~q(settings["root"] || "/run.sh") q~q(settings["rosetta"]) q~q(settings["nodespec"]) q~q(dir)
    c = c "plan42c=" || q~q(settings["plan42c"]) "stages=validate revalidate=1 taskList=" || q~q(listPath)
    plog~log(.Log~INFO, "revalidating" name ids~items "specs")
    address system c
    plog~log(.Log~INFO, "revalidated" name "rc" rc)
  end
  return .FcCorpusReport~new(settings["work"], .FcCorpusReport~defaultRuns, logging)~build

::method stop
  expose logging
  plog = logging~for(self, "CREDIT")
  stopped = 0
  do run over .FcCreditRun~plan
    if self~alive(run) then do
      ignore = .P42hShell~run("pkill -f" .P42hShell~q(self~pattern(run)))
      plog~log(.Log~INFO, "stopped" run["name"])
      stopped = stopped + 1
    end
  end
  plog~log(.Log~INFO, "stopped" stopped "run(s); a stopped run resumes with ./credit.sh (its finished tasks are kept)")
  return 0


/* dev12: the corpus across runs.  runs: run folder names under work, in preference order (the
   first run with a valid spec for a task gives that task's best spec).  Reads record.json and
   plan42.validate.txt only; changes nothing in the run folders. */
::class FcCorpusReport public

::method module_version class
  return .FcRosettaBuild~VERSION
::method module_lastChanged class
  return .FcRosettaBuild~LAST_CHANGED
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method defaultRuns class
  return .array~of("p42-opus", "p42-opus-b", "p42-opus-gaps", "p42-sonnet-1", "p42-sonnet-2", "p42-haiku")

::method init
  expose work runs logging
  use strict arg work, runs, logging

::method num private
  use strict arg value
  if value == .nil then return 0
  if datatype(value, "N") then return value
  return 0

::method truth private
  use strict arg value
  if value == .nil then return .false
  return value == .true

::method build
  expose work runs logging
  plog = logging~for(self, "REPORT")
  outDir = work || "/corpus"
  call fcMkDirs outDir
  stats = .array~new
  best = .directory~new
  allTasks = .directory~new
  validRuns = .directory~new
  census = .directory~new
  censusModels = .directory~new
  do run over runs
    dir = work || "/" || run
    if \SysIsFileDirectory(dir || "/tasks") then iterate
    st = .directory~new
    st["run"] = run
    st["model"] = "?"
    do key over .array~of("records", "json", "valid", "invalid", "notJson", "repaired", "failed", "cost")
      st[key] = 0
    end
    call SysFileTree dir || "/tasks/*", "found.", "DO"
    do i = 1 to found.0
      folder = found.i
      rec = self~readJson(folder || "/record.json")
      if rec == .nil then iterate
      task = rec["task"]
      if task == .nil then iterate
      st["records"] = st["records"] + 1
      allTasks[task] = 1
      h = rec["haiku"]
      if h \== .nil then do
        if h["model"] \== .nil then st["model"] = h["model"]
        st["cost"] = st["cost"] + self~num(h["cost_usd"])
      end
      hr = rec["haiku_repair"]
      if hr \== .nil then st["cost"] = st["cost"] + self~num(hr["cost_usd"])
      if self~truth(rec["plan42_repaired"]) then st["repaired"] = st["repaired"] + 1
      if rec["plan42"] == .nil then st["failed"] = st["failed"] + 1
      else do
        if self~truth(rec["plan42_json"]) then st["json"] = st["json"] + 1
        else st["notJson"] = st["notJson"] + 1
      end
      pc = rec["plan42c"]
      if pc \== .nil then do
        if pc["validate_rc"] = 0 then do
          st["valid"] = st["valid"] + 1
          n = validRuns[task]
          if n == .nil then n = 0
          validRuns[task] = n + 1
          if best[task] == .nil then do
            b = .directory~new
            b["task"] = task
            b["run"] = run
            b["model"] = st["model"]
            b["spec"] = folder || "/plan42.json"
            if rec["plan42"] \== .nil then b["sha256"] = rec["plan42"]["sha256"]
            best[task] = b
          end
        end
        else do
          st["invalid"] = st["invalid"] + 1
          self~countProblems(folder || "/plan42.validate.txt", st["model"], census, censusModels)
        end
      end
    end
    stats~append(st)
    plog~log(.Log~INFO, run st["model"] "records" st["records"] "valid" st["valid"] "cost" format(st["cost"], , 4) "USD")
  end
  gaps = .array~new
  do task over allTasks~allIndexes~sort
    if best[task] == .nil then gaps~append(task)
  end
  ignore = .P42hShell~writeText(outDir || "/gaps.txt", gaps~makeString("L", "0a"x) || "0a"x)
  lines = .array~new
  do task over best~allIndexes~sort
    b = best[task]
    lines~append(.P42hJson~encode(b))
  end
  ignore = .P42hShell~writeText(outDir || "/best.jsonl", lines~makeString("L", "0a"x) || "0a"x)
  ignore = .P42hShell~writeText(outDir || "/census.tsv", self~censusText(census, censusModels))
  ignore = .P42hShell~writeText(outDir || "/summary.md", self~summaryText(stats, allTasks~items, best~items, gaps~items, validRuns, census))
  plog~log(.Log~INFO, "tasks" allTasks~items "with a valid spec" best~items "gaps" gaps~items "census entries" census~items)
  plog~log(.Log~INFO, "written:" outDir || "/summary.md best.jsonl gaps.txt census.tsv")
  return 0

::method readJson private
  use strict arg path
  if \SysFileExists(path) then return .nil
  signal on syntax name bad
  parsed = .P42hJson~parseFile(path)
  signal off syntax
  return parsed
bad:
  signal off syntax
  return .nil

/* plan42.validate.txt: the plan42.validate/4 object (unknown_ops, unknown_capabilities,
   field_problems, label_problems), or an older plain list of unknown ops. */
::method countProblems private
  use strict arg path, model, census, censusModels
  v = self~readJson(path)
  if v == .nil then return
  if v~isA(.Array) then do
    do e over v
      self~tally("op", self~nameOf(e), model, census, censusModels)
    end
    return
  end
  do kind over .array~of("unknown_ops", "unknown_capabilities", "field_problems", "label_problems")
    list = v[kind]
    if list == .nil then iterate
    if \list~isA(.Array) then iterate
    short = kind~changeStr("unknown_", "")~changeStr("_problems", "")
    do e over list
      self~tally(short, self~nameOf(e), model, census, censusModels)
    end
  end

::method nameOf private
  use strict arg entry
  if \entry~isA(.MapCollection) then return entry~string
  do key over .array~of("op", "name", "field", "label", "message")
    if entry[key] \== .nil then return entry[key]
  end
  return "(unnamed)"

::method tally private
  use strict arg kind, name, model, census, censusModels
  key = kind || "09"x || name
  n = census[key]
  if n == .nil then n = 0
  census[key] = n + 1
  m = censusModels[key]
  if m == .nil then m = ""
  if wordpos(model, m) = 0 then censusModels[key] = (m model)~strip

::method censusText private
  use strict arg census, censusModels
  rows = .array~new
  do key over census~allIndexes
    rows~append(right(census[key], 8, "0") || "09"x || key || "09"x || censusModels[key])
  end
  rows = rows~sort
  out = "count" || "09"x || "kind" || "09"x || "name" || "09"x || "models" || "0a"x
  do i = rows~items to 1 by -1
    parse value rows[i] with count "09"x rest
    out = out || (count + 0) || "09"x || rest || "0a"x
  end
  return out

::method summaryText private
  use strict arg stats, taskCount, bestCount, gapCount, validRuns, census
  nl = "0a"x
  t = "# free-coder Plan42 corpus report" || nl || nl
  t = t || "Written by oorexx_freecoder_rosetta" .FcRosettaBuild~VERSION "(Claude, Opus 5.5) from each run's record.json; costs are list prices." || nl || nl
  t = t || "| run | model | records | JSON | valid | invalid | not JSON | repaired | failed | cost USD | USD per valid |" || nl
  t = t || "|---|---|---|---|---|---|---|---|---|---|---|" || nl
  totalCost = 0
  do st over stats
    perValid = "-"
    if st["valid"] > 0 then perValid = format(st["cost"] / st["valid"], , 4)
    t = t || "|" st["run"] "|" st["model"] "|" st["records"] "|" st["json"] "|" st["valid"] "|" st["invalid"] "|" st["notJson"] "|" st["repaired"] "|" st["failed"] "|" format(st["cost"], , 2) "|" perValid "|" || nl
    totalCost = totalCost + st["cost"]
  end
  t = t || nl || "Total cost:" format(totalCost, , 2) "USD." || nl || nl
  one = 0
  two = 0
  more = 0
  do task over validRuns~allIndexes
    n = validRuns[task]
    if n = 1 then one = one + 1
    if n = 2 then two = two + 1
    if n > 2 then more = more + 1
  end
  t = t || "Tasks seen:" taskCount". With a valid spec from at least one run:" bestCount". Gaps (no valid spec anywhere):" gapCount "(gaps.txt)." || nl
  t = t || "Valid specs from exactly one run:" one"; from two:" two"; from three or more:" more"." || nl || nl
  t = t || "census.tsv lists" census~items "distinct unknown ops, capabilities, fields and label problems, with counts and the models that used them: what the models asked of Plan42 that it does not have." || nl
  return t


/* fcMkDirs: create a folder and any missing parents, one SysMkDir per level (SysMkDirPath is
   not in Tom's ooRexx 5.3; found by Tom's local run of dev2, 18 Dec 2026).  Answers .true when
   the folder exists afterwards. */
::routine fcMkDirs public
  use strict arg target
  parts = target~makeArray("/")
  built = ""
  if target~left(1) == "/" then built = "/"
  do part over parts
    if part == "" then iterate
    if built == "" | built == "/" then built = built || part
    else built = built || "/" || part
    if \SysIsFileDirectory(built) then call SysMkDir built
  end
  return SysIsFileDirectory(target)

::requires "P42hSupport.cls"
::requires "AnthropicMessages.cls"
::requires "AnthropicProvider.cls"
::requires "OpenAICompatProvider.cls"
::requires "SecretBroker.cls"
