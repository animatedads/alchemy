/* test_fc_rosetta.rex -- offline test of oorexx_freecoder_rosetta (no network, fake curl)
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 18 Dec 2026.
 * Run through tests/run_tests.sh (sets REXX_PATH).  Prints PASS/FAIL lines; exit 0 only if all pass.
 */
parse source . . me
root = filespec("location", me) || ".."
fx = root || "/tests/fixtures"
fails = 0
checks = 0

/* ---- unit: fence extraction and module names ---- */
f = .FcFence~extract("intro" || "0a"x || "```json" || "0a"x || '{"a":1}' || "0a"x || "```" || "0a"x || "outro")
call check f["fenced"] & f["closed"], "fence: fenced and closed"
call check f["code"] == '{"a":1}' || "0a"x, "fence: code between the fences only, ending in a newline"
f = .FcFence~extract("```python" || "0a"x || "def main():" || "0a"x || "    pass")
call check f["fenced"] & \f["closed"], "fence: cut-off block is fenced, not closed"
f = .FcFence~extract("plain prose")
call check \f["fenced"] & f["code"] == "plain prose", "fence: no fence answers the whole text"
t = .FcRosettaTask~new("100-doors", "", "")
call check t~moduleName == "T_100_doors", "module name: 100-doors -> T_100_doors ("t~moduleName")"
t = .FcRosettaTask~new("Hello world/Text", "", "")
call check t~moduleName == "Hello_world_Text", "module name: slash and space become _ ("t~moduleName")"

/* ---- bracket diagnosis (dev7) ---- */
call check .FcJsonBrackets~diagnose('{"a":[1,2]}') == "", "brackets: balanced text answers empty"
call check .FcJsonBrackets~diagnose('{"a":"}]{"}') == "", "brackets: brackets inside strings are ignored"
call check .FcJsonBrackets~diagnose('{"a":"\"}"}') == "", "brackets: escaped quote stays inside the string"
d = .FcJsonBrackets~diagnose('{"a":[1,2}}')
call check d~pos("line 1 column 10") > 0 & d~pos("opened at line 1 column 6") > 0, "brackets: } closing a [ found by line and column ("d")"
d = .FcJsonBrackets~diagnose("{" || "0a"x || '"a":[1')
call check d~pos("still open") > 0 & d~pos("line 2 column 5") > 0, "brackets: unclosed [ reported ("d")"
d = .FcJsonBrackets~diagnose("{}}")
call check d~pos("nothing open") > 0, "brackets: extra } reported ("d")"

/* ---- spec label and price card (dev8) ---- */
call check .FcPlan42Writer~specLabel("# title" || "0a"x || "Version: 1.9 (dev25, 24 Dec 2026)" || "0a"x) == "1.9", "spec label: 1.9 from the Version: line"
call check .FcPlan42Writer~specLabel("no version here") == "", "spec label: none answers empty"
call check .FcPriceCard~costUsd("claude-haiku-5-5", 1000000, 0, 0, 0) = 0.10, "price card: Haiku 5.5 input 0.10 USD a million"
call check .FcPriceCard~costUsd("claude-sonnet-5-5", 0, 1000000, 0, 0) = 10, "price card: Sonnet 5.5 output 10 USD a million"
call check .FcPriceCard~costUsd("claude-opus-5-5", 0, 0, 1000000, 1000000) = 5.20, "price card: Opus 5.5 cache write 5 + cache read 0.20"
call check \.FcPriceCard~knows("claude-unknown-1"), "price card: unknown model has no price"
call check .FcPriceCard~costUsd("claude-unknown-1", 1, 1, 1, 1) == "", "price card: unknown model cost is empty"

/* ---- fcMkDirs (dev3) ---- */
deep = "/tmp/fc_mkdirs_" || .dateTime~new~microseconds || "/a/b/c"
call check fcMkDirs(deep), "fcMkDirs: nested folders created"
call check fcMkDirs(deep), "fcMkDirs: existing folder is fine"
ignore = .P42hShell~run("rm -rf" .P42hShell~q(deep~left(deep~pos("/a/b/c") - 1)))

