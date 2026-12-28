/* test_compute.rex -- quantities in computing text.
 *  1. tests/fixtures/compute/compute_keys.txt: answers from other people's
 *     programs (its first lines name them).
 *  2. sentences: text | terms asked, "-" for none | hang_on | a meaning,
 *     caveat or settled term that must be there.
 *  Architecture: Tom Dyer. Code and cases: Claude (Opus 5.6), 2026-12-22.
 */
here = filespec("location", .context~package~name)
g = .ComputeReader~new; fails = 0; n = 0; keys = 0
s = .stream~new(here || "fixtures/compute/compute_keys.txt"); s~open("read")
do while s~lines > 0
  line = s~linein; if line == "" | line~left(1) == "#" then iterate
  parse var line kind "|" a "|" b "|" want
  r = .directory~new; keys = keys + 1
  select
    when kind == "cron" then do; r["after"] = b; r["cron days"] = "either"; t = "The cron line is '" || a || "'."; at = 1; end
    when kind == "net" then do; t = "Use" a || "."; at = 1; end
    when kind == "in" then do; t = "Use" a "for" b || "."; at = 2; end
    when kind == "npm" then do; t = "npm has" a "and" b || "."; at = 2; end
    when kind == "pip" then do; t = "pip has" a "and" b || "."; at = 2; end
    otherwise do; t = "In Kubernetes set memory:" a; at = 1; end
  end
  d = g~clarify(t, r); got = ""; ok = .true
  if d["quantities"]~items >= at then do
    got = d["quantities"][at]["value"]
    if kind == "net" then ok = d["quantities"][at]["meaning"]~pos(b) = 1
    /* Kubernetes rounds a part of a byte up */
    if kind == "k8s" then if got~datatype("N") then got = got~ceiling
  end
  if got \== want | \ok | d["hang_on"] \== "" then do; fails = fails + 1; if fails < 12 then say "FAIL" line "| got" got d["hang_on"] d["why"]; end
