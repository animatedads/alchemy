/* Architecture: Tom Dyer | Coding: ChatGPT.
   Compose a character using independent parameter set, then require
   physical guard. No unqualified track is published into tracks/. */
parse arg config
j=.json~fromJsonFile(config)
chars=.json~fromJsonFile("config/characters.json")
id=j["character"];if \chars["profiles"]~hasIndex(id) then raise syntax 88.900 array("Unknown character")
tag=j["reference"];if tag\=="an" & tag\=="ph" then raise syntax 88.900 array("Reference must be an or ph")
base=j["v016"];cal=j["v014"]"/data/body_calibration.json"
dest=j["outputDir"];if dest==.nil then dest="tracks"
address system "mkdir -p work" shell(dest)
if rc\==0 then raise syntax 88.900 array("Cannot create output directories")
c=.directory~new;c["tag"]=tag;c["character"]=id;c["characterFile"]="config/characters.json";c["calibration"]=cal;c["audio"]=base"/audio/audio_performance.json";c["motion"]=base"/reference/"tag"_motion.json";c["candidates"]=base"/reference/"tag"_candidates.json";c["out"]="work/"id"_unqualified.json";c["plan"]="work/"id"_plan.json"
.json~toJsonFile("work/"id"_compose.json",c)
address system "rexx code/compose_trial.rex" shell("work/"id"_compose.json")
if rc\==0 then raise syntax 88.900 array("Composition failed")
g=.directory~new;g["input"]=c["out"];g["rig"]="config/collision_rig.json";g["calibration"]=cal;g["kernel"]="code/collision_kernel";g["kernelInput"]="work/"id"_kernel.in";g["kernelOutput"]="work/"id"_kernel.out";g["report"]="work/"id"_collision.json";g["output"]=dest"/"id".json"
.json~toJsonFile("work/"id"_guard.json",g)
address system "rexx code/collision_filter.rex" shell("work/"id"_guard.json")
if rc\==0 then raise syntax 88.900 array("Physical qualification failed: no new track published")
say "READY:" g["output"]
exit 0
shell: procedure
 use strict arg p
 if p~pos("'")>0 | p~pos("0a"x)>0 then raise syntax 88.900 array("Unsafe path")
 return "'"p"'"
::requires "json.cls"