/* ---- task listing ---- */
tasks = .FcRosettaTasks~scan(fx || "/rosetta")
call check tasks~items = 4, "scan: 4 tasks with a statement (NoStatement skipped), got" tasks~items
call check tasks[1]~id == "Alpha-Task", "scan: sorted by id"
call check tasks[1]~url == "http://example.invalid/wiki/Alpha_Task", "scan: url from 00-META.yaml"

/* ---- end to end through run.sh with the fake curl ---- */
work = "/tmp/fc_rosetta_test_" || .dateTime~new~microseconds
out = work || "/out"
fake = work || "/fake"
call fcMkDirs fake
env = "ANTHROPIC_API_KEY=FAKE-ANT-KEY-5150 FC_FAKE_DIR=" || fake
cmd = env "bash" root"/run.sh" fx"/rosetta" fx"/node_spec.md" out "curl="fx"/fake_curl.sh retrySeconds=0 plan42c="fx"/fake_plan42c.py"
r = .P42hShell~run(cmd)
do line over r["out"]
  say "  run1|" line
end
do line over r["err"]
  say "  run1!" line
end
call check r["rc"] = 0, "run 1: exit 0 (rc" r["rc"]")"

calls = .P42hShell~readLines(fake || "/calls.log")
if calls == .nil then calls = .array~new
call check calls~items = 13, "run 1: 7 Anthropic calls (Gamma retried once, Beta and Delta repaired once) + 3 python + 3 unittest bridge calls, got" calls~items
callText = calls~makeString("L", "0a"x)
call check callText~pos("anthropic-repair Delta-Task line-47-col-8") > 0, "run 1: Delta's repair request carries the bracket diagnosis (line 47 column 8)"

alpha = out || "/tasks/Alpha-Task"
call check SysFileExists(alpha || "/plan42.json"), "alpha: plan42.json stored"
spec = .P42hJson~parseFile(alpha || "/plan42.json")
call check spec["module"] == "Alpha_Task", "alpha: plan42.json parses, module Alpha_Task"
py = .P42hShell~readText(alpha || "/python.py")
if py == .nil then py = ""
call check py~pos("def main():") > 0, "alpha: python.py stored with def main()"
call check py~pos("```") = 0, "alpha: python.py has no fence lines"
rec = .P42hJson~parseFile(alpha || "/record.json")
call check rec["url"] == "http://example.invalid/wiki/Alpha_Task", "alpha record: url"
call check rec["statement_sha256"]~length = 64, "alpha record: statement sha256"
call check rec["haiku"]["cache_read_tokens"] = 900, "alpha record: Haiku cache-read tokens"
call check rec["haiku"]["cost_usd"] = 0.000184, "alpha record: cost from the price card, 150 in + 320 out + 900 cache read = 0.000184 USD ("rec["haiku"]["cost_usd"]")"
call check rec["lower"]["output_tokens"] = 60, "alpha record: bridge output tokens"
call check rec["plan42"]["sha256"]~length = 64, "alpha record: plan42 sha256"
call check rec["lower"]["sha256"]~length = 64, "alpha record: python sha256"
call check rec["plan42c"]["validate_rc"] = 0, "alpha record: plan42c --validate rc 0"
call check rec["plan42c"]["python3_status"] == "native", "alpha record: python3 compatibility native"
call check SysFileExists(alpha || "/python.plan42c.py"), "alpha: plan42c's own Python kept as python.plan42c.py"
call check rec["plan42c"]["python_sha256"]~length = 64, "alpha record: plan42c Python sha256"
call check rec["haiku"]["wall_ms"] \== .nil, "alpha record: Haiku wall time measured here"
call check rec["unittest"]["output_tokens"] = 70, "alpha record: unittest output tokens"
call check rec["unittest"]["note"]~pos("not run") > 0, "alpha record: unittest marked stored, not run"
ut = .P42hShell~readText(alpha || "/test_python.py")
if ut == .nil then ut = ""
call check ut~pos("from python import *") > 0, "alpha: test_python.py stored"
call check ut~pos("```") = 0, "alpha: test_python.py has no fence lines"