end
s~close
if keys < 2400 then do; fails = fails + 1; say "FAIL only" keys "keys read"; end
do c over .array~of( -
  "Run 0 9 13 * 5 for me.|cron days|CLARIFY|", "Run 0 9 */2 * 5 for me.|-||only when that is", "crontab: 0 9 * * 1-5 /usr/bin/x|-||Monday, Tuesday, Wednesday, Thursday, Friday at", "0 0 31 2 * backup|-|CONFLICT|never runs", "0 24 * * * x|-|CONFLICT|hour", -
  "Run 0 0 12 * * MON-FRI.|cron dialect|CLARIFY|", "In Quartz run 0 0 12 ? * 2.|-||on Monday", "In Spring run 0 0 12 * * 2.|-||on Tuesday", "In Quartz run 0 0 12 1 * 2.|-|CONFLICT|wants ?", "cron(0 10 ? * 2 *)|-||on Monday", -
  "In GitHub Actions: '*/7 * * * *'|-||not every 7 minutes", "Run it @daily.|-||at 00:00, every day", "I have 5 * 3 * 2 * 1 to work out.|-||", "Add 1 2 3 4 5 and 6.|-||", -
  "An AWS subnet 10.0.0.0/24.|-||251 usable", "Use 10.0.0.0/24 in Azure.|-||251 usable", "Allow 10.0.0.5/24.|-||is an address inside 10.0.0.0/24", "Use 10.0.0.300/24.|-|CONFLICT|not a subnet", "10.0.0.0/23 and 10.0.1.0/24|-||overlap", "On 3/4 of days.|-||", -
  "Use ~1.2 of this version.|package manager|CLARIFY|", "In Composer use ~1.2.|-||>=1.2.0 <2.0.0", "In npm use ~1.2.|-||>=1.2.0 <1.3.0", "In a Gemfile use '~> 7.1'.|-||>=7.1.0 <8.0.0", "pip install a~=1|-|CONFLICT|at least two parts", "Version 1.9 or version 1.10?|-||1.10 is newer than 1.9", "Cargo has serde = '1.0.5'|-||means ^1.0.5", "It is ~1.5 km to ~200 shops.|-||", -
  "The pod has memory: 512m.|memory unit|CLARIFY|", "The pod has cpu: 100M.|cpu unit|CLARIFY|", "The pod has cpu: 500.|cpu unit|CLARIFY|", "The pod has cpu: 2 and memory: 1.5Gi.|-||1610612736 bytes", "The pod has memory: 512mb.|-|CONFLICT|not a Kubernetes quantity", "Set memory: 512M.|config dialect|CLARIFY|", "docker run -m 512m x|-||536870912 bytes", "java -Xmx2g app|-||2147483648 bytes", -
  "The disk is 500 GB.|-||", "Convert 500 GB to bytes.|byte unit|CLARIFY|", "Convert 4 GiB and 4 GB.|-||4000000000 bytes", "She has 512 MB of photos.|-||", -
  "Set timeout: 30.|timeout unit|CLARIFY|", "Set the timeout to 30 seconds.|-||", "In axios set timeout: 5000|-||5000 milliseconds", "requests.get with timeout=30 in requests|-||30 seconds", "TIMEOUT_MS=500|-||500 ms", "Send max-age=3600.|-||3600 seconds", "timeout 30 rsync -a x y|-||30 seconds", "connect(timeout=5.0)|-||5.0 seconds", "The limit counts bytes; 250 KB passed.|-||", "Storage: 6000 MB free.|-||", "This day is 24 Nov 2016 */ / DATE()|-||", "The interval -- is .|-||", "How many GB over 100 GB is it?|-||", "How many MB are in 4 GB?|byte unit|CLARIFY|", "After a delay of 3 weeks.|-||", "The delay grew by 5.|-||", -
  "name VARCHAR2(255)|varchar2|CLARIFY|", "name VARCHAR2(255 CHAR)|-||", "name VARCHAR(255)|-||")
  parse var c text "|" want "|" hang "|" must
  if must~right(3) == " at" then must = must~left(must~length - 3)
  d = g~clarify(text); got = ""; all = d["why"] d["clarified"]; n = n + 1
  do x over d["clarify"]; got = got || "," || x["term"]; if x["choices"]~items < 2 then got = got || "(choices)"; end
  got = got~strip("L", ","); if got == "" then got = "-"
  do x over d["quantities"]; all = all "/" x["meaning"]; end
  do x over d["caveats"]; all = all "/" x; end
  quiet = .true; if must == "" & hang == "" then quiet = d["quantities"]~items = 0
  if got \== want | d["hang_on"] \== hang | (must \== "" & all~pos(must) = 0) | \quiet then do; fails = fails + 1; say "FAIL asked" got d["hang_on"] "want" want hang "[" || must || "] |" all "|" text; end
end
/* the answer is taken */
do c over .array~of("The pod has memory: 512m.|memory unit|mebi|536870912", "The pod has cpu: 100M.|cpu unit|milli|0.1", "Set memory: 512M.|config dialect|kubernetes|512000000", "Set memory: 512M.|config dialect|compose|536870912", "Convert 500 GB to bytes.|byte unit|binary|536870912000", "Use ~1.2 of this version.|package manager|composer|>=1.2.0 <2.0.0", "Set timeout: 30.|timeout unit|seconds|30")
  parse var c text "|" term "|" key "|" want
  r = .directory~new; r[term] = key; d = g~clarify(text, r); n = n + 1; got = ""
  if d["quantities"]~items = 1 then got = d["quantities"][1]["value"]
  if got \== want | d["hang_on"] \== "" then do; fails = fails + 1; say "FAIL" term key "gives" got "want" want; end
end
if fails = 0 then say "PASS test_compute:" keys "answers from other programs," n "sentences"; else say "FAIL test_compute:" fails
exit (fails > 0)
::options digits 40
::requires "ComputeReader.cls"
