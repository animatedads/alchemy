/* fc_rosetta.rex -- Rosetta Code task statements -> Plan42 (Claude Haiku) -> Python (local 1.3B)
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 18 Dec 2026.
 *
 * usage: rexx bin/fc_rosetta.rex rosettaRoot nodeSpec outDir [option=value ...]
 *
 *   rosettaRoot   a RosettaCodeData checkout (only Task/<id>/00-TASK.txt and 00-META.yaml are read)
 *   nodeSpec      Plan42's PLAN42_NODE_SPECIFICATION.md (sent to Haiku as the cached system prompt)
 *   outDir        results: tasks/<id>/{plan42.json, python.py, python.plan42c.py, test_python.py, record.json}, index.jsonl, run.log
 *
 * options
 *   stages=plan42,validate,python,unittest   which stages to run (a stage already done is kept)
 *   plan42c=PATH              plan42c.py (Plan42 dev9 or later) for the validate stage; empty = skip it
 *   unittestMaxTokens=1024
 *   limit=N                   first N tasks only (0 = all)
 *   only=id,id                these task ids only
 *   haikuModel=claude-haiku-5-5   haikuMaxTokens=8192   haikuTimeout=120
 *   bridge=http://127.0.0.1:8009/v1/chat/completions
 *   bridgeModel=deepseek-coder-1.3b-openvino   lowerMaxTokens=1024   lowerTimeout=300
 *   retries=3   retrySeconds=20   stopAfterFailures=5
 *   repairs=1                 (dev7) a Haiku reply that is not JSON gets one repair request; 0 = none
 *   bridgeMaxPromptTokens=2000  (dev7) bridge requests whose prompt is estimated over this are
 *                             not sent (record: skipped too_long); 0 = no gate
 *   maxCostUsd=5              (dev8) stop before the next task once this run has spent this much
 *                             (USD, list prices from FcPriceCard); 0 = no cap
 *   every=1                   (dev8) every Nth task only (1 = all)
 *   shard=1/1                 (dev8) task i when i mod N = K-1; give each shard its own outDir
 *   revalidate=0              (dev13) 1 runs plan42c again on specs that already have a result
 *                             (earlier result kept as plan42c_before); use with stages=validate
 *   taskList=FILE             (dev12) only the task ids listed in FILE, one per line (for example
 *                             the gaps.txt that ./credit.sh report writes)
 *   haikuModel= may name claude-haiku-5-5, claude-sonnet-5-5 or claude-opus-5-5 (dev8)
 *   curl=curl                 (tests substitute a fake curl)
 *
 * Credentials: the Anthropic key is read from the environment variable ANTHROPIC_API_KEY by
 * the estate Secret Broker; the estate Anthropic client gives it to curl on stdin only.  It is
 * never on the command line, in a file written here, or in the log.  The local bridge needs no
 * key; FC_BRIDGE_TOKEN (default "local") fills the provider's credential slot.
 */
parse arg rosettaRoot nodeSpecPath outDir options
if outDir = "" then do
  say "usage: rexx bin/fc_rosetta.rex rosettaRoot nodeSpec outDir [option=value ...]"
  exit 64
end
parse source . . me
home = filespec("location", me) || ".."

opt = .directory~new
opt["stages"] = "plan42,validate,python,unittest"
opt["plan42c"] = ""
opt["unittestMaxTokens"] = 1024
opt["limit"] = 0
opt["only"] = ""
opt["taskList"] = ""
opt["revalidate"] = 0
opt["haikuModel"] = "claude-haiku-5-5"
opt["haikuMaxTokens"] = 8192
opt["haikuTimeout"] = 120
opt["bridge"] = "http://127.0.0.1:8009/v1/chat/completions"
opt["bridgeModel"] = "deepseek-coder-1.3b-openvino"
opt["lowerMaxTokens"] = 1024
opt["lowerTimeout"] = 300
opt["retries"] = 3
opt["retrySeconds"] = 20
opt["stopAfterFailures"] = 5
opt["repairs"] = 1
opt["bridgeMaxPromptTokens"] = 2000
opt["maxCostUsd"] = 5
opt["every"] = 1
opt["shard"] = "1/1"
opt["curl"] = "curl"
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

signal on syntax name failed
call fcMkDirs outDir
logging = .P42hLogging~new("free-coder-rosetta", outDir || "/run.log", .true)
logging~watch("FcRosettaRun", "RUN")

tasks = .FcRosettaTasks~scan(rosettaRoot)
if opt["only"] \= "" then do
  wanted = .set~new
  do w over opt["only"]~makeArray(",")
    wanted~put(w~strip)
  end
  picked = .array~new
  do task over tasks
    if wanted~hasIndex(task~id) then picked~append(task)
  end
  tasks = picked
end
if opt["taskList"] \= "" then do
  listed = .P42hShell~readLines(opt["taskList"])
  if listed == .nil then do
    say "taskList file not found:" opt["taskList"]
    exit 66
  end
  wanted = .set~new
  do w over listed
    if w~strip \= "" then wanted~put(w~strip)
  end
  picked = .array~new
  do task over tasks
    if wanted~hasIndex(task~id) then picked~append(task)
  end
  tasks = picked
