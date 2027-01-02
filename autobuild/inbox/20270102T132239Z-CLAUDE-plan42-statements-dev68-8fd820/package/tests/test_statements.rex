#!/usr/bin/env rexx
/* test_statements.rex -- the whole package in one run.
     1. the source has no string-then-x-or-b literal trap
     2. every example derives and its derived tests pass (python3, oorexx;
        java and c when javac and gcc are here)
     3. the answers of four outside models pass, unchanged
     4. plan, clarify, execute: the states and the reply keywords
     5. the thinking reader finds the answers in the two traces
     6. RPG III and DDS are derived for every example; no line is over 80
        columns.  With PLAN42_AS400=1 and the AS/400 platform on REXX_PATH
        the derived tests also run on AlchemyOS4.
   Prints one line for each check and a PASS or FAIL summary.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 30 Dec 2026. */
parse source . . me
root = filespec("location", me)".."
out = SysTempFileName("/tmp/p42s_test_?????")
call SysMkDir out
fails = 0
checks = 0
languages = "python3,oorexx"
if has("javac") then languages = languages",java"
if has("gcc") then languages = languages",c"
as400 = (value("PLAN42_AS400", , "ENVIRONMENT") == "1")
say "languages:" languages"; AlchemyOS4:" as400

/* the progress log: through oorexx_logging when the estate's packages are
   reachable, plain text when not; never on the output stream */
estate = value("ESTATE_PACKAGES", , "ENVIRONMENT")
framework = (estate \== "" & SysFileExists(estate"/oorexx_logging_stream_target_v0.1/src/LogStreamTarget.cls"))
address system "rexx" root"/bin/plan42.rex" root"/examples/bank.p42" out"/progress python3 run" with output stem o. error stem e.
viaFramework = .false
plainLine = .false
onOutput = .false
do i = 1 to e.0
  if e.i~pos("INFO  plan42: done: 0 failed") > 0 then viaFramework = .true
  if e.i~pos("plan42: done: 0 failed") == 1 then plainLine = .true
end
do i = 1 to o.0
  if o.i~pos("plan42: done") > 0 then onOutput = .true
end
if framework then call check viaFramework, "progress log goes through oorexx_logging (ToolProgress, stream target)"
else call check plainLine, "progress log is plain text: oorexx_logging is not reachable here"
call check \onOutput, "the progress log is not on the output stream"
call value "PLAN42_QUIET", "1", "ENVIRONMENT"
address system "rexx" root"/bin/plan42.rex" root"/examples/bank.p42" out"/quiet python3 run" with output stem o. error stem e.
call check rc == 0 & e.0 == 0, "PLAN42_QUIET=1: no progress lines"

address system "rexx" root"/bin/literal_scan.rex" root"/src/Plan42Statements.cls" root"/src/Plan42Emit.cls" root"/src/Plan42EmitList.cls" root"/src/Plan42EmitRpg3.cls" root"/bin/plan42.rex" root"/bin/thinking.rex" with output stem o.
call check rc == 0, "no literal trap in the source"

examples = "bank bank2 bank3 bank4 creditcard three_accounts fees dated term pot backed full computed screen cat_care i_love_cats prompt_cats_shapes shelter prompt_shelter_shapes shelter_visits prompt_shelter_visits_shapes thinking answers/gpt-5.6-luna answers/gemini answers/deepseek answers/second_run answers/gemini_cats answers/gpt-5.6-luna_cats answers/gemini_shelter answers/shelter_visits_answer_1"
do name over examples~makearray(" ")
  dir = out"/"name~translate("_", "/")
  address system "rexx" root"/bin/plan42.rex" root"/examples/"name".p42" dir languages "run" with output stem o. error stem e.
  code = rc
  passed = 0
  bad = 0
  do i = 1 to o.0
    if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
    if o.i~pos("FAILED") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
  end
  call check code == 0 & bad == 0 & passed > 0, name": derived tests pass ("passed "test runs)"
  /* RPG III: derived, and laid out by column */
  rdir = dir"_rpg"
  mode = ""
  if as400 then mode = "run"
  address system "rexx" root"/bin/plan42.rex" root"/examples/"name".p42" rdir "rpg3" mode with output stem o.
  code = rc
  ran = 0
  do i = 1 to o.0
    if o.i~pos("TEST: rpg3: PASS") == 1 then ran = ran + 1
  end
  if as400 then call check code == 0 & ran > 0, name": RPG III passes on AlchemyOS4"
  else call check code == 0, name": RPG III is derived"
  call SysFileTree rdir"/rpg3/*", "f.", "FSO"
  wide = 0
  sources = 0
  do i = 1 to f.0
    if f.i~right(4) \== ".rpg" & f.i~right(5) \== ".dspf" then iterate
    sources = sources + 1
    s = .stream~new(f.i)
    do line over s~arrayIn
      if line~length > 80 then wide = wide + 1
    end
    s~close
  end
  call check sources > 0 & wide == 0, name": RPG III and DDS lines are within 80 columns ("sources "members)"
end

/* the same facts as business rules, decided by the estate's rules engine.
   It runs where ESTATE_PACKAGES holds oorexx_cornerman_rules 0.1-dev27 and
   what that needs. */
rulesHome = estate"/oorexx_cornerman_rules_v0.1-dev27"
if estate \== "" & SysFileExists(rulesHome"/RulesDecide.cls") then do
  path = rulesHome":"estate"/oorexx_business_rules_v0.1-dev13:"estate"/oorexx_crypto_v0.8.6/src:"estate"/oorexx_logging_v0.7/src:"estate"/wire_ui_server_v0.17/src:"estate"/runtime_reference_v0.4/src:"estate"/oorexx_foreign_runtime_v0.22.6/rexx"
  libs = estate"/oorexx_foreign_runtime_v0.22.6/build:"estate"/oorexx_crypto_v0.8.6/native:"value("LD_LIBRARY_PATH", , "ENVIRONMENT")
  do name over .array~of("full", "backed", "fees", "term", "small_tank", "choice_tank")
    address system 'REXX_PATH="'path'" LD_LIBRARY_PATH="'libs'" ALCHEMY_REPO_ROOT="'estate'/.." rexx' root"/bin/plan42.rex" root"/examples/"name".p42" out"/rules_"name "rules run" with output stem o. error stem e.
    code = rc
    ran = .false
    do i = 1 to o.0
      if o.i~pos("TEST: rules: PASS rules on oorexx_business_rules") == 1 then ran = .true
    end
    call check code == 0 & ran, name": the rules engine decides every case as the facts do"
  end
end
else say "skip the rules engine is not in ESTATE_PACKAGES: declarations are not decided here"
address system "rexx" root"/bin/plan42.rex" root"/examples/full.p42" out"/rules_only rules" with output stem o. error stem e.
call SysFileTree out"/rules_only/rules/*.json", "j.", "FO"
call check rc == 0 & j.0 == 9, "full: 9 rules declarations are derived ("j.0")"

/* Objective-C on the estate's interpreter, and the Screen Designer's reader
   as a second referee for every derived screen: where ESTATE_PACKAGES has them */
objcHome = estate"/oorexx_objc_interpreter_v0.6"
if estate \== "" & SysFileExists(objcHome"/OcEngine.cls") then do name over .array~of("full", "computed", "pot", "answers/gemini")
  address system 'REXX_PATH="'objcHome'" rexx' root"/bin/plan42.rex" root"/examples/"name".p42" out"/objc_"name~translate("_", "/") "objc run" with output stem o. error stem e.
  code = rc
  ran = .false
  do i = 1 to o.0
    if o.i~pos("TEST: objc: PASS objc:") == 1 then ran = .true
  end
  call check code == 0 & ran, name": Objective-C passes on oorexx_objc_interpreter"
end
else say "skip the Objective-C interpreter is not in ESTATE_PACKAGES"
address system "rexx" root"/bin/plan42.rex" root"/examples/full.p42" out"/objc_only objc" with output stem o. error stem e.
call check rc == 0 & SysFileExists(out"/objc_only/objc/bank.m"), "full: Objective-C is derived"
designer = estate"/oorexx_screen_designer_v0.1-dev22/plugins/screens"
if estate \== "" & SysFileExists(designer"/Dspf5250Target.cls") then do
  path = designer":"estate"/oorexx_oodialog_designer_v0.85/src:"estate"/oorexx_terminal_machine_v0.22-candidate27/src:"estate"/oorexx_crypto_v0.1/src:"estate"/alchemy_objects_v0.8/src"
  call SysFileTree out"/*.dspf", "d.", "FSO"
  bad = 0
  do i = 1 to d.0
    address system 'REXX_PATH="'path'" rexx' root"/bin/screen_check.rex" d.i with output stem o. error stem e.
    if rc \== 0 then do
      bad = bad + 1
      say "    " d.i":" o.1
    end
  end
  call check d.0 > 0 & bad == 0, "the Screen Designer's reader takes every derived display file ("d.0 "files)"
end
else say "skip the Screen Designer is not in ESTATE_PACKAGES"

/* plan, clarify, execute */
/* a list and its storage: one fact, a table, a file and records */
ldir = out"/list"
address system "rexx" root"/bin/plan42.rex" root"/examples/i_love_cats.p42" ldir "python3,oorexx,rpg3" with output stem o.
call check SysFileExists(ldir"/python3/cats/schema.sql") & SysFileExists(ldir"/python3/cats/schema_mysql.sql"), "a kept list gives a SQL table in python3 (and the same table for MySQL)"
call check SysFileExists(ldir"/python3/cats/cat_web.py"), "'The screen shows the list' gives a web page in python3"
call check SysFileExists(ldir"/oorexx/cats/cat_list.cls"), "the same fact gives a file in oorexx"
call check SysFileExists(ldir"/rpg3/CATS/CATP.pf") & SysFileExists(ldir"/rpg3/CATS/CATL.rpg"), "the same fact gives a physical file and a records program in RPG III"
wide = 0
do name over .array~of("CATP.pf", "CATN.pf", "CATLD.dspf", "CATL.rpg")
  f = .stream~new(ldir"/rpg3/CATS/"name)
  do line over f~arrayIn
    if line~length > 80 then wide = wide + 1
  end
  f~close
end
call check wide == 0, "no line of the list's AS/400 sources is over 80 columns"
/* the same list on a MySQL server: Ringer (msqlshim), the MySQL front of
   NoSQLServer, started here from the estate's packages and used as it is */
ringer = estate"/msqlshim_v0.22-dev3"
needs = .array~of(ringer"/mysql_wire_server.rex", estate"/nosqlserver_v0.94-dev13/src/NoSQLServer.cls", estate"/alchemy_objects_v0.8/src/AlchemyObject.cls", estate"/oorexx_crypto_v0.1/src/crypto.cls")
there = (estate \== "")
do need over needs
  if \SysFileExists(need) then there = .false
end
address system 'python3 -c "import mysql.connector"' with output stem o. error stem e.
client = (rc == 0)
if there & client then do
  port = 33000 + random(100, 899)
  rroot = out"/ringer_root"
  address system "cp -r" ringer"/example/demo" rroot
  rpath = ringer":"ringer"/src:"estate"/nosqlserver_v0.94-dev13/src:"estate"/alchemy_objects_v0.8/src:"estate"/oorexx_crypto_v0.1/src"
  address system 'cd' ringer '&& REXX_PATH="'rpath'" nohup rexx mysql_wire_server.rex' rroot port '127.0.0.1 >' out'/ringer.log 2>&1 & echo $! >' out'/ringer.pid'
  call SysSleep 3
  call value "P42_MYSQL", "127.0.0.1:"port":p42_test", "ENVIRONMENT"
  address system "rexx" root"/bin/plan42.rex" root"/examples/answers/shelter_visits_answer_1.p42" out"/on_ringer python3 run" with output stem o.
  do i = 0 to o.0
    held.i = o.i
  end
  address system "rexx" root"/bin/plan42.rex" root"/examples/shop_views.p42" out"/views_on_ringer python3" with output stem o.
  address system "cd" out"/views_on_ringer/python3/corner && python3 test_views.py" with output stem o.
  onRinger = (rc == 0 & o.[o.0]~abbrev("PASS python3 views on MySQL:"))
  address system "rexx" root"/bin/plan42.rex" root"/examples/sql_names.p42" out"/names_on_ringer python3 run" with output stem o.
  namesCode = rc
  namesOn = said("MySQL (127.0.0.1")
  do i = 0 to held.0
    o.i = held.i
  end
  call check namesCode == 0 & namesOn, "names that are words of MySQL, on the MySQL front of NoSQLServer"
  call value "P42_MYSQL", "", "ENVIRONMENT"
  both = .false
  seen = 0
  do i = 1 to o.0
    if o.i~pos("PASS python3 list on sqlite3 and MySQL") > 0 then seen = seen + 1
  end
  /* two lists: the cats, and the visits that belong to them */
  both = (seen == 2)
  address system "kill $(cat" out"/ringer.pid)"
  call check onRinger, "views with joins pass on Ringer, over MySQL's own protocol"
  call check both, "the derived list passes the same steps on sqlite3 and on Ringer (MySQL's own protocol)"
end
else say "skip the list on Ringer: msqlshim 0.22-dev3 with its packages in ESTATE_PACKAGES, and mysql.connector for python3, are needed ("there client")"

