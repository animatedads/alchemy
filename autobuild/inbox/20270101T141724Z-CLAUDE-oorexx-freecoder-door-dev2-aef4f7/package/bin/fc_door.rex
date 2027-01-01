/* fc_door.rex -- the free-coder door from the command line (Architecture: Tom Dyer.
 * Code: Claude (Opus 5.6), free-coder chat, 1 Jan 2027).
 *   door.sh ESSAY [languages=python3,oorexx] [jobs=FOLDER] [seconds=300] [contain=full|any]
 * The answer goes to the output stream, the progress log to the error stream and JOBS/door.log.
 * Return code: 0 DELIVERED, 2 REQUIRES CLARIFICATION, 3 FAIL, 4 INCOMPLETE, 5 NOT RUN, 1 usage. */
parse source . . me
home = me~left(me~lastPos("/bin/") - 1)
parse arg essayPath options
if essayPath == "" then do
  say "usage: door.sh ESSAY [languages=python3,oorexx] [jobs=FOLDER] [seconds=300] [contain=full|any]"
  exit 1
end
opt = .directory~new
opt["languages"] = "python3"
opt["jobs"] = value("HOME", , "ENVIRONMENT")"/work/free-coder-door"
opt["seconds"] = 300
opt["contain"] = "full"
do while options \== ""
  parse var options one options
  parse var one key "=" val
  if \opt~hasIndex(key) | val == "" then do
    say "unknown option:" one
    exit 1
  end
  opt[key] = val
end
if \opt["seconds"]~dataType("W") | opt["seconds"] < 1 | opt["seconds"] > 3600 then do
  say "seconds must be a whole number from 1 to 3600"
  exit 1
end
if \.array~of("full", "any")~hasItem(opt["contain"]) then do
  say "contain must be full or any"
  exit 1
end
essay = .P42hShell~readText(essayPath)
if essay == .nil then do
  say "no such file:" essayPath
  exit 1
end
opt["packages"] = value("PACKAGES", , "ENVIRONMENT")
opt["home"] = home
call SysMkDir opt["jobs"]
logging = .P42hLogging~new("free-coder-door", opt["jobs"]"/door.log", .true)
ignore = logging~watch("FcDoor", "TAKE", 30)
.output~destination(.stderr)            /* the progress log goes to the error stream */
answer = .FcDoor~new(opt, logging)~take(essay, opt["languages"])
ignore = logging~close
.output~destination
say answer~string
codes = .directory~new
codes["DELIVERED"] = 0; codes["REQUIRES CLARIFICATION"] = 2; codes["FAIL"] = 3; codes["INCOMPLETE"] = 4; codes["NOT RUN"] = 5
exit codes[answer~outcome]

::requires "FcDoor.cls"