end
if opt["every"] > 1 then do
  picked = .array~new
  i = 0
  do task over tasks
    i = i + 1
    if (i - 1) // opt["every"] = 0 then picked~append(task)
  end
  tasks = picked
end
shardSpec = opt["shard"]
parse var shardSpec shardK "/" shardN
if \datatype(shardK, "W") | \datatype(shardN, "W") then do
  say "shard must be K/N, for example 1/2:" opt["shard"]
  exit 64
end
if shardK < 1 | shardK > shardN then do
  say "shard K must be 1 to N:" opt["shard"]
  exit 64
end
if shardN > 1 then do
  picked = .array~new
  i = 0
  do task over tasks
    i = i + 1
    if i // shardN = shardK // shardN then picked~append(task)
  end
  tasks = picked
end
if \.FcPriceCard~knows(opt["haikuModel"]) then do
  say "no price for model" opt["haikuModel"] "(the cost cap needs one): use claude-haiku-5-5, claude-sonnet-5-5 or claude-opus-5-5"
  exit 64
end
if opt["limit"] > 0 then do
  if tasks~items > opt["limit"] then tasks = tasks~section(1, opt["limit"])
end

nodeSpec = .P42hShell~readText(nodeSpecPath)
if nodeSpec == .nil then do
  say "node specification not found:" nodeSpecPath
  exit 66
end
if .FcPlan42Writer~specLabel(nodeSpec) = "" then do
  say "the node specification has no Version: line, so the spec label is unknown:" nodeSpecPath
  exit 66
end
instructions = .P42hShell~readText(home || "/prompts/plan42_system.txt")
lowerInstructions = .P42hShell~readText(home || "/prompts/python_lower.txt")
testInstructions = .P42hShell~readText(home || "/prompts/python_unittest.txt")

/* Anthropic: Secret Broker reference -> environment variable ANTHROPIC_API_KEY */
antMap = .directory~new
antMap["provider.anthropic.primary"] = "ANTHROPIC_API_KEY"
antBroker = .SecretBroker~new(.MappedEnvironmentSecretProvider~new(antMap))
antConfig = .AnthropicRuntimeConfig~new(.AnthropicChannel~direct, antBroker, "provider.anthropic.primary", opt["haikuModel"], opt["haikuMaxTokens"], opt["haikuTimeout"], opt["curl"])
antClient = .AnthropicMessageClient~new(antConfig)
writer = .FcPlan42Writer~new(antClient, opt["haikuModel"], instructions, nodeSpec, opt["haikuMaxTokens"])

/* Local bridge: OpenAI-compatible, plain http on localhost only */
if value("FC_BRIDGE_TOKEN", , "ENVIRONMENT") = "" then call value "FC_BRIDGE_TOKEN", "local", "ENVIRONMENT"
bridgeMap = .directory~new
bridgeMap["local.bridge"] = "FC_BRIDGE_TOKEN"
bridgeBroker = .SecretBroker~new(.MappedEnvironmentSecretProvider~new(bridgeMap))
bridgeConfig = .OpenAICompatProviderConfig~new(opt["bridge"], "local.bridge", .array~of(opt["bridgeModel"]), opt["lowerTimeout"], .true, max(opt["lowerMaxTokens"], opt["unittestMaxTokens"]))
transport = .OpenAICompatCurlTransport~new(opt["curl"], .true)
provider = .OpenAICompatProviderAdapter~new(bridgeConfig, bridgeBroker, transport)
lowerer = .FcPythonLowerer~new(provider, opt["bridgeModel"], lowerInstructions, opt["lowerMaxTokens"])
testWriter = .FcTestWriter~new(provider, opt["bridgeModel"], testInstructions, opt["unittestMaxTokens"])
checker = .nil
if opt["plan42c"] \= "" then checker = .FcPlan42Check~new(opt["plan42c"])

settings = .directory~new
settings["retries"] = opt["retries"]
settings["retrySeconds"] = opt["retrySeconds"]
settings["stopAfterFailures"] = opt["stopAfterFailures"]
settings["repairs"] = opt["repairs"]
settings["bridgeMaxPromptTokens"] = opt["bridgeMaxPromptTokens"]
settings["maxCostUsd"] = opt["maxCostUsd"]
settings["revalidate"] = opt["revalidate"]

hasher = .P42hHasher~new
store = .FcStore~new(outDir)
catalog = .AnthropicModelCatalog~new
runner = .FcRosettaRun~new(writer, lowerer, testWriter, checker, store, hasher, catalog, logging, opt["stages"], settings)
totals = runner~run(tasks)
logging~close
if totals["plan42_failed"] + totals["python_failed"] + totals["unittest_failed"] > 0 then exit 1
exit 0

failed:
  say "fc_rosetta: SYNTAX rc="rc "line="sigl "condition="condition("C") "detail="condition("D")
  exit 70

::requires "FcRosetta.cls"
