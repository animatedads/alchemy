/* fc_credit_run.rex -- the ooRexx side of credit.sh (dev9): Tom's API-credit Plan42 runs.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 24 Dec 2026.
 *
 * usage (through credit.sh, which sets REXX_PATH and, for start, asks for the key):
 *   ./credit.sh [start] [option=value ...]   kit check, 5-task Haiku check, then the four capped runs
 *   ./credit.sh status  [option=value ...]   tasks, valid specs, spend and state of each run
 *   ./credit.sh stop    [option=value ...]   stop the runs started by start
 *   ./credit.sh revalidate [option=value ...] (dev13) plan42c again over every run's stored specs
 *                                            (plan42= or plan42c= a newer Plan42), then report; no key
 *   ./credit.sh report  [option=value ...]   (dev12) combine every run: <work>/corpus/summary.md,
 *                                            best.jsonl, gaps.txt, census.tsv
 *
 * options (Tom's PC defaults)
 *   rosetta=~/Downloads/openvino_npu_openai_bridge_v0.1-dev2/RosettaCodeData
 *   plan42=the highest ~/alchemy-autobuild/repo/packages/plan42_alchemy_bridge_v0.1-devN (dev15)
 *   nodespec=PLAN42/spec/PLAN42_NODE_SPECIFICATION.md   plan42c=PLAN42/tools/plan42c.py
 *   work=~/work            the four output folders, credit.log and p42-runs.txt go here
 *   background=1           0 runs them one after another in the foreground (offline test)
 *   check=1                0 skips the 5-task check
 *   curl=  retrySeconds=   passed to run.sh when given (offline test)
 *   runs=a,b,c             (report) run folders in preference order; default Opus, Opus-b,
 *                          Opus-gaps, Sonnet-1, Sonnet-2, Haiku
 *
 * The runs (FcCreditRun~plan): Haiku 5.5 all tasks cap $5; Sonnet 5.5 shard 1/2 cap $30;
 * Sonnet 5.5 shard 2/2 cap $30; Opus 5.5 every 4th task cap $23.  Total $88.
 */
parse arg mode options
mode = mode~strip~lower
if mode = "" then mode = "start"
if mode~pos("=") > 0 then do
  options = mode options
  mode = "start"
end
home = value("HOME", , "ENVIRONMENT")
opt = .directory~new
opt["rosetta"] = home || "/Downloads/openvino_npu_openai_bridge_v0.1-dev2/RosettaCodeData"
opt["plan42"] = ""
opt["nodespec"] = ""
opt["plan42c"] = ""
opt["work"] = home || "/work"
opt["background"] = 1
opt["check"] = 1
opt["curl"] = ""
opt["retrySeconds"] = ""
opt["runs"] = ""
do word over options~space~makeArray(" ")
  parse var word key "=" val
  found = .false
  do known over opt~allIndexes
    if known~caselessEquals(key) then do
      opt[known] = val
      found = .true
    end
  end
  if \found then do
    say "unknown option:" key
    exit 64
  end
end
chosen = ""
if opt["plan42"] = "" then do
  chosen = .FcCreditRun~latestPlan42(home || "/alchemy-autobuild/repo/packages")
  opt["plan42"] = chosen
end
if opt["nodespec"] = "" then opt["nodespec"] = opt["plan42"] || "/spec/PLAN42_NODE_SPECIFICATION.md"
if opt["plan42c"] = "" then opt["plan42c"] = opt["plan42"] || "/tools/plan42c.py"

parse source . . me
opt["root"] = filespec("location", me) || ".."

signal on syntax name failed
call fcMkDirs opt["work"]
logging = .P42hLogging~new("free-coder-credit", opt["work"] || "/credit.log", .true)
logging~watch("FcCreditRun", "CREDIT")
logging~watch("FcCorpusReport", "REPORT")
runner = .FcCreditRun~new(opt, logging)
if chosen \== "" & (mode = "start" | mode = "revalidate") then do
  plog = logging~for(runner, "CREDIT")
  plog~log(.Log~INFO, "Plan42 chosen (highest dev with plan42c):" chosen)
end
select
  when mode = "start" then answer = runner~start
  when mode = "status" then answer = runner~status
  when mode = "stop" then answer = runner~stop
  when mode = "revalidate" then answer = runner~revalidate
  when mode = "report" then do
    runs = .FcCorpusReport~defaultRuns
    if opt["runs"] \= "" then runs = opt["runs"]~makeArray(",")
    answer = .FcCorpusReport~new(opt["work"], runs, logging)~build
  end
  otherwise do
    say "mode must be start, status, stop, report or revalidate:" mode
    answer = 64
  end
end
logging~close
exit answer

failed:
  say "fc_credit_run: SYNTAX rc="rc "line="sigl "condition="condition("C") "detail="condition("D")
  exit 70

::requires "FcRosetta.cls"