beta = out || "/tasks/Beta-Task"
call check \SysFileExists(beta || "/plan42.json"), "beta: prose reply is not stored as plan42.json"
call check SysFileExists(beta || "/plan42.reply.txt"), "beta: prose reply kept as plan42.reply.txt"
call check SysFileExists(beta || "/plan42.repair.reply.txt"), "beta: repair reply kept as plan42.repair.reply.txt"
call check \SysFileExists(beta || "/python.py"), "beta: no python without a JSON plan42"
rec = .P42hJson~parseFile(beta || "/record.json")
call check rec["plan42_repaired"] == .false, "beta record: repair tried, still not JSON"
call check rec["haiku_repair"]["output_tokens"] = 320, "beta record: repair call recorded"

delta = out || "/tasks/Delta-Task"
call check SysFileExists(delta || "/plan42.json"), "delta: repaired spec stored as plan42.json"
spec = .P42hJson~parseFile(delta || "/plan42.json")
call check spec["module"] == "Delta_Task", "delta: repaired plan42.json parses, module Delta_Task"
call check SysFileExists(delta || "/plan42.reply.txt"), "delta: broken first reply kept as plan42.reply.txt"
call check SysFileExists(delta || "/plan42.repair.reply.txt"), "delta: repair reply kept"
rec = .P42hJson~parseFile(delta || "/record.json")
call check rec["plan42_repaired"] == .true, "delta record: plan42_repaired true"
call check rec["haiku_repair"]["problem"]~pos("line 47 column 8") > 0, "delta record: repair problem by line and column"
call check rec["plan42_unrepaired"]["sha256"]~length = 64, "delta record: unrepaired spec's sha256 kept"
call check rec["plan42"]["sha256"] \== rec["plan42_unrepaired"]["sha256"], "delta record: plan42 sha256 is the repaired spec's"
call check SysFileExists(delta || "/python.py"), "delta: python.py from the repaired spec"

gamma = out || "/tasks/Gamma-Task"
rec = .P42hJson~parseFile(gamma || "/record.json")
call check rec["haiku"]["attempts"] = 2, "gamma: overloaded once, retried, attempts 2"
call check SysFileExists(gamma || "/python.py"), "gamma: python.py stored after the retry"
call check rec["plan42c"]["validate_rc"] = 4, "gamma: invented op -> plan42c --validate rc 4"
call check rec["plan42c"]["python3_status"] == "runtime_unresolved", "gamma: python3 compatibility runtime_unresolved"
vt = .P42hShell~readText(gamma || "/plan42.validate.txt")
if vt == .nil then vt = ""
call check vt~pos("made_up_op") > 0, "gamma: unknown op kept in plan42.validate.txt (needs-node census)"

index = .P42hShell~readLines(out || "/index.jsonl")
if index == .nil then index = .array~new
call check index~items = 4, "index.jsonl: 4 records, got" index~items
call check SysFileExists(out || "/run.log"), "run.log written"
logText = .P42hShell~readText(out || "/run.log")
if logText == .nil then logText = ""
call check logText~pos("hashes: crypto Foreign Runtime") > 0, "hashing through the Foreign Runtime (Tom's rule: native ooRexx is fallover only)"

/* ---- the key and the statement text are never stored ---- */
g = .P42hShell~run("grep -rlF FAKE-ANT-KEY-5150" .P42hShell~q(out))
call check g["out"]~items = 0, "no output file (run.log included) holds the key"
g = .P42hShell~run("grep -rlE 'ALPHA-STATEMENT-MARKER|BETA-STATEMENT-MARKER|GAMMA-STATEMENT-MARKER|DELTA-STATEMENT-MARKER'" .P42hShell~q(out))
call check g["out"]~items = 0, "no output file holds statement text"

/* ---- run 2: everything kept, no calls ---- */
r = .P42hShell~run(cmd)
call check r["rc"] = 0, "run 2: exit 0"
calls = .P42hShell~readLines(fake || "/calls.log")
call check calls~items = 13, "run 2: resumed, no new calls; Beta's failed repair is not asked again (calls" calls~items")"

/* ---- stage selection and limits ---- */
out2 = work || "/out2"
cmd2 = env "bash" root"/run.sh" fx"/rosetta" fx"/node_spec.md" out2 "curl="fx"/fake_curl.sh retrySeconds=0 stages=plan42 only=Alpha-Task"
r = .P42hShell~run(cmd2)
call check r["rc"] = 0, "stages=plan42 only=Alpha-Task: exit 0"
call check SysFileExists(out2 || "/tasks/Alpha-Task/plan42.json"), "stages=plan42: plan42 written"
call check \SysFileExists(out2 || "/tasks/Alpha-Task/python.py"), "stages=plan42: no python"
call check \SysFileExists(out2 || "/tasks/Alpha-Task/plan42.validate.txt"), "stages=plan42: no validate (and no plan42c given)"
call check \SysFileExists(out2 || "/tasks/Alpha-Task/test_python.py"), "stages=plan42: no unittest"
call check \SysFileExists(out2 || "/tasks/Beta-Task"), "only=Alpha-Task: Beta untouched"

