/* localgate.rex HOME GATEDIR SEED MANY REPORT - the gate's own patterns and judge, run in a workspace.
 * Architecture: Tom Dyer. Gate classes (GtPatterns, GtJudge): Claude (Opus 5.6). This driver: Claude (Fable 5.2).
 * The same mix as gate.rex (one program in four is arithmetic, from oorexx_rexxmas_witness), with a plain log.
 * The official gate stays gate.rex on lane cornerman-bench. */
parse arg home gateDir seed many report
log = .PlainLog~new
dir = SysTempFileName("/tmp/localgate-?????")
call SysMkDir dir
patterns = .GtPatterns~new(gateDir"/features.txt")
judge = .GtJudge~new(dir, home, gateDir"/src/run_many.rex", log)
counts = .directory~new
lines = .array~new
made = 0
s = seed
do while made < many
  part = .array~new
  do while part~items < judge~PACK, made < many
    if s // 4 = 3 then do                      /* one in four is arithmetic, as in gate.rex */
      kind = "INT"
      if s // 8 = 7 then kind = "TYPED"
      p = .GtProgram~new("arithmetic."s, "arithmetic_"kind~lower)
      p~whole = .RwGenerate~new(kind, s, .true, .true)~program~changestr("#include <iostream>"||"0a"x, "")
      part~append(p)
    end
    else part~append(patterns~make(s))
    made += 1
    s += 1
  end
  do r over judge~judge(part)
    v = r["verdict"]
    if \counts~hasIndex(v) then counts[v] = 0
    counts[v] += 1
    if wordpos(v, "AGREE NAMED") = 0 then do
      i = r["interpreter"]["run"]
      lines~append("==" v r["program"]~name)
      lines~append(r["program"]~text("main"))
      lines~append("must:" r["native"]["kind"] "["r["native"]["output"]"]" r["native"]["why"])
      lines~append("got: " i[1] "["i[2]"]" i[3])
      if v = "RECORD" then lines~append("rec:  " r["interpreter"]["record"][1] "["r["interpreter"]["record"][2]"]" r["interpreter"]["record"][3])
    end
  end
  summary = made "of" many":"
  do v over counts~allIndexes~sort
    summary = summary v counts[v]
  end
  say summary
end
out = .stream~new(report)
out~open("write replace")
do l over lines
  out~lineout(l)
end
out~close
address system "rm -rf" dir
exit 0
::class PlainLog
::method say
  use strict arg text
  .error~lineout(text)
::requires "GtJudge.cls"
::requires "RwGenerate.cls"