/* an answer written on one line: two "I cannot say:" on it are two points */
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/gpt-5.6-luna_cats.p42" out"/oneline python3 plan" with output stem o.
numbers = ""
do i = 1 to o.0
  if o.i~pos("CLARIFY") == 1 & o.i~pos("could not be said") > 0 then numbers = numbers o.i~word(2)
end
call check numbers~space == "1: 2:", "two 'I cannot say:' on one line are two points with numbers of their own ("numbers~space")"

/* a rule that guards nothing and a rule that says a limit twice get a remark */
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/gemini_shelter.p42" out"/remarks python3 plan" with output stem o.
never = 0
twice = 0
do i = 1 to o.0
  if o.i~pos("REMARK:") == 1 & o.i~pos("can never refuse") > 0 then never = never + 1
  if o.i~pos("REMARK:") == 1 & o.i~pos("already say so") > 0 then twice = twice + 1
end
call check never == 1 & twice == 3, "remarks: one rule that can never refuse, three that repeat a limit ("never twice")"

/* two lists: a thing of one belongs to a thing of the other; find; mark */
address system "rexx" root"/bin/plan42.rex" root"/examples/shelter_visits.p42" out"/two python3,oorexx" with output stem o.
got = ""
f = .stream~new(out"/two/python3/shelter/visit_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("def add(self, cat_number,") > 0 & got~pos("self.owners.get(cat_number)") > 0 & got~pos("def count_of(") > 0, "'A visit belongs to a cat': a visit is added with the number of a cat that must be there"
got = ""
f = .stream~new(out"/two/python3/shelter/cat_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("def find(") > 0 & got~pos("def marked(") > 0 & got~pos("still has") > 0, "find, mark, and no removing a cat that still has visits"
got = ""
f = .stream~new(out"/two/clarify.txt")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("Directory") == 0 & got~pos("The newest cat comes first") > 0, "the picture for the second call names the class (it said 'a Directory' from dev7 to dev10)"
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_shelter_visits_shapes.p42" out"/shapes3 python3 plan" with output stem o.
unknown = 0
do i = 1 to o.0
  if o.i~pos("I do not know this statement") > 0 | o.i~pos("STATUS: UNKNOWN") > 0 | o.i~pos("  ? line") > 0 then unknown = unknown + 1
end
call check unknown == 0, "every example sentence of docs/PROMPT_CAT_SHELTER_VISITS.md is read"

/* choices, 'becomes', and what a thing must be before an action (python3, oorexx) */
/* dev27: a change by itself happens to a record of the RPG III list too, and a
   test value has the places the statements give */
tank = out"/tank.p42"
f = .stream~new(tank)
f~open("write replace")
f~arrayOut(.array~of("Make me a class tank in the package depot.", "A tank has a name, a level and a state.", "The name is text from 1 to 30 letters.", "The level is a number from 0 to 10000 with 0 decimal places.", "The state is one of normal and full.", "A new tank starts with a state of normal.", "The litres is a number from 1 to 1000 with 0 decimal places.", "I can fill a tank. The level goes up by the litres. Call it fill.", "The level must not go over 10000.", "When the level is over 8900 the state becomes full.", "I keep a list of tanks.", "I can add, change and remove a tank in the list.", "The oldest tank comes first.", "The list is kept.", "The screen shows the list of tanks."))
f~close
mode = ""
if value("PLAN42_AS400", , "ENVIRONMENT") \== "" then mode = "run"
address system "rexx" root"/bin/plan42.rex" tank out"/tank rpg3" mode with output stem o.
code = rc
ran = 0
do i = 1 to o.0
  if o.i~pos("TEST: rpg3: PASS") == 1 then ran = ran + 1
end
program = ""
f = .stream~new(out"/tank/rpg3/DEPOT/TANKL.rpg")
if f~query("exists") \== "" then program = f~charin(1, f~chars)
f~close
call check code == 0 & program~countStr("IFGT 8900") == 3, "RPG III list: a change by itself is applied when a record is added, when it is changed and after its action"
if mode == "run" then call check ran == 3, "RPG III: the tank passes on AlchemyOS4, and no action is given more places than it has ("ran")"

/* dev28: "with N decimal places" refuses a value with more, in every language
   that derives the class: an action's value, and a new thing's */
plain = out"/plain.p42"
f = .stream~new(plain)
f~open("write replace")
f~arrayOut(.array~of("Make me a class tank in the package depot.", "A tank has a name and a level.", "The name is text from 1 to 30 letters.", "The level is a number from 0 to 10000 with 0 decimal places.", "The litres is a number from 1 to 1000 with 0 decimal places.", "I can fill a tank. The level goes up by the litres. Call it fill.", "The level must not go over 10000.", "I keep a list of tanks.", "I can add, change and remove a tank in the list.", "The oldest tank comes first.", "The list is kept.", "The screen shows the list of tanks."))
f~close
mode = ""
if value("PLAN42_AS400", , "ENVIRONMENT") \== "" then mode = ",rpg3"
address system "rexx" root"/bin/plan42.rex" plain out"/plain python3,java,c,oorexx,objc,rules"mode "run" with output stem o.
code = rc
bad = 0
ran = .directory~new
do i = 1 to o.0
  if o.i~pos("TEST:") \== 1 then iterate
  parse var o.i "TEST: " tongue ":" said
  if said~pos("PASS") > 0 then ran[tongue] = .true
  else bad = bad + 1
end
call check code == 0 & bad == 0 & ran~hasIndex("python3") & ran~hasIndex("oorexx"), "a tank of whole litres: every derived test passes, with 1.5 litres refused ("ran~items "languages," bad "failed)"
refusals = 0
do where over .array~of("python3/depot/test_tank.py", "java/depot/TankTest.java", "c/depot/test_tank.c", "oorexx/depot/test_tank.rex", "objc/depot/test_tank.m")
  call SysFileTree out"/plain/"where, "g.", "FO"
  if g.0 == 0 then iterate
  f = .stream~new(g.1)
  if f~charin(1, f~chars)~pos("1.5 is refused") > 0 then refusals = refusals + 1
  f~close
end
call check refusals >= 3, "the refusal of 1.5 litres is a derived test ("refusals")"
probe = out"/plain/oorexx/depot/probe.rex"
f = .stream~new(probe)
f~open("write replace")
f~arrayOut(.array~of('signal on syntax', 't = .Tank~new("a", 2.5)', 'say "made"', 'exit', 'syntax:', 'say condition("O")~message', '::requires "tank.cls"'))
f~close
address system "cd" out"/plain/oorexx/depot && rexx probe.rex" with output stem o.
call check o.0 == 1 & o.1~pos("the level must be a number with at most 0 decimal places") > 0, "a new tank of 2.5 is refused by name"

/* adoption.p42 and prompt_shelter_adoption_shapes.p42 are not in the list of
   examples above: that list runs every example in every language, and these
   statements are derived in python3, oorexx and RPG III only.  They are run
   here. */
mode = ""
if value("PLAN42_AS400", , "ENVIRONMENT") \== "" then mode = "run"
address system "rexx" root"/bin/plan42.rex" root"/examples/adoption.p42" out"/adopt_rpg rpg3" mode with output stem o.
code = rc
ran = 0
do i = 1 to o.0
  if o.i~pos("TEST: rpg3: PASS") == 1 then ran = ran + 1
end
program = ""
f = .stream~new(out"/adopt_rpg/rpg3/SHELTER/CAT.rpg")
if f~query("exists") \== "" then program = f~charin(1, f~chars)
f~close
call check code == 0 & program~pos("STATUS    IFNE 1") > 0 & program~pos("Z-ADD3         STATUS") > 0, "RPG III: a status before an action is refused by its number, and 'becomes' sets the number"
if mode == "run" then call check ran == 3, "RPG III: adoption passes on AlchemyOS4 ("ran")"
/* dev29: the list program shows the word of a choice */
f = .stream~new(out"/adopt_rpg/rpg3/test_catl_os4.rex")
derived = ""
if f~query("exists") \== "" then derived = f~charin(1, f~chars)
f~close
call check derived~pos('"the screen says waiting for the status"') > 0, "RPG III: the list's derived test looks for the word of a choice"
/* dev30: actions on a record of the list */
call check derived~pos('"a refused foster leaves the record"') > 0 & derived~pos('"feed changes the hunger"') > 0 & derived~pos('"adopt on a cat that is not there is refused"') > 0, "RPG III: the list's derived test runs each action on a record"
/* dev31: a thing that belongs to another */
mode = ""
if value("PLAN42_AS400", , "ENVIRONMENT") \== "" then mode = "run"
address system "rexx" root"/bin/plan42.rex" root"/examples/shelter_visits.p42" out"/own_rpg rpg3" mode with output stem o.
code = rc
ran = 0
do i = 1 to o.0
  if o.i~pos("TEST: rpg3: PASS") == 1 then ran = ran + 1
end
derived = ""
f = .stream~new(out"/own_rpg/rpg3/test_visitl_os4.rex")
if f~query("exists") \== "" then derived = f~charin(1, f~chars)
f~close
call check code == 0 & derived~pos('"a cat that still has visits stays"') > 0 & derived~pos('"a visit of a cat that is not there is refused"') > 0, "RPG III: a visit's cat must be there, and a cat with visits cannot be removed"
if mode == "run" then call check ran == 4, "RPG III: the shelter with visits passes on AlchemyOS4 ("ran")"
/* dev33: a total over the list, how many belong, and three lists in a chain */
address system "rexx" root"/bin/plan42.rex" root"/examples/three_lists.p42" out"/three_rpg rpg3" mode with output stem o.
code = rc
ran = 0
do i = 1 to o.0
  if o.i~pos("TEST: rpg3: PASS") == 1 then ran = ran + 1
end
derived = ""
f = .stream~new(out"/three_rpg/rpg3/test_catl_os4.rex")
if f~query("exists") \== "" then derived = f~charin(1, f~chars)
f~close
call check code == 0 & derived~pos('is the sum over the records') > 0, "RPG III: the list's derived test adds up each total from the records"
if mode == "run" then call check ran == 3, "RPG III: three lists in a chain pass on AlchemyOS4 ("ran")"
/* dev33: how many belong, on the owner's screen */
derived = ""
f = .stream~new(out"/own_rpg/rpg3/test_visitl_os4.rex")
if f~query("exists") \== "" then derived = f~charin(1, f~chars)
f~close
call check derived~pos('"the screen says how many') > 0, "RPG III: the derived test reads how many visits the cat has"
/* dev32: find and mark on a list */
derived = ""
f = .stream~new(out"/own_rpg/rpg3/test_catl_os4.rex")
if f~query("exists") \== "" then derived = f~charin(1, f~chars)
f~close
call check derived~pos('is found by a part of its') > 0 & derived~pos('"the mark of record" number(w) "says what it holds"') > 0, "RPG III: the list's derived test finds a record and checks every mark"
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library_7.p42" out"/seven_rpg rpg3" mode with output stem o.
code = rc
ran = 0
do i = 1 to o.0
  if o.i~pos("TEST: rpg3: PASS") == 1 then ran = ran + 1
end
call check code == 0, "RPG III: the largest tool library is derived"
if mode == "run" then call check ran == 7, "RPG III: the largest tool library passes on AlchemyOS4 ("ran")"
/* dev36: finding by a whole number, and by a number with decimal places */
job = .array~of("Make me a class job in the package shop.", "A job has a title and a hours and a price.", "The title is text from 1 to 30 letters.", "The hours is a number from 0 to 999 with 0 decimal places.", "The price is a number from 0 to 99 with 2 decimal places.", "I keep a list of jobs.", "I can add a job to the list.", "I can find a job by the title.", "I can find a job by the hours.", "I can find a job by the price.", "The oldest job comes first.", "The list is kept.")
f = .stream~new(out"/find.p42")
f~open("write replace")
f~arrayOut(job)
f~close
address system "rexx" root"/bin/plan42.rex" out"/find.p42" out"/find python3,oorexx,rpg3 run" with output stem o.
passed = 0
noted = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("is not derived in RPG III") > 0 then do
    if o.i~pos("'price', which has decimal places") > 0 then noted = noted + 1
    else noted = noted + 100
  end
end
wanted = 4
if value("PLAN42_AS400", , "ENVIRONMENT") \== "" then wanted = 5
call check passed == wanted & noted == 1, "finding by a whole number passes in all three, and only the price is left out of RPG III ("passed noted")"
/* dev41: a number is found by the text it is shown with, the same in both; a
   mark such as % is a text like any other */
probe = .array~of("import sys", "sys.dont_write_bytecode = True", "sys.path.insert(0, sys.argv[1])", "from job_list import JobList", "store = JobList(':memory:')", "store.add('gate', 3, 2.5)", "store.add('wall 50%', 12, 7)", "print(' '.join(str(len(store.find(t))) for t in ('2.50', '7.00', '12', '%', '_', 'GATE', '.5', '')))")
f = .stream~new(out"/find/probe.py")
f~open("write replace")
f~arrayOut(probe)
f~close
address system "python3" out"/find/probe.py" out"/find/python3/shop" with output stem p.
call check p.0 == 1 & p.1 == "1 1 1 1 0 1 1 2", "python3: finding reads a number as it is shown, and % and _ as themselves ("p.1")"
probe = .array~of("signal on syntax", "store = .JobList~new", "n = store~add('gate', 3, 2.5)", "n = store~add('wall 50%', 12, 7)", "said = ''", "do t over .array~of('2.50', '7.00', '12', '%', '_', 'GATE', '.5', '')", "  said = said store~find(t)~items", "end", "say said~strip", "exit 0", "syntax:", "say condition('O')~message", "exit 1", "::requires 'job_list.cls'")
f = .stream~new(out"/find/oorexx/shop/probe.rex")
f~open("write replace")
f~arrayOut(probe)
f~close
address system "cd" out"/find/oorexx/shop && rexx probe.rex" with output stem q.
call check q.0 == 1 & q.1 == "1 1 1 1 0 1 1 2", "oorexx: finding reads a number as it is shown, and % and _ as themselves ("q.1")"
/* dev42: the language section of the prompts is true: every example line in it
   is read, and together they make an app whose derived tests pass */
lines = .array~new
f = .stream~new(root"/docs/THE_LANGUAGE.md")
do line over f~arrayIn
  if line~strip~left(2) == "> " then lines~append(line~strip~substr(3))
end
f~close
f = .stream~new(out"/tour.p42")
f~open("write replace")
f~arrayOut(lines)
f~close
address system "rexx" root"/bin/plan42.rex" out"/tour.p42" out"/tour python3,oorexx run" with output stem o.
code = rc
ran = 0
do i = 1 to o.0
  if o.i~abbrev("TEST:") & o.i~pos(": PASS ") > 0 then ran = ran + 1
end
call check lines~items > 50 & code == 0 & ran == 32, "the language section: all" lines~items "example sentences are read, and the app they make passes ("ran")"
/* dev42: the one call: an essay in, a package with NEXT.md out */
call starter root"/examples/candle_shop_essay.md", "candle", 0, "**Built.**"
call check next~pos("Do not let other people use it yet") == 0 & next~pos("payment by card") > 0 & next~pos("rexx app.rex") > 0, "one call: NEXT.md says how to start both apps, and lists what the language cannot say"
call check next~pos('python3 signin.py add YOURNAME "owner"') > 0 & next~pos("put a web server with HTTPS") > 0, "one call: NEXT.md says how to make the first account, and what comes before other people"
/* dev51: an action of a thing that does one for each of its parts */
address system "rexx" root"/bin/plan42.rex" root"/examples/cancel_shop.p42" out"/cancel python3,oorexx,java run" with output stem o.
call check rc == 0 & said("gives: a cancel is refused when the state is cancelled already, so that it happens once. Nobody said it."), "a cancelled order puts its products back, once, in python3 and oorexx"
kept = charIn(out"/cancel/python3/shop/test_order_product_list.py", 1, chars(out"/cancel/python3/shop/test_order_product_list.py"))
call check kept~pos("when one of the order products cannot do its part") > 0 & kept~pos("cancel of an order does 'restock'") > 0, "its derived test: the stock is back, a second cancel is refused, and when one part is refused nothing is done"
broken = .array~new
broken~append(.array~of("oorexx", "order_list.cls", "touched[i][3]~putBack(touched[i][1], touched[i][2])", "nop", "rexx test_order_product_list.rex"))
broken~append(.array~of("oorexx", "order_list.cls", "  things[number] = was", "  nop", "rexx test_order_product_list.rex"))
broken~append(.array~of("python3", "order_list.py", "with together(self):", "if True:", "python3 -B test_order_product_list.py"))
broken~append(.array~of("python3", "order_list.py", "if not held:", "if held is None:", "python3 -B test_order_product_list.py"))
lived = 0
do one over broken
  address system "rm -rf" out"/mutant && cp -r" out"/cancel/"one[1]"/shop" out"/mutant"
  f = .stream~new(out"/mutant/"one[2])
  whole = f~charIn(1, f~chars)
  f~close
  if whole~pos(one[3]) == 0 then lived = lived + 1
  f~open("write replace")
  f~charOut(whole~changestr(one[3], one[4]))
  f~close
  address system "cd" out"/mutant &&" one[5] with output stem q. error stem e.
  if rc == 0 then lived = lived + 1
end
call check lived == 0, "the derived test finds each of" broken~items "ways to put only a part back"
kept = charIn(out"/cancel/python3/shop/product.py", 1, chars(out"/cancel/python3/shop/product.py")) || charIn(out"/cancel/oorexx/shop/product.cls", 1, chars(out"/cancel/oorexx/shop/product.cls"))
call check kept~countStr("not enough stock: ") + kept~countStr("not enough stock:") > 2, "a refusal for want of stock says how much is left"
/* said of things that are not there, or without the number: asked, and not guessed */
shop = charIn(root"/examples/cancel_shop.p42", 1, chars(root"/examples/cancel_shop.p42"))
call stream root"/examples/cancel_shop.p42", "C", "CLOSE"
line = "When I cancel an order I restock the product of each order product with the quantity."
tries = .array~of("When I cancel an order I restock the product of each parcel with the quantity.", "A list is needed first", line~changestr(" with the quantity", ""), "is given a number. Say", line~changestr("I restock", "I refill"), "has no action called 'refill'")
do i = 1 to tries~items by 2
  f = .stream~new(out"/each.p42")
  f~open("write replace")
  f~charOut(shop~changestr(line, tries[i]))
  f~close
  address system "rexx" root"/bin/plan42.rex" out"/each.p42" out"/each python3 plan" with output stem o.
  call check said(tries[i + 1]), "asked, and not guessed:" tries[i]
end
/* dev52: known APIs, a question, a response, and what is decided on it */
call starter root"/examples/review_shop_essay.md", "reviews", 0, "**Built.**"
call check next~pos("## This app asks services that are charged") > 0 & next~pos("'judge' sends the comment of one review to claude") > 0 & next~pos("`vat.invoice`") > 0 & next~pos("planned, no address yet") > 0, "one call: what is charged is said, and a wish for VAT or a translation is answered with the known API"
page = charIn(out"/reviews/app/python3/wickandwash/look.py", 1, chars(out"/reviews/app/python3/wickandwash/look.py"))
call check page~pos("(charged)") > 0, "the button of a question says that it is charged"
address system "python3" root"/tests/known_api_check.py" out"/reviews/app/python3/wickandwash" with output stem o.
call check rc == 0, "a comment that gives orders can only choose one of the words; a redirect, an error and a person who may not change nothing ("o.[o.0]")"
address system "rexx" root"/bin/plan42.rex" root"/examples/reviews.p42" out"/known python3,oorexx run" with output stem o.
call check rc == 0 & said("python3 known APIs: ") & said("oorexx known APIs: ") & \said("is not derived in ooRexx"), "a list that asks a model passes in python3 and in ooRexx"
address system "rexx" root"/bin/apis.rex" with output stem o.
doc = .stream~new(root"/docs/KNOWN_APIS.md")~arrayIn
same = doc~items == o.0
if same then do i = 1 to o.0
  if doc[i] \== o.i then same = .false
end
call check same, "docs/KNOWN_APIS.md is what the table says ("o.0 "lines)"
tries = .array~of("The app uses the known API tax.magic.", "There is no known API with the code", "The app uses the known API llm from skynet with the model x.", "the SUPPLIER one of xai", "The app uses the known API text.translate.", "is planned and has no address yet", "The app uses the known API bench.", "is a tool for an LLM")
do i = 1 to tries~items by 2
  f = .stream~new(out"/api.p42")
  f~open("write replace")
  f~charOut(charIn(root"/examples/reviews.p42", 1, chars(root"/examples/reviews.p42")) || tries[i] || "0a"x)
  f~close
  call stream root"/examples/reviews.p42", "C", "CLOSE"
  address system "rexx" root"/bin/plan42.rex" out"/api.p42" out"/api python3 plan" with output stem o.
  call check said(tries[i + 1]), "asked, and not guessed:" tries[i]
end
/* dev53: what works by itself, and two essays with a value of the same name in many lists */
call starter root"/examples/by_itself_essay.md", "byitself", 0, "**Built.**"
address system "rexx" root"/bin/plan42.rex" root"/examples/reviews_by_itself.p42" out"/askself python3 run" with output stem o.
call check rc == 0 & said("'judge' is asked by itself after a review is added, and is charged each time"), "a question that is asked by itself for each new review"
address system "python3" root"/tests/by_itself_check.py" out"/byitself/app/python3/wickandwash" out"/askself/python3/shop" with output stem o.
call check rc == 0, "nobody sells by hand, an order holds its products, and review 51 of a day waits ("o.1")"
call starter root"/examples/school_essay.md", "school", 0, "**Built.**"
call check next~pos("## Not read") == 0 & next~pos("## Left out") == 0, "a school of 23 lists: every sentence is read, also where five lists have a progress or a level"
call starter root"/examples/answers/wickandwash_shop_5.md", "shopfive", 0, "**Built.**"
call check next~pos("Until when can an order product be added to an order? Nobody said.") > 0, "a basket is closed when it is paid: nobody said it, and that is told"

/* dev54: nobody in two places at once, and two values that must fit each other */
call starter root"/examples/answers/school_whole_2.md", "wholeschool", 0, "**Built.**"
call check next~pos("## Not read") == 0, "a school of 30 lists in one essay: every sentence is read"
/* an essay with paragraphs and no "- " */
call starter root"/examples/answers/school_whole_3.md", "schoolthree", 0, "**Built in part.**"
call check next~pos("## Not read") == 0 & next~pos("nobody can recordlate a student by hand, and no sentence does it: what does?") > 0, "a school with one list of lessons: paragraphs are for people, and an action that nothing does any more is asked about"
f = .stream~new(out"/several.md")
f~open("write replace")
f~charOut(charIn(root"/examples/answers/school_whole_3.md", 1, chars(root"/examples/answers/school_whole_3.md")) || "0a"x || "A teacher may have several placements in the same week." || "0a"x)
f~close
call stream root"/examples/answers/school_whole_3.md", "C", "CLOSE"
call starter out"/several.md", "several", 0, "**Built in part.**"
call check next~pos("Do they count as well?") == 0, "'may have several' answers whether placements count"
call starter root"/examples/school_rules_essay.md", "schoolrules", 0, "**Built.**"
call check next~pos("Do they count as well? Nobody said. **yes") > 0, "other lists of the same people and slots count until somebody says no, and that is told"
address system "python3" root"/tests/clash_check.py" out"/schoolrules/app/python3/school" with output stem o.
call check rc == 0, "nobody is in two places at once, over six kinds of lesson and with ten at once ("o.[o.0]")"
address system "rexx" root"/bin/plan42.rex" root"/examples/timetable.p42" out"/timetable python3,oorexx run" with output stem o.
call check rc == 0, "a timetable of one list: the kind of the room is what the subject needs"
address system "python3" root"/tests/names_check.py" out"/timetable/python3/school" with output stem o.
call check rc == 0, "a teacher sees where the own lesson is, stops at the own maximum, and a closed lesson gives the period back ("o.[o.0]")"

address system "python3" root"/tests/noun_check.py" out"/nouns" with output stem o.
call check rc == 0, "whatever the things and values are called, a person, a page, a class, a condition, the code stands ("o.[o.0]")"

/* dev55: a model that says the clash the wrong way round */
call starter root"/examples/answers/gemini_school_1.md", "geminischool", 0, "**Built in part.**"
call check next~pos("Did you mean 'A room cannot have two sessions in the same slot.'?") > 0 & next~pos("Did you mean 'A teacher cannot have two sessions in the same slot.'?") > 0 & next~pos("there is no list of room, a teacher") == 0, "a clash said the wrong way round is not built, and the right sentence is offered; one permission for four lists is read"
/* dev56: a rule with a condition */
call starter root"/examples/school_one_list_essay.md", "onelist", 0, "**Built in part.**"
call check next~pos("## Not read") == 0, "one list of sessions: three rules with a condition are read"
address system "python3" root"/tests/when_check.py" out"/onelist/app/python3/school" with output stem o.
call check rc == 0, "a rule that holds only in some cases, when a thing is added and when it is changed ("o.[o.0]")"
/* dev57: days that are typed, and a permission for one value */
call starter root"/examples/work_experience_essay.md", "placement", 0, "**Built.**"
call check next~pos("## Not read") == 0 & next~pos("Do not let other people use it yet") == 0, "work experience: two days, due before the first, and a report that the employer writes are read"
address system "python3" root"/tests/date_check.py" out"/placement/app/python3/school" with output stem o.
call check rc == 0, "a day is always a day that there is, and a person who may change one value changes no other ("o.[o.0]")"
call starter root"/examples/days_said_wrong_essay.md", "dayswrong", 0, "**Built in part.**"
call check next~pos("Line 6: a trip needs two dates") > 0 & next~pos("the start is a day, and no number") > 0 & next~pos("it can start as today or as empty") > 0 & next~pos("a whole number of days, and a date called 'size'") > 0 & next~pos("say who changes what without") > 0, "what cannot be said of a day is named, line by line, and the rest is built"
call starter root"/examples/day_names_essay.md", "daynames", 0, "**Built.**"
call check next~pos("## Not read") == 0, "values called date, day, end, is day and datetime are days like others"
call starter root"/examples/forgotten_essay.md", "forgotten", 0, "**Built in part.**"
call check next~pos("What does a jar have?") > 0 & next~pos("How does a lid come into the list of lids?") > 0 & next~pos("a lid belongs to a jar, and there is no list") > 0, "a writer who forgets what a thing has, or how it comes into the list, is asked, and the rest is built"
/* dev58: days by the clock, and what must not be empty */
call starter root"/examples/loans_essay.md", "loans", 0, "**Built.**"
call check next~pos("## Not read") == 0, "loans: lent today, returned empty at first, and a note before a book is taken back"
address system "python3" root"/tests/loan_check.py" out"/loans/app/python3/library" with output stem o.
call check rc == 0, "a day by the clock of the list, the order of days after an action and a change, and no day where there is none ("o.[o.0]")"
call starter root"/examples/days_set_wrong_essay.md", "daysset", 0, "**Built in part.**"
call check next~pos("the label can only start as today") > 0 & next~pos("the size can only become today") > 0 & next~pos("it is never empty") > 0, "today and empty are for a day, and that is said; the rest is built"
/* dev59: a thing that only ties two others */
call starter root"/examples/club_essay.md", "club", 0, "**Built.**"
call check next~pos("has nothing of its own. What does its page show of it?") > 0 & next~pos("## Not read") == 0, "an enrolment of a student in a club: what its page shows is asked, and a note is taken"
address system "rexx" root"/bin/plan42.rex" root"/examples/club_since.p42" out"/since python3,oorexx run" with output stem o.
failed = 0
do i = 1 to o.0
  if o.i~pos("FAILED") > 0 then failed = failed + 1
end
call check rc == 0 & failed == 0, "the other answer: the day it was made, in a list with no other use of the clock"
/* dev59: known APIs in ooRexx */
address system "sh -c 'cd" out"/reviews/app/oorexx/wickandwash && rexx test_known_api.rex && python3" root"/tests/curl_check.py ." root"'" with output stem o.
call check rc == 0 & o.[o.0]~abbrev("PASS"), "ooRexx asks a known API through curl, and the key is not in the process list ("o.[o.0]")"
/* dev60: a response that is a value; two conditions; names that are words of a database */
call starter root"/examples/graded_essay.md", "graded", 0, "**Built.**"
call check next~pos("must be a value for the mark in its limits") > 0 & next~pos("## Not read") == 0, "a model gives a mark and a summary, in their limits"
address system "rexx" root"/bin/plan42.rex" root"/examples/two_conditions.p42" out"/twocond python3,oorexx run" with output stem o.
good = (rc == 0)
address system "python3" root"/tests/conditions_check.py" out"/twocond/python3/school" with output stem o.
call check good & rc == 0, "a rule that is asked only when two things are so ("o.[o.0]")"
address system "rexx" root"/bin/plan42.rex" root"/examples/sql_names.p42" out"/sqlnames python3,oorexx run" with output stem o.
call check rc == 0, "values called current date, current user and row number, and lists called groups and rows"
/* dev61: the VAT of an order, by vat.invoice */
call starter root"/examples/vat_shop_essay.md", "vatshop", 0, "**Built.**"
call check next~pos("method TOTAL_NEAREST") > 0 & next~pos("a person asks again") > 0 & next~pos("## Not read") == 0, "the VAT of an order: what leaves the app, how it is rounded and what is charged is said"
do one over .array~of("vat_trader", "vat_sweden")
  address system "rexx" root"/bin/plan42.rex" root"/examples/"one".p42" out"/"one "python3,oorexx run" with output stem o.
  call check rc == 0, one": derived and tested"
end
do folder over .array~of("vatshop/app/python3", "vat_trader/python3", "vat_sweden/python3")
  address system "python3" root"/tests/vat_check.py" out"/"folder"/shop" with output stem o.
  call check rc == 0, "the amount is right to the penny ("o.[o.0]")"
end
/* dev62: short names of two words, kept for somebody; an action called send */
call starter root"/examples/two_words_essay.md", "twowords", 0, "**Built.**"
scope = slurp(out"/twowords/app/python3/desk/scope.py")
call check next~pos("## Not read") == 0 & next~pos("the permission '") == 0 & scope~pos("'pack_up': ('owner',)") > 0 & scope~pos("'work_out': ('owner', 'staff',)") > 0, "an action and a question of two words are kept for those who were named"
address system "rexx" root"/bin/starter.rex" root"/examples/two_words_essay.md" out"/twowords_o oorexx" with output stem o.
call check rc == 0 & slurp(out"/twowords_o/app/oorexx/desk/pages.cls")~pos('"packUp", "Pack up"') > 0, "the same in ooRexx, with an action called send"
address system "python3" root"/tests/two_words.py" root"/docs/THE_LANGUAGE.md" root"/bin/plan42.rex" out"/two_words" with output stem o.
call check rc == 0, "every sentence of the language with longer short names ("o.[o.0]")"
/* dev63: a decision by the customer's own rules; a choice leaves the app as its word */
call starter root"/examples/credit_rules_essay.md", "credit", 0, "**Built.**"
call check next~pos("## Not read") == 0 & next~pos("with the names yearsTrading, kind") > 0 & slurp(out"/credit/app/python3/dealer/application_list.py")~pos("'sole trader', 'company', 'charity', )[thing.kind - 1]") > 0, "what leaves the app for the customer's rules is said, and a choice goes as its word"
address system "python3" root"/tests/rules_check.py" out"/credit/app/python3/dealer" with output stem o.
call check rc == 0, "python3:" o.[o.0]
address system "rexx" root"/bin/starter.rex" root"/examples/credit_rules_essay.md" out"/credit_o oorexx" with output stem o.
address system "cp" root"/tests/rules_check.rex" out"/credit_o/app/oorexx/dealer/test_rules_outside.rex && cd" out"/credit_o/app/oorexx/dealer && rexx test_rules_outside.rex" root"/tests/rules_answers.txt" with output stem o.
call check rc == 0, "oorexx:" o.[o.0]
/* dev64: choices, limits of a text and worked-out values in the languages without lists */
address system "rexx" root"/bin/plan42.rex" root"/examples/worked_out_tank.p42" out"/worked java,c run" with output stem o.
call check rc == 0, "worked-out values in Java and C"
address system "python3" root"/tests/worked_check.py" out"/worked" with output stem o.
call check rc == 0, o.[o.0]
address system "rexx" root"/bin/plan42.rex" root"/examples/choice_tank.p42" out"/choice java,c,objc run" with output stem o.
call check rc == 0 & slurp(out"/choice/java/plant/TankTest.java")~pos("a label that is too long is refused") > 0 & slurp(out"/choice/c/plant/tank.c")~pos("1 == 0") == 0, "a choice, and a text that is too long, in Java, C and Objective-C"
/* dev65: lists in Java */
address system "rexx" root"/bin/plan42.rex" root"/examples/club_bookings.p42" out"/club python3,java run" with output stem o.
call check rc == 0, "a club: members, courts and bookings in python3 and java"
address system "python3" root"/tests/java_parity.py" out"/club club" with output stem o.
call check rc == 0, o.[o.0]
address system "rexx" root"/bin/plan42.rex" root"/examples/odd_names.p42" out"/names python3,oorexx,java run" with output stem o.
call check rc == 0, "a list called paths, values called number, old, thing and clock, an action called copy, in python3, oorexx and java"
/* dev66: rules between two lists, in Java as in Python */
address system "rexx" root"/bin/plan42.rex" root"/examples/hall_hire.p42" out"/hall python3,oorexx,java run" with output stem o.
call check rc == 0 & \said("never comes into play"), "a hall that is hired out, in python3, oorexx and java"
address system "python3" root"/tests/java_parity.py" out"/hall hall" with output stem o.
call check rc == 0, o.[o.0]
do name over .array~of("timetable", "two_conditions", "cancel_shop")
  address system "rexx" root"/bin/plan42.rex" root"/examples/"name".p42" out"/java_"name "java run" with output stem o.
  call check rc == 0 & \said("is left out:"), "Java: every list of" name
end
address system "rexx" root"/bin/plan42.rex" root"/examples/reviews.p42" out"/left java run" with output stem o.
call check rc == 0 & said("the list of reviews is left out: not derived in Java yet: a question to a known API") & SysFileTree(out"/left/java/*ReviewList.java", "gone.", "FSO") == 0 & gone.0 == 0, "Java: a list with something that it has no words for is left out whole, and that is said"
/* dev67: days in Java */
address system "rexx" root"/bin/plan42.rex" root"/examples/guest_house.p42" out"/house python3,oorexx,java run" with output stem o.
call check rc == 0, "a guest house: days that are typed and days that the clock gives, in python3, oorexx and java"
address system "python3" root"/tests/java_parity.py" out"/house house" with output stem o.
call check rc == 0, o.[o.0]
/* dev68: views */
do pair over .array~of("shop_views corner", "hall_hire hall")
  parse var pair name pack
  address system "rexx" root"/bin/plan42.rex" root"/examples/"name".p42" out"/v_"name "python3,oorexx run" with output stem o.
  call check rc == 0 & said("PASS python3 views:") & said("PASS oorexx views:") & \said("is left out of the code"), "the views of" name "in python3 and oorexx"
  address system "python3" root"/tests/view_parity.py" out"/v_"name pack with output stem o. error stem e.
  call check rc == 0, o.[o.0]
end
shop = slurp(root"/examples/shop_views.p42") || "0a"x
do try over .array~of("A view called no is the orders where the town is paisley.|Did you mean 'the town of the customer'?", "A view called no is the orders where the state is posted.|the state is one of placed, paid, cancelled", "A view called no is the customers where the town of the order is paisley.|does not belong to a", "A view called no is the gardens.|there is no list and no earlier view called 'gardens'", "A view called no is the orders. The view no has one line for each customer. The view no shows the day.|can differ between the things of one line", "A view called no is the orders where the day is 2027-02-30.|a day is written as 2027-01-31")
  parse var try essay "|" why
  call writeText out"/no_view.p42", shop || essay || "0a"x
  address system "rexx" root"/bin/plan42.rex" out"/no_view.p42" out"/no_view python3,oorexx plan" with output stem o.
  call check said("the view 'no' is left out of the code, whole:") & said(why), "a view that is not understood is left out whole:" why
end
call writeText out"/jo.p42", "Make me a class dog in the package jo. A dog has a name. The name is text from 1 to 20 letters. I keep a list of dogs. I can add a dog to the list." || "0a"x || "The title of the screen is Jo's dogs & more." || "0a"x || "The screen shows the list of dogs. Make me a class walk in the package jo. A walk has a place. The place is text from 1 to 20 letters. I keep a list of walks. I can add a walk to the list. The screen shows the list of walks. A walk belongs to a dog." || "0a"x
address system "rexx" root"/bin/plan42.rex" out"/jo.p42" out"/jo python3,oorexx run" with output stem o.
call check rc == 0, "a title with an apostrophe"
twice = slurp(root"/examples/cancel_shop.p42")~changestr("When I cancel an order I restock the product of each order product with the quantity.", "When I cancel an order I restock the product of each order product with the quantity. When I cancel an order I restock the product of each order product with the quantity.")
call writeText out"/twice.p42", twice || "0a"x
address system "rexx" root"/bin/plan42.rex" out"/twice.p42" out"/twice python3,oorexx run" with output stem o.
call check rc == 0 & said("was said before. It is done once."), "the same sentence twice is done once"
/* every example in the languages without lists: what they derive passes its test */
call SysFileTree root"/examples/*.p42", "ex.", "FO"
wrong = ""
passed = 0
do e = 1 to ex.0
  address system "rexx" root"/bin/plan42.rex" ex.e out"/small java,c,objc run" with output stem o.
  do i = 1 to o.0
    if o.i~abbrev("TEST: ") then do
      if o.i~pos(": PASS") > 0 then passed = passed + 1
      else wrong = wrong filespec("N", ex.e)":" o.i
    end
  end
  address system "grep -rl 'if (1 == 0)'" out"/small" with output stem g.
  if g.0 > 0 then wrong = wrong filespec("N", ex.e)": a rule that is never checked in" g.1
  address system "rm -rf" out"/small"
end
call check wrong == "" & passed > 60, "every example in Java, C and Objective-C ("passed "derived tests)" wrong
/* dev55: the engine breaks: nobody is told that the essay is wrong */
address system "mkdir" out"/broken && cp -r" root"/bin" root"/src" root"/docs" out"/broken && echo 'say 1 +' >> "out"/broken/src/Plan42EmitRules.cls"
address system "rexx" out"/broken/bin/starter.rex" root"/examples/candle_shop_essay.md" out"/broke" with output stem o. error stem e.
call check rc == 4 & SysFileExists(out"/broke/ENGINE_FAULT.txt") & said("BUILT: 0"), "when the engine itself fails that is said, with what it said, and not that the essay is wrong"

/* dev50: the ooDialog screens, drawn and worked in a browser: PLAN42_OODIALOG is the folder
   oodialog-wasm of animatedads/oorexx */
oodialog = value("PLAN42_OODIALOG", , "ENVIRONMENT")
if oodialog \== "" then do
  address system "rexx" root"/bin/plan42.rex" root"/examples/guarded_shop.p42" out"/screens oorexx" with output stem o.
  address system "python3" root"/tests/ood/run_ood.py" oodialog out"/screens/oorexx/shop" out"/screens" with output stem o.
  call check rc == 0 & said("2 passed, 0 failed"), "ooDialog: the shop is worked on a phone screen and at a desk, by its owner, a customer and somebody new"
end
/* dev47: who may see and do what */
address system "rexx" root"/bin/plan42.rex" root"/examples/guarded_shop.p42" out"/guarded python3 run" with output stem o.
code = rc
guards = ""
do i = 1 to o.0
  if o.i~pos("log on and permissions") > 0 then guards = o.i~word(o.i~words - 1)
end
call check code == 0 & guards \== "", "python3: a log on, and who may see and do what ("guards" checks derived)"
how = ""
if value("PLAN42_BROWSER", , "ENVIRONMENT") \== "" then how = "browser"
address system "python3" root"/tests/layout_check.py" out"/guarded/python3/shop" how with output stem o.
call check rc == 0 & o.[o.0]~pos(" 0 faults") > 0, "the pages keep the rules of LAYOUT.md ("o.[o.0]")"
address system "python3" root"/tests/signin_mutants.py" out"/guarded/python3/shop" with output stem o.
call check rc == 0 & o.[o.0] == "22 broken guards, 0 not found", "the derived test finds every guard that is broken on purpose ("o.[o.0]")"
address system "rexx" root"/bin/plan42.rex" root"/examples/guarded_shop.p42" out"/guarded_rexx oorexx run" with output stem o.
code = rc
guards = ""
do i = 1 to o.0
  if o.i~pos("oorexx permissions") > 0 then guards = o.i~word(o.i~words - 1)
end
call check code == 0 & guards \== "", "oorexx: who may see and do what ("guards" checks derived)"
address system "rexx" root"/tests/signin_mutants.rex" out"/guarded_rexx/oorexx/shop" out with output stem o.
call check rc == 0 & o.[o.0] == "20 broken guards, 0 not found", "oorexx: the derived test of the screens finds every guard that is broken on purpose ("o.[o.0]")"
broken = .array~of("if self~mine(number) then out~append(number)=out~append(number)", "if \self~mine(number) then raise=if .false then raise", "if \self~may(op) then raise=if .false then raise", "if above~may(""see"") then above~get(given[k])=nop", "if granted == .nil then return .false=if granted == .nil then return .true")
lived = 0
do pair over broken
  /* the first "=" that stands alone is between the two texts */
  at = pair~lastPos("=out~")
  if at == 0 then at = pair~lastPos("=if ")
  if at == 0 then at = pair~lastPos("=nop")
  address system "rm -rf" out"/mutant && cp -r" out"/guarded_rexx/oorexx/shop" out"/mutant"
  f = .stream~new(out"/mutant/scope.cls")
  whole = f~charIn(1, f~chars)
  f~close
  if whole~pos(pair~left(at - 1)) == 0 then lived = lived + 1
  f~open("write replace")
  f~charOut(whole~changestr(pair~left(at - 1), pair~substr(at + 1)))
  f~close
  address system "cd" out"/mutant && rexx test_scope.rex" with output stem q.
  if rc == 0 then lived = lived + 1
end
call check lived == 0, "oorexx: the derived test finds each of" broken~items "guards that are broken on purpose"
ldap = charIn(root"/examples/guarded_shop.p42", 1, chars(root"/examples/guarded_shop.p42"))~changestr("kept in the database", "kept in LDAP")
call stream root"/examples/guarded_shop.p42", "C", "CLOSE"
f = .stream~new(out"/ldap.p42")
f~open("write replace")
f~charOut(ldap)
f~close
address system "rexx" root"/bin/plan42.rex" out"/ldap.p42" out"/ldap python3 run" with output stem o.
code = rc
call check code == 0 & said("a customer cannot sign up"), "python3: the accounts in LDAP; nobody signs up there, and that is said"
words = .array~of("Customers log in with their email and a password.", "Customers can only see their own orders.", "Only the owner or staff may edit the products.", "Customers can view the products.", "A customer can register.", "The app needs a login.", "Only the owner can change products and prices.", "Only the owner can manage products.")
do sentence over words
  f = .stream~new(out"/words.p42")
  f~open("write replace")
  f~charOut(ldap~changestr("A customer can sign up.", sentence))
  f~close
  address system "rexx" root"/bin/plan42.rex" out"/words.p42" out"/words python3 plan" with output stem o.
  call check rc == 0, "said another way:" sentence
end
call starter root"/examples/corner_shop_essay.md", "corner", 0, "**Built.**"
call check next~pos("Where are the accounts kept? Nobody said. **in the database of the app** (could be: in an LDAP directory") > 0, "one call: where the accounts are kept is asked, database or LDAP"
f = .stream~new(out"/vague.md")
f~open("write replace")
f~lineOut("My customer wants a nice shop.")
f~close
call starter out"/vague.md", "vague", 2, "**Nothing was built.**"
/* dev43: answers of models with no history, filed unchanged */
call starter root"/examples/answers/gemini_candle_shop.md", "gemini_shop", 0, "**Built in part.**"
call check next~pos("## Not read") == 0 & next~pos("Nothing changes the kind of a product") > 0, "gemini: 'goes down by 1' is read, and a kind that is always candle is said"
call starter root"/examples/answers/chatgpt_candle_shop.md", "chatgpt_shop", 0, "**Built in part.**"
call check next~pos("## Not read") == 0 & next~pos("refuses a new") == 0, "chatgpt: the items of an order are derived, though a product starts hidden and with no stock"
call starter root"/examples/answers/luna_candle_shop.md", "luna_shop", 0, "**Built in part.**"
call check next~pos("## Not read") == 0 & next~pos("cannot hold") == 0, "luna: a list spoken of before it is made, and an order with a customer name"
call starter root"/examples/answers/astra_candle_shop.md", "astra_shop", 0, "**Built in part.**"
call check next~pos("## Not read") == 0 & next~pos("Nothing changes the source of an order") > 0, "astra: read whole; a source that is always shop is said"
/* the same brief again, with a longer language section: still no basket */
call starter root"/examples/answers/gemini_candle_shop_2.md", "gemini_shop_2", 0, "**Built.**"
call starter root"/examples/answers/luna_candle_shop_2.md", "luna_shop_2", 0, "**Built"
call check next~pos("## Not read") == 0, "luna 2: a start said before its words, and a total up to 99999999.99"
/* the customer's own complaints, acted out on that shop */
story = .array~of("import sys; sys.dont_write_bytecode = True; sys.path.insert(0, sys.argv[1])", "from product_list import *; from customer_list import *; from order_list import *; from order_line_list import *", "P = ProductList(':memory:'); C = CustomerList(':memory:'); O = OrderList(C, ':memory:'); L = OrderLineList(O, P, ':memory:')", "def no(f, *a):", "    try: f(*a); return 'yes'", "    except RuleBroken: return 'no'", "p = P.add('lavender', '', 8.5, 1); b = C.add('Bob', 'b@x.uk', '1 Road'); r = C.add('Rat', 'r@x.uk', '2 Road'); o = O.add(b, '')", "said = [no(L.add, o, p, 1, 8.5)]", "P.act(p, 'publish'); P.act(p, 'restock', 1); L.add(o, p, 1, 8.5)", "said.append(no(L.add, o, p, 1, 8.5)); said.append(no(O.act, o, 'post'))", "P.change(p, 'lavender', '', 12, 1); said.append(str(L.total_line_total_of(o)))", "O.act(o, 'pay'); O.act(o, 'post'); said.append(no(O.act, o, 'cancel'))", "C.act(r, 'block'); said.append(no(O.add, r, ''))", "P.act(p, 'restock', 20); said.append(no(P.close_one, p)); said.append(no(L.add, O.add(b, ''), p, 1, 12))", "print(' '.join(said))")
f = .stream~new(out"/story.py")
f~open("write replace")
f~arrayOut(story)
f~close
address system "python3" out"/story.py" out"/astra_shop/app/python3/wickandwash" with output stem o.
call check o.0 == 1 & o.1 == "no no no 8.5 no no yes no", "the customer's complaints: no draft sold, no last one twice, no unpaid post, old price kept, no late cancel, no blocked order, a sold product can be retired and is not sold again ("o.1")"
/* dev44: what 6.3 Astra found in that shop: two buyers of the last candle, and a
   failure of the storage halfway through a sale */
call SysMkDir out"/race"
address system "python3" root"/tests/race_last_one.py" out"/astra_shop/app/python3/wickandwash" out"/race" with output stem o.
call check o.0 == 2 & o.1~word(o.1~words) == "0" & o.2~right(21) == "stock 5 of 5, lines 0", "python3: the last one is sold once, and a failure halfway leaves the stock as it was ("o.1")"
call SysMkDir out"/fails"
address system "cp" root"/tests/save_fails.rex" out"/astra_shop/app/oorexx/wickandwash/ && cd" out"/astra_shop/app/oorexx/wickandwash && rexx save_fails.rex" out"/fails" with output stem o.
call check o.0 == 1 & o.1 == "refused 3 3 1 kept 1 2", "oorexx: a file that cannot be written leaves the stock as it was ("o.1")"
/* dev46: a text of an essay never runs as code (found by free-coder) */
address system "python3" root"/tests/hostile_text.py" out"/hostile" with output stem o.
call check rc == 0 & o.[o.0] == "1436 cases: 1122 refused by name, 314 kept as text, 0 failed", "a hostile name is refused, a hostile text stays a text ("o.[o.0]")"
marks = "python3,oorexx"
if value("PLAN42_AS400", , "ENVIRONMENT") \== "" then marks = marks",rpg3"
address system "rexx" root"/bin/plan42.rex" root"/examples/marks_in_texts.p42" out"/marks" marks "run" with output stem o.
call check rc == 0, "a title, a label and what the screen says may have quotes and backslashes ("marks")"
address system "rexx" root"/bin/plan42.rex" root"/examples/marks_in_texts.p42 '"out"/a;touch" out"/shellran' python3" with output stem o.
call check rc == 1 & \SysFileExists(out"/shellran"), "a folder name that the shell would act on is refused"
if value("PLAN42_AS400", , "ENVIRONMENT") \== "" then do
  address system "rexx" root"/bin/plan42.rex" out"/candle/built_from.p42" out"/candle_rpg rpg3 run" with output stem o.
  code = rc
  ran = 0
  do i = 1 to o.0
    if o.i~abbrev("TEST: rpg3: PASS rpg3") then ran = ran + 1
  end
  call check code == 0 & ran == 6, "RPG III: the candle shop passes on AlchemyOS4, without the basket, and says so ("ran")"
  address system "rexx" root"/bin/plan42.rex" out"/astra_shop/built_from.p42" out"/astra_rpg rpg3 run" with output stem o.
  code = rc
  ran = 0
  do i = 1 to o.0
    if o.i~abbrev("TEST: rpg3: PASS rpg3") then ran = ran + 1
  end
  call check code == 0 & ran == 7, "RPG III: a shop whose order and order line begin alike passes on AlchemyOS4 ("ran")"
end
/* dev45: the ways models say a basket */
base = .array~of("Make me a class product in the package w.", "A product has a name and a price.", "The name is text from 1 to 10 letters.", "The price is a number from 0 to 99 with 2 decimal places.", "I keep a list of products.", "I can add a product to the list.", "I can change a product in the list.", "The list is kept.", "The newest product comes first.", "Make me a class order in the package w.", "A order has a note.", "The note is text from 0 to 10 letters.", "I keep a list of orders.", "I can add an order to the list.", "The list is kept.", "The newest order comes first.")
k = 0
do way over .array~of("An order contains several products, each with a quantity and a price.", "An order contains several products, each with a quantity and the product price at the time of ordering.", "An order holds many different products, each with its own quantity.", "An order can contain one or more products, each with a quantity and a price charged.")
  k = k + 1
  lines = base~copy
  lines~append(way)
  f = .stream~new(out"/way"k".p42")
  f~open("write replace")
  f~arrayOut(lines)
  f~close
  address system "rexx" root"/bin/plan42.rex" out"/way"k".p42" out"/way"k "python3,oorexx run" with output stem o.
  code = rc
  ran = 0
  do i = 1 to o.0
    if o.i~abbrev("TEST:") & o.i~pos(": PASS ") > 0 then ran = ran + 1
  end
  call check code == 0 & ran == 10, "a basket:" way
end
/* half of a line that is not read does not change the action before it */
f = .stream~new(out"/half.md")
f~open("write replace")
f~arrayOut(.array~of("# A jar", "", "It holds sweets.", "", "- Make me a class jar in the package sweets.", "- A jar has a count.", "- The count is a number from 0 to 100 with 0 decimal places.", "- A new jar starts with a count of 0.", "- The handful is a number from 1 to 10 with 0 decimal places.", "- I can fill a jar. The count goes up by the handful. Call it fill.", "- I can somehow empty it. The count goes down by the handful. Call it empty."))
f~close
call starter out"/half.md", "half", 0, "**Built.**"
call check next~pos("goes down by the handful") > 0 & next~pos("'fill': the count goes up by the handful.") > 0, "one call: a line that is half read is left out whole, and said"
/* dev35: closing */
derived = ""
do name over .array~of("membel", "loanl")
  f = .stream~new(out"/seven_rpg/rpg3/test_"name"_os4.rex")
  if f~query("exists") \== "" then derived = derived || f~charin(1, f~chars)
  f~close
end
call check derived~pos('"the screen says when it was closed"') > 0 & derived~pos('"nothing is added to a closed member"') > 0 & derived~pos('that still has open loans is not closed') > 0, "RPG III: the derived tests close, and try what a closed one refuses"
/* dev37: an add and a close that do an action on the thing it belongs to */
call check derived~pos('"while it is open, its tool takes no second"') > 0 & derived~pos('can be taken again"') > 0, "RPG III: a loan lends its tool on add and returns it on close, and the derived test tries both"
/* dev38: how many are open, and a total for each owner, on the owner's screen */
call check derived~pos('screen adds the new one to open loans') > 0 & derived~pos('screen adds the new one to total length of loans') > 0, "RPG III: the derived test reads the member's open loans and total length before and after a loan"
/* dev39: the day a thing was added */
call check derived~pos('the screen says the day it was added, on a later day too') > 0, "RPG III: the derived test adds on another day and reads that day later"
/* dev40: a rule of a new thing that reads the thing it belongs to */
call check derived~pos('refused by the rule of the member') > 0 & derived~pos('added when the member fits the rule') > 0, "RPG III: the derived test breaks the member's standing, is refused, puts it right and adds"
/* dev34: the day a thing is due, and overdue */
derived = ""
f = .stream~new(out"/seven_rpg/rpg3/test_loanl_os4.rex")
if f~query("exists") \== "" then derived = f~charin(1, f~chars)
f~close
call check derived~pos('"the screen says the day it is due"') > 0 & derived~pos('"the day after, it is marked overdue"') > 0 & derived~pos('CHGJOB DATE') > 0, "RPG III: the derived test reads the due day and moves the job date"
address system "rexx" root"/bin/plan42.rex" root"/examples/adoption.p42" out"/adopt python3,oorexx,java run" with output stem o.
passed = 0
skipped = .false
calls = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("DERIVE: java:") == 1 & o.i~pos("nothing is written") > 0 then skipped = .true
end
got = ""
f = .stream~new(out"/adopt/python3/shelter/test_cat.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check passed == 11 & \skipped, "a status that is one of three words: 11 derived tests pass in python3, oorexx and java ("passed")"
call check got~pos("a1.foster()") > 0 & got~pos("refused(a1.foster)") > 0 & got~pos("a1.feed(1)") > 0, "the derived test does each action and also sees it refused; an action is given a value inside its limits"
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_shelter_adoption_shapes.p42" out"/shapes4 python3 plan" with output stem o.
unknown = 0
do i = 1 to o.0
  if o.i~pos("I do not know this statement") > 0 | o.i~pos("STATUS: UNKNOWN") > 0 | o.i~pos("  ? line") > 0 then unknown = unknown + 1
end
call check unknown == 0, "every example sentence of docs/PROMPT_CAT_SHELTER_ADOPTION.md is read"

/* Luna 5.6 instant's answer to the adoption prompt, all on one line: five
   actions on one line are five actions, a class may stand inside the action
   sentence, a name may be a word of the language, and a held owner that also
   "belongs to" is one thing */
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/gpt-5.6-luna-instant_adoption.p42" out"/luna python3,oorexx run" with output stem o.
passed = 0
bad = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 then bad = bad + 1
end
call check passed == 12 & bad == 0, "Luna's one-line answer: 12 derived tests pass in python3 and oorexx, no question ("passed bad")"
got = ""
f = .stream~new(out"/luna/python3/shelter/cat.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
parse var got "def foster(self):" body "def return_(self):" .
call check body~pos("in a foster the state must be waiting") > 0 & body~pos("in a return") == 0 & body~pos("in an adopt") == 0, "an action has its own rules and no other action's (five actions on one line were one action before dev14)"
call check got~pos("def return_(self):") > 0 & got~pos("def send_to_a_foster_family") == 0 & got~pos("def foster(self):") > 0, "'Call it return' is return_ in python3; 'I can send a cat to a foster family' finds the cat inside the sentence"
got = ""
f = .stream~new(out"/luna/python3/shelter/visit.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("def __init__(self, visitor, duration):") > 0, "'A visit has ... a cat' and 'A visit belongs to a cat' are one thing: the visit is made from its own two values"

/* Gemini's answer to the same prompt, one statement on a line */
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/gemini_adoption.p42" out"/gemini_ad python3,oorexx run" with output stem o.
passed = 0
bad = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 then bad = bad + 1
end
call check passed == 12 & bad == 0, "Gemini's adoption answer: 12 derived tests pass in python3 and oorexx, no question ("passed bad")"

/* an answer against its brief: the owner of the brief writes checks, the
   engine runs them on the facts of the answer */
briefFile = root"/docs/BRIEF_CAT_SHELTER_ADOPTION.checks"
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/gpt-5.6-luna-instant_adoption.p42" out"/brief_luna python3 plan" briefFile with output stem o.
total = ""
miss = ""
follows = 0
do i = 1 to o.0
  if o.i~pos("BRIEF:") == 1 then total = o.i
  if o.i~pos("NOT MET") > 0 then miss = miss o.i
  if o.i~pos("FOLLOWS:") == 1 then follows = follows + 1
end
call check total == "BRIEF: 15 of 16 checks met" & miss~pos("When a cat is adopted I cannot feed it") > 0, "Luna's answer against the brief: 15 of 16, and the one not met is the rule it left out ("total")"
call check follows == 3, "what follows is worked out for each of the three words of the state"
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/gemini_adoption.p42" out"/brief_gemini python3 plan" briefFile with output stem o.
total = ""
do i = 1 to o.0
  if o.i~pos("BRIEF:") == 1 then total = o.i
end
call check total == "BRIEF: 16 of 16 checks met", "Gemini's answer against the same brief: 16 of 16 ("total")"
got = ""
f = .stream~new(out"/brief_gemini/clarify.txt")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("It follows: when the state of a cat is adopted, I can: mark hunger on.") > 0, "the second call shows the author what follows from the statements"

/* the tool library: ChatGPT's answer to docs/PROMPT_TOOL_LIBRARY.md, unchanged,
   scored with the checks of the brief in ChatGPT's own words for the states */
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/chatgpt_tool_library.p42" out"/chatgpt_tl python3,oorexx run" root"/examples/answers/chatgpt_tool_library.checks" with output stem o.
passed = 0
bad = 0
total = ""
second = .false
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
  if o.i~pos("CLARIFY") == 1 & o.i~pos("already belongs to a tool") > 0 then second = .true
  if o.i~pos("RULE PLACED:") == 1 & o.i~pos("('A loan belongs to a member')") > 0 then second = .true
end
call check passed == 17 & bad == 0, "ChatGPT's tool library: 17 derived tests pass in python3 and oorexx, no question ("passed bad")"
call check total == "BRIEF: 23 of 23 checks met", "ChatGPT's tool library against the brief: 23 of 23 ("total")"
got = ""
f = .stream~new(out"/chatgpt_tl/python3/toolshed/loan_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check second & got~pos("def add(self, tool_number, member_number,") > 0, "a second 'belongs to' is in the code since dev18: a loan is added with the number of its tool and of its member (a point up to dev17)"
got = ""
f = .stream~new(out"/chatgpt_tl/python3/toolshed/tool_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("return thing.state == 3 or thing.wear > 7") > 0, "two 'is marked when' sentences both hold (the last one took the place of the first before dev16)"
got = ""
f = .stream~new(out"/chatgpt_tl/python3/toolshed/loan.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("def __init__(self, loan_period):") > 0, "'A loan has a loan period': the value keeps its whole name"
got = ""
f = .stream~new(out"/chatgpt_tl/python3/toolshed/tool.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
parse var got "def record_wear(self, wear_increase):" body "def return_(self):" .
call check body~pos("in a record wear the state must be loaned") > 0, "'In a record wear ...': an action is found by a short name of two words"
/* ChatGPT's second answer, after the prompt said that one action may change
   more than one value */
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/chatgpt_tool_library_2.p42" out"/chatgpt_tl2 python3,oorexx run" root"/examples/answers/chatgpt_tool_library_2.checks" with output stem o.
passed = 0
bad = 0
total = ""
third = .false
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
  if o.i~pos("FOLLOWS: when the status of a member is good, I can: give a strike to, give a third strike to") == 1 then third = .true
end
call check passed == 17 & bad == 0 & total == "BRIEF: 23 of 23 checks met", "ChatGPT's second tool library: 17 derived tests pass, no question, 23 of 23 ("passed bad total")"
call check third, "what follows tries every value of a small whole number: a third strike can be given when the count is 2"
got = ""
f = .stream~new(out"/chatgpt_tl2/python3/toolshed/tool_web.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("Wear score from 0 to 10") > 0, "'Call the wear score Wear score from 0 to 10 on the screen': the words of a label are the author's, and no limit"

/* my own answer to the same brief, which says two changes in one action */
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library.p42" out"/own_tl python3,oorexx run" root"/docs/BRIEF_TOOL_LIBRARY.checks" with output stem o.
passed = 0
total = ""
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
end
call check passed == 17 & total == "BRIEF: 23 of 23 checks met", "the reference answer to the tool library: 17 derived tests pass and 23 of 23 checks ("passed total")"

/* dev18: two owners, a rule that reads the owner, a change by itself, a total */
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library_2.p42" out"/own_tl2 python3,oorexx run" root"/docs/BRIEF_TOOL_LIBRARY_2.checks" with output stem o.
passed = 0
bad = 0
total = ""
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
end
call check passed == 17 & bad == 0 & total == "BRIEF: 28 of 28 checks met", "the tool library with the dev18 shapes: 17 derived tests pass and 28 of 28 checks ("passed bad total")"
got = ""
f = .stream~new(out"/own_tl2/python3/toolshed/loan_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("def add(self, tool_number, member_number, days, note):") > 0 & got~pos("def count_of(self, number, whose=None):") > 0, "'A loan belongs to a tool' and '... to a member': one number for each, and the loans of either are counted"
call check got~pos("if self.owners2.get(member_number).standing != 1:") > 0 & got~pos("if self.owners.get(tool_number).wear > 7:") > 0, "'In a new loan the standing of the member must be good': the rule reads the member, before anything is kept"
got = ""
f = .stream~new(out"/own_tl2/python3/toolshed/test_loan_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos('"refused: in a new loan the standing of the member must be good"') > 0 & got~pos('"added: the standing of the member is 1"') > 0, "the derived test of that rule adds a loan for a member that passes and is refused for one that does not"
got = ""
f = .stream~new(out"/own_tl2/python3/toolshed/member.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("def _settle(self):") > 0 & got~pos("if self.strikes == 3:") > 0 & got~pos("self.standing = 2 ") > 0 & got~pos("# barred") > 0, "'When the strikes is 3 the standing becomes barred': it happens by itself, after each action"
got = ""
f = .stream~new(out"/own_tl2/python3/toolshed/test_member.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
parse var got 'a1 = Member(' . 'a1.strike(1)' three 'check(' first ')' .
call check three~countStr("a1.strike(1)") == 2 & first~pos("a1.standing - (2") > 0, "the test of the change by itself is the shortest run that sets it off: three strikes, then the member is barred"
got = ""
f = .stream~new(out"/own_tl2/oorexx/toolshed/member.cls")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("::method settle") > 0 & got~pos("if self~strikes = 3 then self~standing = 2") > 0, "the same change by itself in ooRexx"
got = ""
f = .stream~new(out"/own_tl2/python3/toolshed/tool_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
web = ""
f = .stream~new(out"/own_tl2/python3/toolshed/tool_web.py")
if f~query("exists") \== "" then web = f~charin(1, f~chars)
f~close
call check got~pos("def total_cost(self):") > 0 & web~pos("('cost', ""Cost to replace"", ") > 0, "'The screen shows the total of the cost of the tools': the list adds it up and the page shows it, with the label of the value"
got = ""
f = .stream~new(out"/own_tl2/python3/toolshed/schema.sql")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~countStr("CREATE TABLE") == 3 & got~pos("member_number INTEGER NOT NULL") > 0, "schema.sql has every table of the package (only the last one up to dev17)"
/* ChatGPT's third answer: to the prompt with the dev18 shapes, unchanged; it
   passed on its first run with no change to the engine */
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/chatgpt_tool_library_3.p42" out"/chatgpt_tl3 python3,oorexx run" root"/examples/answers/chatgpt_tool_library_3.checks" with output stem o.
passed = 0
bad = 0
total = ""
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
end
call check passed == 17 & bad == 0 & total == "BRIEF: 28 of 28 checks met", "ChatGPT's third tool library, with the dev18 shapes: 17 derived tests pass, no question, 28 of 28 ("passed bad total")"
/* dev19: to add a thing does an action on the thing it belongs to */
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library_3.p42" out"/own_tl3 python3,oorexx run" root"/docs/BRIEF_TOOL_LIBRARY_3.checks" with output stem o.
passed = 0
bad = 0
total = ""
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
end
call check passed == 17 & bad == 0 & total == "BRIEF: 29 of 29 checks met", "the tool library with 'When I add a loan I lend the tool': 17 derived tests pass and 29 of 29 checks ("passed bad total")"
got = ""
f = .stream~new(out"/own_tl3/python3/toolshed/loan_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
parse var got "thing = Loan(days, note)" between "INSERT INTO loans" .
call check between~pos('self.owners.act(tool_number, "lend", 1)') > 0, "to add a loan lends its tool: after the checks of the new loan and before the loan is kept"
got = ""
f = .stream~new(out"/own_tl3/python3/toolshed/test_loan_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("owners.get(made1[0]).state - (2)") > 0 & got~pos("'lend' refuses a second time, so a second loan of the same tool is refused") > 0 & got~pos("store.add(own1(), nO2,") > 0, "its derived test: a new tool for each loan, the tool is out after the add, and a second loan of the same tool is refused"
got = ""
f = .stream~new(out"/own_tl3/oorexx/toolshed/loan_list.cls")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos('owners~act(ownerNumber, "lend", 1)') > 0, "the same in ooRexx"
/* an action that a new owner refuses, and that something can prepare it for
   (dev42, dev45), is derived; one that nothing can prepare it for is a point */
address system "sed 's/When I add a loan I lend the tool/When I add a loan I finish the tool with 1/'" root"/examples/tool_library_3.p42 >" out"/later.p42"
address system "sed '/^I can repair a tool/d; /^In a repair/d'" out"/later.p42 >" out"/never.p42"
later = .true
address system "rexx" root"/bin/plan42.rex" out"/later.p42" out"/later python3 plan" with output stem o.
do i = 1 to o.0
  if o.i~pos("CLARIFY") == 1 & o.i~pos("'finish' refuses a new tool") > 0 then later = .false
end
address system "rexx" root"/bin/plan42.rex" out"/never.p42" out"/never python3 plan" with output stem o.
never = .false
do i = 1 to o.0
  if o.i~pos("CLARIFY") == 1 & o.i~pos("'finish' refuses a new tool") > 0 then never = .true
end
call check later, "an action that a tool can be prepared for is no point"
call check never, "an action that refuses every new tool is a point: no loan could ever be added"
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_tool_library_3_shapes.p42" out"/shapes6 python3,oorexx run" with output stem o.
passed = 0
asked = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("  ? line") > 0 | o.i~pos("FAILED") > 0 then asked = asked + 1
end
call check asked == 0 & passed == 12, "every example sentence of docs/PROMPT_TOOL_LIBRARY_3.md is read, and what they say passes its derived tests ("asked passed")"
/* dev20: the day a thing is due */
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library_4.p42" out"/own_tl4 python3,oorexx run" root"/docs/BRIEF_TOOL_LIBRARY_4.checks" with output stem o.
passed = 0
bad = 0
total = ""
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
end
call check passed == 17 & bad == 0 & total == "BRIEF: 31 of 31 checks met", "the tool library with a day a loan is due: 17 derived tests pass and 31 of 31 checks ("passed bad total")"
got = ""
f = .stream~new(out"/own_tl4/python3/toolshed/test_loan_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos('store.due(nS) == "2027-01-04"') > 0 & got~pos('store.due(nY) == "2028-01-02"') > 0 & got~pos('"the day after, it is overdue"') > 0, "'A loan is due the length days after it was added': by the calendar, over the end of a year, and overdue from the day after"
got = ""
f = .stream~new(out"/own_tl4/oorexx/toolshed/loan_list.cls")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("::method due") > 0 & got~pos("~addDays(self~get(number)~length)") > 0 & got~pos("::method overdue") > 0, "the same day in ooRexx"
web = ""
f = .stream~new(out"/own_tl4/python3/toolshed/loan_web.py")
if f~query("exists") \== "" then web = f~charin(1, f~chars)
f~close
call check web~pos("due_mark=True") > 0 & web~pos("    due=True") > 0, "an overdue loan is marked on the page, and the page shows the day"
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_tool_library_4_shapes.p42" out"/shapes7 python3,oorexx run" with output stem o.
passed = 0
asked = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("  ? line") > 0 | o.i~pos("FAILED") > 0 then asked = asked + 1
end
call check asked == 0 & passed == 14, "every example sentence of docs/PROMPT_TOOL_LIBRARY_4.md is read, and what they say passes its derived tests ("asked passed")"
/* dev23: a thing that is closed, not removed */
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library_5.p42" out"/own_tl5 python3,oorexx run" root"/docs/BRIEF_TOOL_LIBRARY_5.checks" with output stem o.
passed = 0
bad = 0
total = ""
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
end
call check passed == 17 & bad == 0 & total == "BRIEF: 36 of 36 checks met", "the tool library that closes its loans: 17 derived tests pass and 36 of 36 checks ("passed bad total")"
got = ""
do name over .array~of("python3/toolshed/test_loan_list.py", "oorexx/toolshed/test_loan_list.rex")
  f = .stream~new(out"/own_tl5/"name)
  if f~query("exists") \== "" then got = got || f~charin(1, f~chars)
  f~close
end
call check got~countStr("a loan cannot be closed twice") == 2 & got~countStr("a closed loan is not overdue") == 2 & got~countStr("after the close, the same tool takes a new loan") == 2 & got~countStr("a tool with an open loan cannot be closed") == 2 & got~countStr("nothing is added to a closed member") == 2 & got~countStr("to close a loan did 'return' on its tool") == 4, "the derived tests of a list that can be closed say each rule of closing, in python3 and oorexx"
/* every shape of the fifth prompt */
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_tool_library_5_shapes.p42" out"/shapes8 python3,oorexx run" with output stem o.
passed = 0
asked = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("  ? line") > 0 | o.i~pos("FAILED") > 0 then asked = asked + 1
end
call check asked == 0 & passed == 14, "every example sentence of docs/PROMPT_TOOL_LIBRARY_5.md is read, and what they say passes its derived tests ("asked passed")"
/* dev24: a total for each owner, and lists shown by a value */
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library_6.p42" out"/own_tl6 python3,oorexx run" root"/docs/BRIEF_TOOL_LIBRARY_6.checks" with output stem o.
passed = 0
bad = 0
total = ""
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
end
call check passed == 17 & bad == 0 & total == "BRIEF: 40 of 40 checks met", "the sixth tool library: 17 derived tests pass and 40 of 40 checks ("passed bad total")"
got = ""
do name over .array~of("python3/toolshed/test_member_list.py", "python3/toolshed/test_loan_list.py", "python3/toolshed/test_loan_web.py", "python3/toolshed/test_tool_web.py", "python3/toolshed/test_tool_list.py")
  f = .stream~new(out"/own_tl6/"name)
  if f~query("exists") \== "" then got = got || f~charin(1, f~chars)
  f~close
end
call check got~pos("add up to the total of them all") > 0 & got~pos("shows the total of the length beside each one") > 0 & got~pos("the page shows only the tools where the state is on the shelf") > 0 & got~pos("a link shows the tools where the state is out") > 0 & got~pos("the list is not shown by a value it has not got") > 0, "the derived tests say each total for one owner and each way the screen is shown"
got = ""
do name over .array~of("python3/toolshed/loan_list.py", "python3/toolshed/member_web.py", "python3/toolshed/tool_web.py", "oorexx/toolshed/loan_list.cls", "oorexx/toolshed/tool_list.cls")
  f = .stream~new(out"/own_tl6/"name)
  if f~query("exists") \== "" then got = got || f~charin(1, f~chars)
  f~close
end
call check got~pos("def total_length_of") > 0 & got~pos("('length', ") > 0 & got~pos("('state', 1, 'on the shelf'),") > 0 & got~pos("::method totalLengthOf") > 0 & got~pos("::method where") > 0, "the total beside each member, the links, and the same list methods in ooRexx"
/* every shape of the sixth prompt */
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_tool_library_6_shapes.p42" out"/shapes9 python3,oorexx run" with output stem o.
passed = 0
asked = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("  ? line") > 0 | o.i~pos("FAILED") > 0 then asked = asked + 1
end
call check asked == 0 & passed == 14, "every example sentence of docs/PROMPT_TOOL_LIBRARY_6.md is read, and what they say passes its derived tests ("asked passed")"
/* dev25: the outside is told; by itself it only records */
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library_7.p42" out"/own_tl7 python3,oorexx run" root"/docs/BRIEF_TOOL_LIBRARY_7.checks" with output stem o.
passed = 0
bad = 0
total = ""
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
end
call check passed == 17 & bad == 0 & total == "BRIEF: 42 of 42 checks met", "the seventh tool library: 17 derived tests pass and 42 of 42 checks ("passed bad total")"
got = ""
do name over .array~of("python3/toolshed/test_loan_list.py", "oorexx/toolshed/test_loan_list.rex")
  f = .stream~new(out"/own_tl7/"name)
  if f~query("exists") \== "" then got = got || f~charin(1, f~chars)
  f~close
end
call check got~countStr("an overdue loan is told once") == 2 & got~countStr("a closed loan is never told") == 2 & got~countStr("the failure is recorded") == 2, "the derived tests say: told once, never a closed thing, and a failing routine is recorded, in python3 and oorexx"
got = ""
do name over .array~of("python3/toolshed/loan_list.py", "python3/toolshed/tool_list.py", "oorexx/toolshed/loan_list.cls")
  f = .stream~new(out"/own_tl7/"name)
  if f~query("exists") \== "" then got = got || f~charin(1, f~chars)
  f~close
end
call check got~pos("class LoanOutside:") > 0 & got~pos("def tell_overdue") > 0 & got~pos("self.outside.tell('label'") > 0 & got~pos("::method tellOverdue") > 0 & got~pos("smtplib") == 0 & got~pos("subprocess") == 0, "the outside object is derived, and nothing in it sends or prints"
f = .stream~new(out"/nohook.checks")
f~open("write replace")
f~lineout("When I add a member I tell the outside bell.")
f~close
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library_7.p42" out"/nohook python3 run" out"/nohook.checks" with output stem o.
met = ""
do i = 1 to o.0
  if o.i~pos("outside 'bell'") > 0 then met = o.i
end
call check met~pos("NOT MET") > 0, "a check that names a hook no sentence has is not met, by name ("met")"
/* every shape of the seventh prompt */
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_tool_library_7_shapes.p42" out"/shapes10 python3,oorexx run" with output stem o.
passed = 0
asked = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("  ? line") > 0 | o.i~pos("FAILED") > 0 then asked = asked + 1
end
call check asked == 0 & passed == 14, "every example sentence of docs/PROMPT_TOOL_LIBRARY_7.md is read, and what they say passes its derived tests ("asked passed")"
/* a small list that can be closed; a file written before the list could be closed */
job = .array~of("Make me a class job in the package shop.", "A job has a title and a hours.", "The title is text from 1 to 30 letters.", "The hours is a number from 0 to 99 with 0 decimal places.", "I keep a list of jobs.", "I can add a job to the list.", "I can close a job in the list.", "The oldest job comes first.", "The list is kept.")
f = .stream~new(out"/job.p42")
f~open("write replace")
f~arrayOut(job)
f~close
address system "rexx" root"/bin/plan42.rex" out"/job.p42" out"/job python3,oorexx,rpg3 run" with output stem o.
passed = 0
noted = .false
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("is not derived in RPG III") > 0 then noted = .true
end
wanted = 4
if value("PLAN42_AS400", , "ENVIRONMENT") \== "" then wanted = 5
call check passed == wanted & \noted, "a list that can be closed: python3, oorexx and RPG III pass, and nothing is left out ("passed noted")"
old = out"/old_jobs.txt"
f = .stream~new(old)
f~open("write replace")
f~lineOut("next" || d2c(9) || 2)
f~lineOut("1" || d2c(9) || "paint the door" || d2c(9) || "3" || d2c(9) || ".")
f~close
probe = out"/job/oorexx/shop/probe.rex"
f = .stream~new(probe)
f~open("write replace")
f~arrayOut(.array~of('store = .JobList~new("'old'")', 'was = "[" || store~closed(1) || "]" store~get(1)~hours', "store~closeOne(1)", 'again = .JobList~new("'old'")', 'say was (again~closed(1)~length)', '::requires "job_list.cls"'))
f~close
address system "rexx" probe with output stem o.
call check o.0 == 1 & o.1 == "[] 3 19", "a line of the file without the closed field is an open thing, and it can be closed ("o.1")"
/* what is said about closing when nothing can be closed is a point, not code */
f = .stream~new(out"/noclose.p42")
f~open("write replace")
do line over job
  if line == "I can close a job in the list." then f~lineOut("The screen does not show a closed job.")
  else f~lineOut(line)
end
f~close
address system "rexx" root"/bin/plan42.rex" out"/noclose.p42" out"/noclose python3 plan" with output stem o.
asked = .false
do i = 1 to o.0
  if o.i~pos("can a job be closed?") > 0 then asked = .true
end
call check asked, "'The screen does not show a closed job' with no 'I can close a job' is a question to the author"
/* the version is said in the sources and twice in integration.json: dev18
   went to the Autobuild with dev17 in integration.json and came back ERROR */
address system "rexx" root"/bin/plan42.rex" root"/examples/bank.p42" out"/version python3 plan" with output stem o.
parse var o.1 "Plan42 statements " version "," .
got = ""
f = .stream~new(root"/integration.json")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check version \== "" & got~countStr('"'version'"') == 1 & got~countStr("plan42_statements_v"version'"') == 1 & got~countStr("0.1-dev") == 2, "integration.json names the version of the sources ("version"), as the version and in the path"
/* dev21: DeepSeek's answer to the prompt with every shape up to dev20,
   unchanged: a class with a word in front of it, a three-word short name,
   and one name ("state") for two different values */
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/deepseek_tool_library_4.p42" out"/deepseek_tl4 python3,oorexx run" root"/examples/answers/deepseek_tool_library_4.checks" with output stem o.
passed = 0
bad = 0
total = ""
noted = .false
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
  if o.i~pos("BRIEF:") == 1 then total = o.i
  if o.i~pos("NOTE:") == 1 & o.i~pos("kept under the name 'member state'") > 0 then noted = .true
end
call check passed == 17 & bad == 0 & total == "BRIEF: 31 of 31 checks met", "DeepSeek's tool library: no question, 17 derived tests pass, 31 of 31 ("passed bad total")"
got = ""
f = .stream~new(out"/deepseek_tl4/python3/toolshed/member.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
tool = ""
f = .stream~new(out"/deepseek_tl4/python3/toolshed/tool.py")
if f~query("exists") \== "" then tool = f~charin(1, f~chars)
f~close
values = ""
f = .stream~new(out"/deepseek_tl4/python3/toolshed/values.py")
if f~query("exists") \== "" then values = f~charin(1, f~chars)
f~close
call check noted & got~pos("self.member_state = 1") > 0 & tool~pos("self.state = 1") > 0 & values~countStr("def read_state(") == 1 & values~countStr("def read_member_state(") == 1, "one name for two values: the state of a tool keeps its name, the state of a member is 'member state', and the report says so"
call check got~pos("def reinstate(self):") > 0 & got~pos("def take_strike_off(self, strike_removal):") > 0, "'I can let a barred member back in' is an action of a member, and it does not take the name of the action before it"
/* dev22: one brief for every answer, with the answer's words in a file of their own */
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/deepseek_tool_library_4.p42" out"/deepseek_words python3 plan" root"/docs/BRIEF_TOOL_LIBRARY_4.checks,"root"/examples/answers/deepseek_tool_library_4.words" with output stem o.
total = ""
noted = 0
do i = 1 to o.0
  if o.i~pos("BRIEF:") == 1 then total = o.i
  if o.i~pos("BRIEF note:") == 1 then noted = noted + 1
end
call check total == "BRIEF: 31 of 31 checks met" & noted == 0, "DeepSeek's answer against the brief's own checks and eight lines of words: 31 of 31, every word used ("total noted")"
/* a word line that cannot be read counts against the score; a word in no check is named */
wfile = out"/bad.words"
f = .stream~new(wfile)
f~open("write replace")
f~lineOut('By "out" means "on loan".')
f~lineOut('By "hammer" I mean "lend".')
f~close
address system "rexx" root"/bin/plan42.rex" root"/examples/answers/deepseek_tool_library_4.p42" out"/deepseek_words_bad python3 plan" root"/docs/BRIEF_TOOL_LIBRARY_4.checks,"wfile with output stem o.
total = ""
noted = 0
cannot = 0
do i = 1 to o.0
  if o.i~pos("BRIEF:") == 1 then total = o.i
  if o.i~pos("BRIEF note: the word 'hammer' is in no check") == 1 then noted = noted + 1
  if o.i~pos("cannot be checked (a word line is:") > 0 then cannot = cannot + 1
end
call check total~word(4) == 32 & total~word(2) < 31 & noted == 1 & cannot == 1, "a word line that cannot be read is one check that is not met, and a word in no check is named ("total noted cannot")"
/* one pass: what is put in is not read again */
b = .P42Builder~new
w = .directory~new
w["in repair"] = "repair"
w["repair"] = "send for repair"
u = .set~new
call check b~inTheirWords("a tool is in repair", w, u) == "a tool is repair" & b~inTheirWords("i can repair it", w, u) == "i can send for repair it", "words are put in one pass, the longest first"
/* the answer of dev16, without the new shapes, against the stricter brief */
address system "rexx" root"/bin/plan42.rex" root"/examples/tool_library.p42" out"/own_tl_strict python3 plan" root"/docs/BRIEF_TOOL_LIBRARY_2.checks" with output stem o.
total = ""
missed = ""
do i = 1 to o.0
  if o.i~pos("BRIEF:") == 1 then total = o.i
  if o.i~pos("BRIEF check") == 1 & o.i~pos("NOT MET") > 0 then missed = missed o.i~word(3)
end
call check total == "BRIEF: 23 of 28 checks met" & missed~space == "22: 32: 33: 34: 35:", "the dev16 answer against the stricter brief: 23 of 28, and the five not met are the five new ones ("total missed")"
/* three lists in a chain, with a rule that reads the owner and a total */
address system "rexx" root"/bin/plan42.rex" root"/examples/three_lists.p42" out"/chain python3,oorexx run" with output stem o.
passed = 0
bad = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("FAILED") > 0 | o.i~pos("  ? line") > 0 | o.i~pos("condition") > 0 then bad = bad + 1
end
call check passed == 12 & bad == 0, "three lists in a chain (a visit of a cat of a shelter): every derived test opens the lists above it ("passed bad")"
/* what cannot be: a ring, and a rule no value passes */
call lineout out"/ring.p42", "Make me a class box in the package p. A box has a size. The size is a number from 0 to 3 with 0 decimal places. I keep a list of boxes. I can add a box to the list."
call lineout out"/ring.p42", "Make me a class lid in the package p. A lid has a colour. The colour is a number from 0 to 3 with 0 decimal places. I keep a list of lids. I can add a lid to the list."
call lineout out"/ring.p42", "A lid belongs to a box. A box belongs to a lid."
call lineout out"/ring.p42", "In a new lid the size of the box must not be over 1. In a new lid the size of the box must not be under 2."
call lineout out"/ring.p42", "When the size is 3 the nothing becomes 1."
call lineout out"/ring.p42"
address system "rexx" root"/bin/plan42.rex" out"/ring.p42" out"/ring python3 plan" with output stem o.
ring = .false
never = .false
noclass = .false
do i = 1 to o.0
  if o.i~pos("CLARIFY") == 1 & o.i~pos("so a box cannot belong to a lid") > 0 then ring = .true
  if o.i~pos("CLARIFY") == 1 & o.i~pos("no lid can ever be added") > 0 then never = .true
  if o.i~pos("CLARIFY") == 1 & o.i~pos("no class holds both") > 0 then noclass = .true
end
call check ring & never & noclass, "what cannot be is a point each: a ring of two lists, rules that no value passes, a change by itself of a value nobody has ("ring never noclass")"

/* every example sentence of the prompt is a statement the engine knows */
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_tool_library_2_shapes.p42" out"/shapes5 python3,oorexx run" with output stem o.
passed = 0
asked = 0
do i = 1 to o.0
  if o.i~pos("TEST:") == 1 & o.i~pos("PASS") > 0 then passed = passed + 1
  if o.i~pos("  ? line") > 0 | o.i~pos("FAILED") > 0 then asked = asked + 1
end
call check asked == 0 & passed == 12, "every example sentence of docs/PROMPT_TOOL_LIBRARY_2.md is read, and what they say passes its derived tests ("asked passed")"
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_cats_shapes.p42" out"/shapes python3 plan" with output stem o.
unknown = 0
do i = 1 to o.0
  if o.i~pos("I do not know this statement") > 0 | o.i~pos("STATUS: UNKNOWN") > 0 then unknown = unknown + 1
end
call check unknown == 0, "every example sentence of docs/PROMPT_I_LOVE_CATS.md is read"
address system "rexx" root"/bin/plan42.rex" root"/examples/prompt_shelter_shapes.p42" out"/shapes2 python3 plan" with output stem o.
unknown = 0
do i = 1 to o.0
  if o.i~pos("I do not know this statement") > 0 | o.i~pos("STATUS: UNKNOWN") > 0 then unknown = unknown + 1
end
call check unknown == 0, "every example sentence of docs/PROMPT_CAT_SHELTER.md is read"
/* what two models could not say on 30 Dec is said now, and lands in the code */
address system "rexx" root"/bin/plan42.rex" root"/examples/shelter.p42" out"/said python3,oorexx" with output stem o.
got = ""
f = .stream~new(out"/said/python3/shelter/cat_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("Another cat to love!") > 0 & got~pos("self.clock()") > 0 & got~pos("def act(") > 0, "the author's own message, the day it was added, and actions on a thing of the list are in the derived python3"
got = ""
f = .stream~new(out"/said/oorexx/shelter/cat_list.cls")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("Another cat to love!") > 0 & got~pos("::method added") > 0 & got~pos("::method act") > 0, "and in the derived oorexx"
/* nobody said the order or whether it is kept: two points, and reply 2 changes the code */
lp = out"/list_points.p42"
f = .stream~new(lp)
f~open("write replace")
f~lineout("Make me a class cat in the package cats.")
f~lineout("A cat has a name.")
f~lineout("The name is text from 1 to 20 letters.")
f~lineout("I keep a list of cats.")
f~lineout("I can add a cat to the list.")
f~close
address system "rexx" root"/bin/plan42.rex" lp out"/lp1 python3 plan" with output stem o.
points = 0
do i = 1 to o.0
  if o.i~pos("CLARIFY") == 1 & (o.i~pos("In what order") > 0 | o.i~pos("kept when the program stops") > 0) then points = points + 1
end
call check points == 2, "a list with no order and no 'kept' gives two points to clarify"
f = .stream~new(lp)
f~open("write append")
f~lineout("Clarify 1: 2.")
f~lineout("Clarify 2: 2.")
f~lineout("Yes.")
f~close
address system "rexx" root"/bin/plan42.rex" lp out"/lp2 python3 execute" with output stem o.
got = ""
f = .stream~new(out"/lp2/python3/cats/cat_list.py")
if f~query("exists") \== "" then got = f~charin(1, f~chars)
f~close
call check got~pos("ORDER BY number DESC") > 0 & got~pos('path="cats.db"') > 0, "the replies 'newest first' and 'kept' are in the derived code"

plan = root"/examples/clarify/1_plan.p42"
call run plan, "plan"
call check code == 0 & said("STATUS: CLARIFY") & SysFileExists(dir"/clarify.txt"), "plan: state CLARIFY, clarify.txt written, nothing derived"
call check \SysFileExists(dir"/python3"), "plan: no code"
call run plan, "execute"
call check code == 4 & said("EXECUTE: refused"), "execute with no reply is refused (rc 4)"
call reply plan, "Clarify 1: 2.", "Clarify 2: 2.", "Clarify 3: 1.", "Yes."
call check code == 0 & said("STATUS: READY") & said("always down"), "all points replied and Yes: READY, code derived and tested"
call reply plan, "Clarify 1: 5.", "Clarify 2: the clock.", "Clarify 3: 1.", "Yes."
call check code == 4 & said("there is no choice 5") & said("not a statement in a known shape"), "a reply that is no choice and no statement is not taken"
call reply plan, "Clarify 1: 1.", "Clarify 2: 1.", "Clarify 3: 1."
call check code == 4 & said("STATUS: CONFIRM"), "all points replied, no Yes: CONFIRM, refused"
call reply plan, "Clarify 1: 2.", "Clarify 2: 2.", "Clarify 3: 1.", "Yes.", "Start over.", "Clarify 1: 1."
call check code == 4 & said("STATUS: CLARIFY"), "Start over drops the replies before it"
call reply plan, "Clarify 1: 1.", "Clarify 2: 1.", "Clarify 3: The balance must not go under -5000.", "Yes."
call check code == 0 & said("STATUS: READY"), "a statement as a reply is read into the plan"

/* the thinking reader */
do pair over .array~of("deepseek 37", "second_run 38")
  parse var pair name want
  address system "rexx" root"/bin/thinking.rex" root"/examples/traces/"name"_thinking.txt" out"/"name"_thinking.p42" root"/examples/answers/"name".p42" with output stem o.
  found = .false
  do i = 1 to o.0
    if o.i~pos("ANSWER:" want "of the answer's lines") == 1 then found = .true
  end
  call check found, "thinking of" name":" want "of 38 answer lines found word for word"
end

if fails == 0 then say "PASS plan42_statements:" checks "checks"
else say "FAIL plan42_statements:" fails "of" checks "checks failed"
exit (fails > 0)


/* one call of bin/starter.rex; next is the text of NEXT.md */
starter:
  parse arg essay, name, wanted, says
  address system "rexx" root"/bin/starter.rex" essay out"/"name "python3,oorexx" with output stem o.
  code = rc
  next = ""
  f = .stream~new(out"/"name"/NEXT.md")
  if f~query("exists") \== "" then next = f~charIn(1, f~chars)
  f~close
  call check code == wanted & next~pos(says) > 0 & SysFileExists(out"/"name".tar.gz"), "one call:" name "gives back a package ("code")"
  return

check: procedure expose fails checks
  use arg ok, label
  checks = checks + 1
  if ok then say "ok  " label
  else do
    fails = fails + 1
    say "FAIL" label
  end
  return

has: procedure
  use arg tool
  address system "command -v" tool with output stem o. error stem e.
  return rc == 0

run: procedure expose root out o. code dir
  use arg file, mode
  dir = SysTempFileName(out"/cycle_?????")
  address system "rexx" root"/bin/plan42.rex" file dir "python3,oorexx" mode with output stem o. error stem e.
  code = rc
  return

/* the plan with reply lines added, then execute */
reply: procedure expose root out o. code dir
  file = SysTempFileName(out"/reply_?????")
  s = .stream~new(arg(1))
  lines = s~arrayIn
  s~close
  t = .stream~new(file)
  t~open("write replace")
  t~arrayOut(lines)
  do i = 2 to arg()
    t~lineOut(arg(i))
  end
  t~close
  call run file, "execute"
  return

said: procedure expose o.
  use arg text
  do i = 1 to o.0
    if o.i~pos(text) > 0 then return .true
  end
  return .false

::routine slurp
  use arg path
  f = .stream~new(path)
  if f~query("exists") == "" then return ""
  text = f~charIn(1, f~chars)
  f~close
  return text

::routine writeText
  use strict arg path, text
  call SysFileDelete path
  f = .stream~new(path)
  f~open("write replace")
  f~charOut(text)
  f~close

::requires "../src/Plan42Statements.cls"