/* ---- bridge prompt gate (dev7) ---- */
before = .P42hShell~readLines(fake || "/calls.log")~items
out3 = work || "/out3"
cmd3 = env "bash" root"/run.sh" fx"/rosetta" fx"/node_spec.md" out3 "curl="fx"/fake_curl.sh retrySeconds=0 stages=plan42,python only=Alpha-Task bridgeMaxPromptTokens=10"
r = .P42hShell~run(cmd3)
call check r["rc"] = 0, "gate: exit 0 (a skip is not a failure)"
calls = .P42hShell~readLines(fake || "/calls.log")
call check calls~items = before + 1, "gate: only the Haiku call, no bridge call (new calls" calls~items - before")"
call check \SysFileExists(out3 || "/tasks/Alpha-Task/python.py"), "gate: no python.py"
rec = .P42hJson~parseFile(out3 || "/tasks/Alpha-Task/record.json")
call check rec["lower"]["skipped"] == "too_long", "gate: record says skipped too_long"
call check rec["lower"]["estimated_prompt_tokens"] > 10, "gate: estimated prompt tokens recorded"

/* ---- resume repairs a stored non-JSON reply instead of writing afresh (dev7) ---- */
out4 = work || "/out4"
before = calls~items
cmd4 = env "bash" root"/run.sh" fx"/rosetta" fx"/node_spec.md" out4 "curl="fx"/fake_curl.sh retrySeconds=0 stages=plan42 only=Delta-Task"
r = .P42hShell~run(cmd4 "repairs=0")
call check r["rc"] = 0, "repairs=0: exit 0"
call check \SysFileExists(out4 || "/tasks/Delta-Task/plan42.json"), "repairs=0: broken reply not stored as plan42.json"
call check \SysFileExists(out4 || "/tasks/Delta-Task/plan42.repair.reply.txt"), "repairs=0: no repair asked"
r = .P42hShell~run(cmd4)
calls = .P42hShell~readLines(fake || "/calls.log")
call check calls~items = before + 2, "resume: one fresh write, then one repair (new calls" calls~items - before")"
call check calls[calls~items]~pos("anthropic-repair Delta-Task") = 1, "resume: the second call is a repair, not a fresh write"
call check SysFileExists(out4 || "/tasks/Delta-Task/plan42.json"), "resume: repaired plan42.json stored"

/* ---- dev8: model refused without a price, cost cap, every=, shard= ---- */
base = env "bash" root"/run.sh" fx"/rosetta" fx"/node_spec.md"
r = .P42hShell~run(base work"/out5 curl="fx"/fake_curl.sh retrySeconds=0 stages=plan42 haikuModel=claude-unknown-1")
call check r["rc"] = 64, "unknown model refused before any call (rc" r["rc"]")"
before = .P42hShell~readLines(fake || "/calls.log")~items
r = .P42hShell~run(base work"/out6 curl="fx"/fake_curl.sh retrySeconds=0 stages=plan42 maxCostUsd=0.0000001")
calls = .P42hShell~readLines(fake || "/calls.log")
call check calls~items = before + 1, "cost cap: one task, then stop (new calls" calls~items - before")"
call check SysFileExists(work"/out6/tasks/Alpha-Task/plan42.json") & \SysFileExists(work"/out6/tasks/Beta-Task"), "cost cap: Alpha done, Beta not started"
logText = .P42hShell~readText(work"/out6/run.log")
if logText == .nil then logText = ""
call check logText~pos("cost cap reached") > 0, "cost cap: run.log says why it stopped"
r = .P42hShell~run(base work"/out7 curl="fx"/fake_curl.sh retrySeconds=0 stages=plan42 every=2")
call check r["rc"] = 0, "every=2: exit 0"
call check SysFileExists(work"/out7/tasks/Alpha-Task") & SysFileExists(work"/out7/tasks/Delta-Task"), "every=2: tasks 1 and 3 (Alpha, Delta)"
call check \SysFileExists(work"/out7/tasks/Beta-Task") & \SysFileExists(work"/out7/tasks/Gamma-Task"), "every=2: tasks 2 and 4 skipped"
r = .P42hShell~run(base work"/out8 curl="fx"/fake_curl.sh retrySeconds=0 stages=plan42 shard=2/2")
call check r["rc"] = 0, "shard=2/2: exit 0"
call check SysFileExists(work"/out8/tasks/Beta-Task") & SysFileExists(work"/out8/tasks/Gamma-Task"), "shard=2/2: tasks 2 and 4 (Beta, Gamma)"
call check \SysFileExists(work"/out8/tasks/Alpha-Task") & \SysFileExists(work"/out8/tasks/Delta-Task"), "shard=2/2: tasks 1 and 3 left to shard 1"
r = .P42hShell~run(base work"/out9 curl="fx"/fake_curl.sh stages=plan42 shard=3/2")
call check r["rc"] = 64, "shard=3/2 refused (rc" r["rc"]")"

