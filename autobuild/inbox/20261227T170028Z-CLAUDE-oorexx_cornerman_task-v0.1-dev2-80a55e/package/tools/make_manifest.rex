/* make_manifest.rex -- writes plugin/task/cornerman.plugin.json from the tools below and the files as they are.
 *   rexx tools/make_manifest.rex > plugin/task/cornerman.plugin.json
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 26 Dec 2026. */
parse source . . me
dir = filespec("location", me)"../plugin/task/"
files = "CmTaskSurface.cls TaskPlan.cls TaskHost.cls TaskJudge.cls"
q = '"'
say '{'
say ' "schema": "cornerman.plugin/1",'
say ' "id": "task",'
say ' "version": "0.1-dev2",'
say ' "title": "Tasks",'
say ' "summary": "A programming job as a plan with tests: you seal it, an agent does the work, and Cornerman runs the tests and says whether it passed.",'
say ' "credits": {"architect": "Tom Dyer", "coder": "Claude (Opus 5.6); engine Task SLAM ChatGPT", "lane": "sleeper-hold"},'
say ' "package": {"main": "CmTaskSurface.cls", "files": ['
do i = 1 to files~words
  f = files~word(i)
  s = .stream~new(dir || f)
  t = s~charIn(1, s~chars)
  s~close
  comma = ","
  if i = files~words then comma = ""
  say '  {"path": "'f'", "sha256": "'.SHA256~new(t)~digest~lower'"}'comma
end
say ' ]},'
say ' "surface": "CmTaskSurface",'
say ' "placement": "CORE_MI",'
say ' "requires": {"core": ">=0.1-dev42", "tools": ["bench.engines", "bench.open", "bench.run", "bench.state", "bench.close"]},'
say ' "scopes": {"task.read": "READONLY", "task.work": "USER"},'
say ' "data": {"stores": [{"name": "tasks", "residency": "ZONED"}, {"name": "record", "residency": "ZONED"}, {"name": "programs", "residency": "ZONED"}, {"name": "results", "residency": "ZONED"}]},'
say ' "meters": ["task.verdicts"],'
say ' "events": ["task.event"],'
say ' "approvals": {"scope": "task.work", "list": "listWaiting", "answer": "takeAnswer"},'
say ' "tools": ['
planText = 'The plan as one JSON object. title: one line. scope: what the work is for. steps, 1 to 10: each has id (such as S1), text (what the program must do), engine (an id from bench.engines, such as c), tests (1 to 10, each with expect, the exact output, and if needed input, what the program reads, and exit, the value of main, 0 if left out), and if needed after (ids of steps that must pass first) and attempts (3 if left out). not_taken: other ways and why not, as branches.choose gives them. Each step is one whole program, or what its drivers call. A test may have driver: source text that calls the program and shows what it did, such as main for a C function, or a CL program that calls an RPG program with parameters. Do not repeat it in the program. For c, cpp and objc it stands behind the program; for asm-ibm-cl, asm-ibm-rpg and asm-ibm-rpgle in front, and there each program begins with its line /* CRTCLPGM: NAME */, /* CRTRPGPGM: NAME */ or /* CRTBNDRPG: NAME */. A step in c or cpp may have platform: linux, ibmi, aix64 or aix32.'
call tool "propose", "Propose a plan with tests", "Turn a programming job into steps with tests, before any program is written. The person reads the plan and its tests on the Cornerman site and says yes or no; no tool can. With task, a new plan for that task in place of its old one. Write tests that would catch a wrong program: edge cases, empty input, large values.", "toolPropose", "WRITE", .false, "plan text 2 65536" planText, "task text? 2 4 An existing task, such as K1, to give it a new plan."
call tool "list", "Your tasks", "The tasks of this account: id, title and how each stands.", "toolList", "READ", .true
call tool "show", "One task", "The sealed plan with every test, how each step stands, the last verdict and what comes next. If an attempt is under way, its attempt and fence.", "toolShow", "READ", .true, "task text 2 4 Such as K1."
call tool "claim", "Take a step", "Begin an attempt at a step of a sealed plan whose earlier steps have passed. The answer has the attempt and the fence that task.submit needs. An attempt lasts 60 minutes, and a step has only a few.", "toolClaim", "WRITE", .false, "task text 2 4 Such as K1.", "step text 1 12 Such as S1."
call tool "submit", "Hand in a program", "Hand in the whole program for an attempt. Cornerman runs every sealed test on its emulator and answers PASSED or FAILED, with the line that differs or the rule of the language that was broken. When the emulator cannot run the program it says so, and the attempt goes on. You do not report results.", "toolSubmit", "WRITE", .false, "task text 2 4 Such as K1.", "step text 1 12 Such as S1.", "attempt text 1 80 From task.claim.", "fence text 1 80 From task.claim.", "program text 1 200000 The whole program."
call tool "check", "Ask for a verdict again", "For a program that was handed in while the bench could not answer: runs its tests now. A verdict that is there is given again.", "toolCheck", "WRITE", .true, "task text 2 4 Such as K1.", "step text 1 12 Such as S1."
say ' ]'
say '}'
exit 0

tool: procedure expose n
  parse source . . .
  use arg name, title, what, method, effect, same
  if \var("N") then n = 0
  n = n + 1
  if n > 1 then say '  ,'
  scope = "task.work"
  if effect == "READ" then scope = "task.read"
  same = word("false true", same + 1)
  say '  {"name": "task.'name'", "title": "'title'", "description": "'what'",'
  say '   "method": "'method'", "scope": "'scope'", "effect": "'effect'", "idempotent": 'same','
  say '   "inputSchema": {"type": "object", "additionalProperties": false, "properties": {'
  must = ""
  do i = 7 to arg()
    parse value arg(i) with field type least most says
    if type == "text" then must = must || ', "'field'"'
    comma = ","
    if i = arg() then comma = ""
    say '     "'field'": {"type": "string", "minLength": 'least', "maxLength": 'most', "description": "'says'"}'comma
  end
  say '    }, "required": ['must~substr(3)']}}'
  return
::requires "crypto.cls"
