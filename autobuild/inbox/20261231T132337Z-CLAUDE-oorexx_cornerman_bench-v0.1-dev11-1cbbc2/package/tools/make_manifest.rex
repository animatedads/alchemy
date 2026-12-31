/* make_manifest.rex - writes plugin/bench/cornerman.plugin.json from BenchTools and the texts below.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 *   rexx tools/make_manifest.rex PLUGINFOLDER > cornerman.plugin.json     (src and oorexx_crypto on REXX_PATH)
 * One place says what a tool takes: BenchTools.  This adds what a person or an LLM reads.                        */
parse arg folder .
signal on syntax name failed
parse value .BenchSurfaceVersion~of(folder"/BenchSurface.cls") with version
say "{"
say ' "schema": "cornerman.plugin/1",'
say ' "id": "bench",'
say ' "version": "'version'",'
say ' "title": "Bench",'
say ' "summary": "Run C, Objective-C, PL/I or assembly step by step on an emulator: go forward and back, put faults in, and see every variable, register and byte. Nothing is compiled.",'
say ' "credits": {"architect": "Tom Dyer", "coder": "Claude (Opus 5.6); C interpreter ChatGPT; C++ interpreter Muse", "lane": "cornerman-bench"},'
say ' "package": {"files": [{"path": "BenchSurface.cls", "sha256": "'.BenchSurfaceVersion~sha(folder"/BenchSurface.cls")'"}], "main": "BenchSurface.cls"},'
say ' "surface": "BenchSurface",'
say ' "placement": "OWN_MI",'
say ' "requires": {"core": ">=0.1-dev38"},'
say ' "scopes": {"bench.read": "READONLY", "bench.use": "USER"},'
say ' "data": {"stores": [{"name": "sessions", "residency": "ZONED"}]},'
say ' "meters": ["bench.steps"],'
say ' "tools": ['
t=.Texts~new; names=.BenchTools~names
do i=1 to names~items
  call tool names[i]
  if i<names~items then say "  },"
  else say "  }"
end
say " ]"
say "}"
exit 0
failed:
x=condition("O"); .error~say("make_manifest:" x~message "line" x~position)
exit 1
tool:
  use arg name
  l=.BenchTools~lineOf(name); parse var l . effect rest
  say "  {"
  say '   "name": "bench.'name'",'
  say '   "title": "'t~title(name)'",'
  say '   "description": "'t~about(name)'",'
  say '   "inputSchema": {"type": "object", "properties": {'
  need=""; line=""
  parse var rest ";" rest
  do while rest~strip\==""
    parse var rest spec ";" rest
    parse var spec arg type least most default .
    if line\=="" then say line","
    line='     "'arg'": {"type": "'
    if type=="int" & most~length<=15 then line=line'integer", "minimum": 'least', "maximum": 'most
    else if type=="int" then line=line'string", "minLength": 1, "maxLength": 'most~length
    else if t~enum(name,arg)\=="" then line=line'string", "enum": ['t~enum(name,arg)']'
    else line=line'string", "maxLength": 'most
    line=line', "description": "'t~arg(name,arg,default)'"}'
    if default=="*" then need=need', "'arg'"'
  end
  if line\=="" then say line
  say '   }, "required": ['need~substr(3)'], "additionalProperties": false},'
  say '   "method": "TOOL_'name~upper'",'
  if effect=="READ" then say '   "scope": "bench.read",'
  else say '   "scope": "bench.use",'
  say '   "effect": "'effect'",'
  if wordpos(name,t~STRANGE)>0 then say '   "content": "UNTRUSTED",'
  if wordpos(name,"open fault rollback close")>0 then say '   "idempotent": false'
  else say '   "idempotent": true'
  return

::class BenchSurfaceVersion
::method text class
  use strict arg file
  s=.stream~new(file); s~open("read"); x=s~charin(1,s~chars); s~close
  return x
::method of class
  use strict arg file
  parse value self~text(file) with '::method module_version class; return "' v '"'
  return v
::method sha class
  use strict arg file
  return .SHA256~new(self~text(file))~digest~lower