/* ---- dev9: credit.sh, key from stdin, the four runs in turn, status ---- */
cw = work || "/credit"
copts = "rosetta="fx"/rosetta nodespec="fx"/node_spec.md plan42c="fx"/fake_plan42c.py work="cw "curl="fx"/fake_curl.sh retrySeconds=0 background=0"
r = .P42hShell~run("printf '%s\n' FAKE-ANT-KEY-5150 | FC_FAKE_DIR=" || fake "bash" root"/credit.sh start" copts)
do line over r["out"]
  say "  credit|" line
end
call check r["rc"] = 0, "credit.sh start: exit 0 (rc" r["rc"]")"
call check SysFileExists(cw"/p42-haiku/index.jsonl"), "credit: Haiku run written"
call check SysFileExists(cw"/p42-haiku/tasks/Gamma-Task"), "credit: Haiku takes every task"
call check SysFileExists(cw"/p42-sonnet-1/tasks/Alpha-Task") & SysFileExists(cw"/p42-sonnet-1/tasks/Delta-Task") & \SysFileExists(cw"/p42-sonnet-1/tasks/Beta-Task"), "credit: Sonnet shard 1/2 takes tasks 1 and 3"
call check SysFileExists(cw"/p42-sonnet-2/tasks/Beta-Task") & SysFileExists(cw"/p42-sonnet-2/tasks/Gamma-Task") & \SysFileExists(cw"/p42-sonnet-2/tasks/Alpha-Task"), "credit: Sonnet shard 2/2 takes tasks 2 and 4"
call check SysFileExists(cw"/p42-opus/tasks/Alpha-Task") & \SysFileExists(cw"/p42-opus/tasks/Beta-Task"), "credit: Opus takes every 4th task"
models = .P42hShell~readText(fake || "/models.log")
if models == .nil then models = ""
call check models~pos('"model":"claude-sonnet-5-5"') > 0 & models~pos('"model":"claude-opus-5-5"') > 0, "credit: Sonnet 5.5 and Opus 5.5 asked for"
call check SysFileExists(cw"/p42-sonnet-1/tasks/Alpha-Task/plan42.json") & SysFileExists(cw"/p42-opus/tasks/Alpha-Task/plan42.json"), "credit: Sonnet and Opus calls answered (adaptive thinking, effort low)"
call check SysFileExists(cw"/p42-runs.txt"), "credit: run list p42-runs.txt written"
clog = .P42hShell~readText(cw"/credit.log")
if clog == .nil then clog = ""
call check clog~pos("kit: API key present (not shown)") > 0 & clog~pos("spec label 1.9") > 0, "credit.log: kit checked, key present, spec label 1.9"
call check clog~pos("check: rc") > 0 & clog~pos("specs pass plan42c --validate") > 0, "credit.log: the 5-task check ran first"
g = .P42hShell~run("grep -rlF FAKE-ANT-KEY-5150" .P42hShell~q(cw))
call check g["out"]~items = 0, "credit: no file (logs, run list, records) holds the key"
r = .P42hShell~run("bash" root"/credit.sh status work="cw)
statusText = r["out"]~makeString("L", "0a"x)
call check r["rc"] = 0 & statusText~pos("p42-sonnet-2") > 0 & statusText~pos("total spent") > 0, "credit.sh status: every run and the total"
r = .P42hShell~run("printf '\n' | bash" root"/credit.sh start" copts)
call check r["rc"] = 64, "credit.sh start with an empty key refused (rc" r["rc"]")"
r = .P42hShell~run("printf '%s\n' FAKE-ANT-KEY-5150 | FC_FAKE_DIR=" || fake "bash" root"/credit.sh start" copts "rosetta=/nonexistent")
call check r["rc"] = 66, "credit.sh start with a missing kit item refused (rc" r["rc"]")"