::class Texts
::constant STRANGE "sessions source open run step fault rollback explore state memory changes why compare"
::method init
  expose title about arg enum
  title=.directory~new; about=.directory~new; arg=.directory~new; enum=.directory~new
  title["engines"]="List languages and chips"
  about["engines"]="List what the bench can run: each engine's id, its version, the faults it takes, what why and memory take as a target, and any caution. Call this first."
  title["sessions"]="List my sessions"
  about["sessions"]="List this account's open sessions with their timelines. Runs nothing."
  title["source"]="Read the program"
  about["source"]="The text of a session's program from a line on, its input, and its breakpoints (lines). total is the number of lines."
  title["open"]="Open a program"
  about["open"]="Put a program on the bench and get its state before the first step. It is run by an emulator, never compiled. The answer has the session id that every other tool takes. A program that is refused at once is an answer, not a failure of the bench."
  title["run"]="Run on"
  about["run"]="Run a timeline on from a step, to its end, to a breakpoint, or for count steps. stopped says why it stopped: STEP_LIMIT, BREAKPOINT, RETURNED, EXITED, REFUSED (the program did something undefined; refusal says what and on which line) or LIMIT."
  title["step"]="Step forward or back"
  about["step"]="Move count steps or source lines from a step, forward or back, and get the state there. Going back costs nothing."
  title["breakpoint"]="Set or clear a breakpoint"
  about["breakpoint"]="Stop runs of this session at a source line. The answer lists the lines that are set."
  title["fault"]="Put a fault in"
  about["fault"]="Make a new timeline that is like this one up to a step and has one fault more: a call that fails, a variable or register that changes, a bit that flips, or a stop. The old timeline stays as it is. engines says which kinds an engine takes."
  title["rollback"]="Go back and start a new timeline"
  about["rollback"]="Make a new timeline from a step of this one, without the faults that come after it. Nothing is deleted."
  title["explore"]="Fail every call in turn"
  about["explore"]="Fail each allocation, file call or other call that a timeline makes, one at a time, each in a run of its own, and say how each ends and what is leaked. unnoticed is true when the program gave the same answer although its output or files are not the same. Makes no timeline: give name, number and forkStep of a trial to fault to look into it. If more is true, call again with first set to next."
  title["state"]="See the state"
  about["state"]="Everything at one step: line, variables, heap blocks, files and output for source; registers, flags and the next instruction for a chip. State at step n is what the next step will find."
  title["memory"]="See memory"
  about["memory"]="Bytes at one step, from an address of a chip or from a heap block of a program (heap2)."
  title["changes"]="See what steps did"
  about["changes"]="What each step from first to last wrote: where, the old value, the new one, and by what. At most 200 steps in one answer."
  title["why"]="Ask who wrote this"
  about["why"]="The last write to a variable, register, address or file (file:out.txt) before a step: its step, line, old value and new value. This is the way to walk back from a wrong value to its cause."
  title["compare"]="Compare two timelines"
  about["compare"]="The first step at which two timelines differ, and how each ends."
  title["close"]="Close a session"
  about["close"]="Delete a session with all its timelines. This cannot be undone."
  arg["session"]="From open or sessions, such as s1."
  arg["timeline"]="main, or t1, t2 and so on. main if left out."
  arg["engine"]="An id from engines, such as c or asm-z80."
  arg["source"]="The whole program. For a chip: assembly, or an ELF file written in hexadecimal."
  arg["input"]="Standard input for the program."
  arg["files"]="Files the program can open (C and PL/I), as one text: a line @file NAME, then the text up to the next such line. @hexfile NAME takes hexadecimal. A line that begins with @ is written with @@."
  arg["platform"]="What the program is run as. C and C++: linux, ibmi, aix64 or aix32. PL/I: linux, zos, mvs or ibmi. linux if left out. engines says what each one is."
  arg["libraries"]="Libraries that the program may call, such as openssl. Only what engines lists can be named; a library cannot be brought along."
  arg["title"]="A name for you."
  arg["from"]="The step to start from. 0 is before the first step."
  arg["count"]="How many."
  arg["unit"]="step or line. step if left out."
  arg["line"]="A line number of the source."
  arg["action"]="set or clear. set if left out."
  arg["step"]="A step number: n means that n steps are done."
  arg["kind"]="api_fail, halt or set for source; in PL/I also signal, a condition raised before the next statement, api_fail GET ends the input and api_fail ALLOCATE leaves no storage; in C also short_io, one byte of an fread or fwrite and an error; with a library bad_answer, one changed bit in what it answers; register, flip_bit, memory or halt for a chip."
  arg["name"]="What the fault is put on: a call (malloc, fopen, SHA256), a variable (total.sum), a condition (ZERODIVIDE, ENDFILE(SYSIN)), a register, or an address."
  arg["value"]="A whole number, written as text because it can be too large for a JSON number. For api_fail it is which call: 2 is the second."
  arg["explore.name"]="Only calls of this name. All if left out."
  arg["first"]="Where to begin."
  arg["last"]="Where to end."
  arg["address"]="An address (4198400 or 0x401000), or a heap block (heap2)."
  arg["target"]="A variable (total.sum), a register, a flag or an address."
  arg["one"]="A timeline. main if left out."
  arg["two"]="The other timeline."
  arg["step.count"]="How many steps or lines; below 0 goes back. 1 if left out."
  arg["run.count"]="At most this many steps. 1000 if left out."
  arg["memory.count"]="How many bytes. 64 if left out."
  arg["explore.count"]="At most this many calls. 20 if left out."
  arg["source.first"]="The first line."
  arg["source.count"]="At most this many lines. 400 if left out."
  arg["explore.first"]="The first call to fail, counted from 1."
  enum["step.unit"]='"step", "line"'
  enum["breakpoint.action"]='"set", "clear"'
  enum["fault.kind"]='"api_fail", "short_io", "bad_answer", "signal", "halt", "set", "register", "flip_bit", "memory"'
::method title; expose title; use strict arg n; return self~sure(title[n],n)
::method about; expose about; use strict arg n; return self~sure(about[n],n)
::method arg
  expose arg
  use strict arg tool,n,default
  if arg[tool"."n]\==.nil then return arg[tool"."n]
  return self~sure(arg[n],tool"."n)
::method enum
  expose enum
  use strict arg tool,n
  if enum[tool"."n]==.nil then return ""
  return enum[tool"."n]
::method sure private
  use strict arg v,what
  if v==.nil then raise syntax 88.900 array("no text for" what)
  return v
::requires "BenchService.cls"
::requires "crypto.cls"