/* ---- dev12: report over the credit runs, and taskList= ---- */
r = .P42hShell~run("bash" root"/credit.sh report work="cw)
call check r["rc"] = 0, "credit.sh report: exit 0 (rc" r["rc"]")"
gapsText = .P42hShell~readText(cw"/corpus/gaps.txt")
if gapsText == .nil then gapsText = ""
call check gapsText~pos("Beta-Task") > 0 & gapsText~pos("Gamma-Task") > 0, "report: gaps are Beta (never JSON) and Gamma (never valid)"
call check gapsText~pos("Alpha-Task") = 0 & gapsText~pos("Delta-Task") = 0, "report: Alpha and Delta are not gaps"
bestLines = .P42hShell~readLines(cw"/corpus/best.jsonl")
call check bestLines \== .nil, "report: best.jsonl written"
if bestLines \== .nil then do
  b1 = .P42hJson~parse(bestLines[1])
  call check b1["task"] == "Alpha-Task" & b1["run"] == "p42-opus", "report: Alpha's best spec is Opus's (first in preference order)"
end
censusText = .P42hShell~readText(cw"/corpus/census.tsv")
if censusText == .nil then censusText = ""
call check censusText~pos("made_up_op") > 0, "report: census counts Gamma's invented op"
summaryText = .P42hShell~readText(cw"/corpus/summary.md")
if summaryText == .nil then summaryText = ""
call check summaryText~pos("| p42-sonnet-1 |") > 0 & summaryText~pos("Gaps (no valid spec anywhere): 2") > 0, "report: summary has every run and 2 gaps"
call check \SysFileExists(cw"/p42-opus/tasks/Alpha-Task/report.txt"), "report: run folders left unchanged"
tl = work || "/tasklist.txt"
ignore = .P42hShell~writeText(tl, "Beta-Task" || "0a"x || "Gamma-Task" || "0a"x)
r = .P42hShell~run(env "bash" root"/run.sh" fx"/rosetta" fx"/node_spec.md" work"/out10 curl="fx"/fake_curl.sh retrySeconds=0 stages=plan42 taskList="tl)
call check r["rc"] = 0, "taskList: exit 0"
call check SysFileExists(work"/out10/tasks/Beta-Task") & SysFileExists(work"/out10/tasks/Gamma-Task") & \SysFileExists(work"/out10/tasks/Alpha-Task"), "taskList: only the listed tasks"
r = .P42hShell~run(env "bash" root"/run.sh" fx"/rosetta" fx"/node_spec.md" work"/out11 curl="fx"/fake_curl.sh stages=plan42 taskList=/nonexistent/list.txt")
call check r["rc"] = 66, "taskList: missing file refused (rc" r["rc"]")"

/* ---- dev13: revalidate after Plan42 learns the missing op ---- */
r = .P42hShell~run("FAKE_P42_KNOWS=made_up_op bash" root"/credit.sh revalidate work="cw "rosetta="fx"/rosetta nodespec="fx"/node_spec.md plan42c="fx"/fake_plan42c.py")
call check r["rc"] = 0, "credit.sh revalidate: exit 0 (rc" r["rc"]")"
rec = .P42hJson~parseFile(cw"/p42-haiku/tasks/Gamma-Task/record.json")
call check rec["plan42c"]["validate_rc"] = 0, "revalidate: Gamma valid once Plan42 knows its op"
call check rec["plan42c_before"]["validate_rc"] = 4, "revalidate: earlier result kept as plan42c_before"
gapsText = .P42hShell~readText(cw"/corpus/gaps.txt")
if gapsText == .nil then gapsText = ""
call check gapsText~pos("Gamma-Task") = 0 & gapsText~pos("Beta-Task") > 0, "revalidate: report rewritten, Gamma no longer a gap, Beta still one"
call check \SysFileExists(cw"/p42-opus/tasks/Beta-Task"), "revalidate: no folders made for tasks a run never had"

/* ---- dev11: background start returns at once, runs go on their own, a running run is left alone ---- */
cb = work || "/creditbg"
bopts = "rosetta="fx"/rosetta nodespec="fx"/node_spec.md plan42c="fx"/fake_plan42c.py work="cb "curl="fx"/fake_curl.sh retrySeconds=0 check=0"
t0 = .dateTime~new
r = .P42hShell~run("printf '%s\n' FAKE-ANT-KEY-5150 | FC_FAKE_DIR=" || fake "timeout 60 bash" root"/credit.sh start" bopts)
secs = (.dateTime~new - t0)~totalSeconds
call check r["rc"] = 0, "background start: exit 0, not hung (rc" r["rc"]", 124 = timed out)"
call check secs < 30, "background start: returned in" format(secs, , 1) "s"
done = .false
do 120
  g = .P42hShell~run("pgrep -f" .P42hShell~q("[" || cb~left(1) || "]" || cb~substr(2) || "/p42-"))
  if g["rc"] \= 0 then do
    done = .true
    leave
  end
  call SysSleep 0.5
end
call check done, "background start: the four runs finished on their own"
call check SysFileExists(cb"/p42-sonnet-2/index.jsonl") & SysFileExists(cb"/p42-opus/index.jsonl"), "background start: every run wrote its index"
call check SysFileExists(cb"/p42-haiku.pid"), "background start: pid kept in p42-haiku.pid"
r = .P42hShell~run("bash" root"/credit.sh status work="cb)
statusText = r["out"]~makeString("L", "0a"x)
call check statusText~pos("stopped or finished") > 0 & statusText~pos("running") = 0, "status after the runs: stopped or finished, none running"

/* ---- dev15: credit.sh picks the newest Plan42 ---- */
pk = work || "/packages"
do v over .array~of("dev9", "dev10", "dev11")
  call fcMkDirs pk"/plan42_alchemy_bridge_v0.1-"v"/tools"
  if v \== "dev11" then ignore = .P42hShell~writeText(pk"/plan42_alchemy_bridge_v0.1-"v"/tools/plan42c.py", "#"v || "0a"x)
end
got = .FcCreditRun~latestPlan42(pk)
call check got~right(5) == "dev10", "latest Plan42: dev10 beats dev9; dev11 without plan42c.py skipped (got" got")"
call check .FcCreditRun~latestPlan42(work || "/nothing-here") == "", "latest Plan42: none found gives the empty string"

/* ---- the prompt's file rule (dev17) ---- */
promptText = .P42hShell~readText(root"/prompts/plan42_system.txt")
call check promptText~pos("0a"x || "10. File capabilities take a path relative") > 0, "prompt: rule 10, file paths are relative"
call check promptText~pos("/dev/stdin") > 0 & promptText~pos("Standard input (the keyboard) is not a file") > 0, "prompt: rule 10, standard input is not a file"

/* ---- every class answers module_version and module_lastChanged ---- */
do cls over .array~of(.FcRosettaBuild, .FcRosettaTask, .FcRosettaTasks, .FcFence, .FcJsonBrackets, .FcPriceCard, .FcCreditRun, .FcCorpusReport, .FcPlan42Writer, .FcPythonLowerer, .FcTestWriter, .FcPlan42Check, .FcStore, .FcRosettaRun)
  call check cls~module_version == "0.1-dev18" & cls~module_lastChanged == "2026-12-31", cls~id "module_version/module_lastChanged"
end

ignore = .P42hShell~run("rm -rf" .P42hShell~q(work))
if fails = 0 then say "PASS fc_rosetta:" checks "checks"
else say "FAIL fc_rosetta:" fails "of" checks "checks failed"
exit (fails > 0)

check: procedure expose fails checks
  use arg ok, label
  checks = checks + 1
  if ok == .true then say "ok   " label
  else do
    fails = fails + 1
    say "FAIL " label
  end
  return

::requires "FcRosetta.cls"
