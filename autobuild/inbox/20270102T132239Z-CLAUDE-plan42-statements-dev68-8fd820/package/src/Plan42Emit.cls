/* Plan42Emit.cls -- write a Plan42 construction in one language.
 *
 * One class per language.  Each takes the same construction (classes,
 * fields, actions, the checks placed in them, the test plan) and returns
 * files: the code, and a test that proves the stated rules hold in it.
 * A new language is a new class here; the statements do not change.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), plan42-harvest chat,
 * 29 Dec 2026.
 */

::class P42Emitter public
::attribute runs
::attribute notes

::method init
  expose runs notes
  runs = .array~new
  notes = .array~new

/* how to build and run one derived test: the folder and the command */
::method addRun
  expose runs
  use arg where, command
  r = .directory~new
  r~where = where
  r~command = command
  runs~append(r)

/* every field with no starting value, the ones of the thing it was made from first */
::method givenAll
  use arg cls
  out = .array~new
  do f over cls~allFields
    if f~initial == .nil then out~append(f)
  end
  return out

::method thingNamed
  use arg c, name
  do th over c~things
    if th~name == name then return th
  end
  return .nil

/* the action of a thing's class that adds its one value to the field, or .nil */
::method viaAction
  use arg th, field
  k = th~cls
  do while k \== .nil
    do act over k~actions
      if act~composite | act~override == .true then iterate
      if act~effects~items == 1 & act~args~items == 1 then do
        e = act~effects[1]
        if e~field == field & e~dir == "up" then return act
      end
    end
    k = k~parent
  end
  return .nil

::method hasComputed
  use arg cls
  return cls~allComputed~items > 0

::method isBacked
  use arg cls
  do f over cls~allFields
    if f~ofCls \== .nil then return .true
  end
  return .false

/* the classes, outside the class's own line, of the named things its actions
   change and of the things that back it */
::method thingClasses
  use arg c, cls
  mine = .array~new
  k = cls
  do while k \== .nil
    mine~append(k)
    k = k~parent
  end
  found = .array~new
  do f over cls~fields
    if f~ofCls \== .nil then do
      if \mine~hasItem(f~ofCls) & \found~hasItem(f~ofCls) then found~append(f~ofCls)
    end
  end
  do act over cls~actions
    do e over act~effects
      if e~thing == .nil | e~thing == "" then iterate
      th = self~thingNamed(c, e~thing)
      if th == .nil then iterate
      if \mine~hasItem(th~cls) & \found~hasItem(th~cls) then found~append(th~cls)
    end
  end
  return found

/* what a test gives an action: the value, and the day when the action has a date */
::method withDay
  use arg s
  if s~today == .nil then return s~value
  return s~value"," s~today

::method hasFees
  use arg cls
  do act over cls~actions
    if act~fee \== .nil then return .true
  end
  return .false

/* what an effect takes or adds, as the language writes it */
::method operand
  use arg e, me
  if e~isField == .true then return me || self~nm(e~arg)
  return self~nm(e~arg)

/* does an action of the class change another, named thing? */
::method usesThings
  use arg cls
  do act over cls~actions
    do e over act~effects
      if e~thing \== .nil then do
        if e~thing \== "" then return .true
      end
    end
  end
  return .false

/* all that an action takes from, or adds to, a field: one value, or a sum */
::method sumOf
  use arg chk, me
  if chk~terms == .nil then return self~nm(chk~arg)
  out = ""
  sep = ""
  do t over chk~terms
    if t~isField then out = out || sep || me || self~nm(t~name)
    else out = out || sep || self~nm(t~name)
    sep = " + "
  end
  if chk~terms~items > 1 then return "("out")"
  return out

/* the starting values a named thing is made with */
::method thingArgs
  use arg cls, nothing
  args = ""
  sep = ""
  do f over self~givenAll(cls)
    if self~numeric(f~type) then args = args || sep"0"
    else args = args || sep || nothing
    sep = ", "
  end
  return args

/* a check as a condition that is true when the action must be refused */
::method testText
  use arg chk, me, orWord
  select
    when chk~kind == "never" then return self~always
    when chk~kind == "argfield" then return self~nm(chk~arg) ">" me || self~nm(chk~field)
    when chk~kind == "least" then return self~nm(chk~arg) "<=" chk~least
    when chk~kind == "argrange" then return self~nm(chk~arg) "<" chk~low orWord self~nm(chk~arg) ">" chk~high
    when chk~kind == "textlen" then return self~lenTest(chk)
    when chk~kind == "dayorder" then return self~dayTest(chk)
    when chk~kind == "places" then return self~placesTest(self~nm(chk~arg), chk~places)
    when chk~kind == "state" & chk~op == "full" then return self~emptyTest(me || self~nm(chk~field), .true)
    when chk~kind == "state" & chk~op == "bare" then return self~emptyTest(me || self~nm(chk~field), .false)
    when chk~kind == "state" then do
      sign = self~neWord
      if chk~op == "not" then sign = "=="
      if chk~op == "over" then sign = ">"
      if chk~op == "under" then sign = "<"
      return me || self~nm(chk~field) sign chk~value
    end
    when chk~kind == "limit" then do
      if chk~dir == "down" then return me || self~nm(chk~field) "-" self~sumOf(chk, me) "<" chk~limit
      return me || self~nm(chk~field) "+" self~sumOf(chk, me) ">" chk~limit
    end
    otherwise do
      most = me || self~nm(chk~bound)
      if chk~via \== .nil then most = self~farRef(chk~via, chk~far)
      if chk~dir == "under" then return me || self~nm(chk~field) "-" self~sumOf(chk, me) "<" most
      return me || self~nm(chk~field) "+" self~sumOf(chk, me) ">" most
    end
  end

/* dev51: what a refusal says, in quotes.  When there is not enough of something it
   says how much is left: "the stock must be from 0 to 999" helps nobody in a shop. */
::method refusal
  use arg chk, me
  if chk~kind == "limit" & chk~dir == "down" & datatype(chk~limit, "W") then if chk~limit = 0 & datatype(chk~places, "W") then return self~notEnough(chk, me)
  return '"'chk~text'"'

::method notEnough
  use arg chk, me
  return '"'chk~text'"'

/* "is not equal to", in the language */
::method neWord
  return "!="

/* a text that is too short or too long, in the language; a language that
   has no word for it yet lets every text through */
/* dev28: true when the value has more places than the limit gives */
::method placesTest
  use arg name, places
  return "abs(round("name"," places") -" name") > 1e-9"

::method lenTest
  use arg chk
  return "1 == 0"

/* dev58: .true as code when a text is empty, or when it is not */
::method emptyTest
  use arg name, empty
  if empty then return 'str('name').strip() == ""'
  return 'str('name').strip() != ""'

/* dev57: two days in the wrong order; a language without dates in lists lets it through */
::method dayTest
  use arg chk
  return "1 == 0"

/* a condition that is always true, in the language */
::method always
  return "1 == 1"

/* the value a test gives for a field when a thing is made */
::method givenValue
  use arg f, givens, nothing
  if f~ofCls \== .nil then do
    /* the thing that backs this one is made first, from its own given values */
    args = ""
    sep = ""
    do g over self~givenAll(f~ofCls)
      value = 0
      if givens \== .nil then do
        if givens~hasIndex(g~name "of the" f~name) then value = givens[g~name "of the" f~name]
      end
      if \self~numeric(g~type) then value = nothing
      args = args || sep || value
      sep = ", "
    end
    return self~make(f~ofCls, args)
  end
  if \self~numeric(f~type) then do
    if f~minLen \== .nil then do
      if f~isDate == .true then return nothing~changestr("x", "2026-07-01")
      if f~minLen > 1 then return nothing~changestr("x", "x"~copies(f~minLen))
    end
    return nothing
  end
  if givens \== .nil then do
    if givens~hasIndex(f~name) then return givens[f~name]
  end
  return 0

/* .true for every kind of number */
::method numeric
  use arg type
  if type == "text" then return .false
  if type == "any" then return .false
  return .true

::method module_version
  return "0.1-dev68"

::method module_lastChanged
  return "2026-12-30"

/* a name as the language writes it.  A name that is a word of the language
   itself ("return", "class", "end") gets an underscore at its end. */
::method snake
  use arg name
  out = name~translate("_", " ")
  if self~reserved~wordPos(out) > 0 then return out"_"
  return out

/* the name of an action: no column, so the words of SQL are free */
::method verb
  use arg name
  return self~snake(name)

/* the words of the language that a name must not be */
::method reserved
  return ""

/* the name of a class.  dev54: a customer keeps persons, pages and sites; the
   derived code has a Person and a Page of its own, and the language its Set.
   Theirs is then Person_.  Found by the free-coder chat (REQ-00018707). */
::method pascal
  use arg name
  out = self~capitals(name)
  if self~reservedClasses~wordPos(out) > 0 then return out"_"
  return out

::method capitals
  use arg name
  out = ""
  do w over name~translate(" ", "_")~makearray(" ")
    out = out || w~left(1)~upper || w~substr(2)
  end
  return out

::method reservedClasses
  return ""

/* the name of the file of a class: not that of a file the code has or reads itself */
::method module
  use arg name
  out = name~translate("_", " ")
  if self~reservedModules~wordPos(out) > 0 | P42Keywords()~wordPos(out) > 0 then return out"_thing"
  return out

::method reservedModules
  return ""

/* the value that holds the number of a thing: class_number is no word of any language */
::method numberOf
  use arg name
  return name~translate("_", " ")"_number"

::method camel
  use arg name
  p = self~capitals(name)
  out = p~left(1)~lower || p~substr(2)
  if self~reserved~wordPos(out) > 0 then return out"_"
  return out

::method file
  use arg path, lines
  f = .directory~new
  f~path = path
  f~lines = lines
  return f

::method header
  return "Derived from Plan42 statements. Change the statements, not this file."

/* the constructor fields: the ones with no starting value */
::method given
  use arg cls
  out = .array~new
  do f over cls~fields
    if f~initial == .nil then out~append(f)
  end
  return out

/* dev64: a thing that is made with a text that is too short or too long is refused.
   For each limit: the name, what is wrong, and the texts and numbers it is made with */
::method badTexts
  use strict arg c, cls
  out = .array~new
  givens = .nil
  do s over c~tests
    if givens == .nil & s~op == "new" & s~cls == cls then givens = s~givens
  end
  do chk over cls~givenChecks
    if chk~kind \== "textlen" | chk~day == .true then iterate
    tries = .array~of(.array~of(chk~high + 1, "too long"))
    if chk~low > 0 then tries~append(.array~of(chk~low - 1, "too short"))
    do t over tries
      bad = .directory~new
      bad~field = chk~arg
      bad~letters = t[1]
      bad~what = "a" chk~arg "that is" t[2] "is refused"
      bad~givens = givens
      out~append(bad)
    end
  end
  return out

::method sentence
  use arg text
  return text~left(1)~upper || text~substr(2)

/* is this a value that is worked out, and not one that is kept? */
::method isComputed
  use arg cls, name
  do comp over cls~computed
    if comp~name == name then return .true
  end
  return .false

/* the test plan as lines, through the language's own hooks */
::method testLines
  use arg c, cls
  lines = .array~new
  names = .directory~new
  count = 0
  do s over c~tests
    if s~cls \== cls then iterate
    select
      when s~op == "new" then do
        count = count + 1
        names[s~var] = s~var || count
        lines~append(self~tNew(names[s~var], s~cls, s~givens))
      end
      when s~op == "call" then lines~append(self~tCall(names[s~var], s~cls, s~act, self~withDay(s)))
      when s~op == "expect" then lines~append(self~tExpect(names[s~var], s~cls, s~field, s~value))
      when s~op == "refused" then lines~append(self~tRefused(names[s~var], s~cls, s~act, self~withDay(s)))
      when s~op == "both" then lines~append(self~tBoth(names["a"], names["b"], s~cls, s~act, s~value))
      when s~op == "bothRefused" then lines~append(self~tBothRefused(names["a"], names["b"], s~cls, s~act, s~value))
      when s~op == "thingBefore" then lines~append(self~tThingBefore(s~thing, s~field))
      when s~op == "thingDelta" then lines~append(self~tThingDelta(s~thing, s~field, s~value))
      otherwise nop
    end
  end
  return lines


/* ------------------------------------------------------------ Python */
::class P42EmitPython public subclass P42Emitter
::method verb
  use arg name
  out = name~translate("_", " ")
  if (P42Keywords() "self len str abs min max int float")~wordPos(out) > 0 then return out"_"
  return out

::method reservedClasses
  return "Person Page Column Owner Scoped Accounts NotAllowed App Database RuleBroken Outside KnownApi StandIn Whole Read Exception Decimal"

/* the library of Python 3 and the files of the derived code itself */
::method reservedModules
  return "abc accounts antigravity app argparse array ast asyncio atexit base64 bdb binascii bisect builtins" ,
    "bz2 cProfile calendar cmath cmd code codecs codeop collections colorsys compileall concurrent" ,
    "configparser contextlib contextvars copy copyreg csv ctypes curses database dataclasses datetime dbm" ,
    "decimal difflib dis doctest email encodings ensurepip enum errno faulthandler fcntl filecmp fileinput" ,
    "fnmatch fractions ftplib functools gc genericpath getopt getpass gettext glob graphlib grp gzip" ,
    "hashlib heapq hmac html http idlelib imaplib importlib inspect io ipaddress itertools json keyword" ,
    "known_api linecache locale logging look lzma mailbox marshal math mimetypes mmap modulefinder msvcrt" ,
    "multiprocessing mysql netrc nt ntpath nturl2path numbers opcode operator optparse os outside pathlib" ,
    "pdb pickle pickletools pkgutil platform plistlib poplib posix posixpath pprint profile pstats pty pwd" ,
    "py_compile pyclbr pydoc pydoc_data pyexpat queue quopri random re readline reprlib requests resource" ,
    "rlcompleter rule_broken runpy sched scope secrets select selectors shelve shlex shutil signal signin" ,
    "site smtplib socket socketserver sqlite3 sre_compile sre_constants sre_parse ssl stat statistics" ,
    "string stringprep struct subprocess symtable sys sysconfig syslog tabnanny tarfile tempfile termios" ,
    "textwrap this threading time timeit tkinter token tokenize tomllib trace traceback tracemalloc tty" ,
    "turtle turtledemo types typing unicodedata unittest urllib uuid values venv views warnings wave weakref" ,
    "webbrowser winreg winsound wsgiref xml xmlrpc zipapp zipfile zipimport zlib zoneinfo"

/* a value is a name in Python and a column in SQL */
::method reserved
  return P42PythonWords()

::method language
  return "python3"

::method always
  return "True"

::method lenTest
  use arg chk
  n = self~snake(chk~arg)
  if chk~day == .true & chk~mayEmpty == .true then return n "and not _is_day("n")"
  if chk~day == .true then return "not _is_day("n")"
  return "len("n") <" chk~low "or len("n") >" chk~high

::method dayTest
  use arg chk
  sign = "<"
  if chk~side == "after" then sign = ">"
  if arg(2, "E") then me = arg(2)
  else me = ""
  guard = ""
  do name over chk~mayBlank
    guard = guard || me || self~snake(name) "and "
  end
  return guard || me || self~snake(chk~arg) sign me || self~snake(chk~other)

::method farRef
  use arg via, far
  return "self."self~snake(via)"."self~snake(far)

::method make
  use arg cls, args
  return self~pascal(cls~name)"("args")"

::method emit
  use arg c
  out = .array~new
  wrote = .directory~new
  do cls over c~classes
    pkg = cls~package
    dir = ""
    if pkg \== "" then dir = pkg"/"
    L = .array~new
    L~append('"""Package' pkg': class' self~pascal(cls~name)'.')
    L~append("")
    L~append(self~header)
    L~append('"""')
    /* one refusal class for the package, in a file of its own */
    days = .false
    do chk over cls~givenChecks
      if chk~day == .true then days = .true
    end
    now = .false
    do f over cls~fields
      if f~initial == "today" then now = .true
    end
    sets = .false
    do act over cls~actions
      if act~days \== .nil then do d over act~days
        sets = .true
        if d~word == "today" then now = .true
      end
    end
    if now & days then L~append("from rule_broken import RuleBroken, _day_now, _is_day")
    else if now then L~append("from rule_broken import RuleBroken, _day_now")
    else if days then L~append("from rule_broken import RuleBroken, _is_day")
    else L~append("from rule_broken import RuleBroken")
    if \wrote~hasIndex(dir) then do
      wrote[dir] = .true
      B = .array~new
      B~append('"""The refusal of the package' pkg'.' self~header'"""')
      B~append("")
      B~append("")
      B~append("class RuleBroken(Exception):")
      B~append('    """An action would break a rule of the statements."""')
      if c~dates~items > 0 then do line over .array~of("", "", "def _is_day(value):", '    """True for a day that there is, written as 2027-01-31."""', "    try:", "        return datetime.date.fromisoformat(value).isoformat() == value and '1000' <= value < '9000'", "    except ValueError:", "        return False")
        B~append(line)
      end
      if c~usesDays then do line over .array~of("", "", "def _day_now():", '    """Today, written as 2027-01-31."""', "    return datetime.date.today().isoformat()")
        B~append(line)
      end
      if c~dates~items > 0 then do
        at = 1
        do i = 1 to B~items
          if B[i]~abbrev("class ") & at == 1 then at = i
        end
        B~insert("", at - 1)
        B~insert("", at - 1)
        B~insert("import datetime", at - 1)
      end
      out~append(self~file(dir"rule_broken.py", B))
    end
    do other over self~thingClasses(c, cls)
      L~append("from" self~module(other~name) "import *")
    end
    head = "class" self~pascal(cls~name)":"
    if cls~base \== "" then do
      L~append("from" self~module(cls~base) "import *")
      head = "class" self~pascal(cls~name)"("self~pascal(cls~base)"):"
    end
    L~append("")
    L~append("")
    L~append(head)
    if sets then do
      L~append('    _today = ""    # a list puts the day of its clock here')
      L~append("")
    end
    params = ""
    do f over self~givenAll(cls)
      params = params", "self~snake(f~name)
    end
    L~append("    def __init__(self"params"):")
    if cls~base \== "" then do
      up = ""
      sep = ""
      do f over self~givenAll(cls~parent)
        up = up || sep || self~snake(f~name)
        sep = ", "
      end
      L~append("        super().__init__("up")")
    end
    do chk over cls~givenChecks
      if chk~kind == "textlen" then L~append("        "self~snake(chk~arg) "= str("self~snake(chk~arg)").strip()")
    end
    do chk over cls~givenChecks
      L~append("        if" self~test(chk, "")":")
      L~append('            raise RuleBroken("'chk~text'")')
    end
    do f over cls~fields
      if f~ofCls \== .nil then do
        L~append("        if not isinstance("self~snake(f~name)"," self~pascal(f~ofCls~name)"):")
        L~append('            raise RuleBroken("a' cls~name 'is backed by a' f~ofCls~name'")')
      end
      if f~initial == .nil then L~append("        self."self~snake(f~name) "=" self~snake(f~name))
      else if f~initial == "empty" then L~append("        self."self~snake(f~name) '= ""')
      else if f~initial == "today" then L~append("        self."self~snake(f~name) "= _day_now()")
      else L~append("        self."self~snake(f~name) "=" f~initial)
    end
    /* dev18: what changes by itself, also in a thing that was just made */
    do line over self~settleLines(cls, "        ")
      L~append(line)
    end
    do act over cls~actions
      if act~composite then iterate
      params = ""
      do a over act~args
        params = params", "self~snake(a~name)
      end
      if act~cond \== .nil then do
        if act~cond~given == .true then params = params", today"
        else params = params", today=None"
      end
      L~append("")
      L~append("    def" self~verb(act~name)"(self"params"):")
      if act~cond \== .nil then do
        if act~cond~given \== .true then do
          L~append("        if today is None:")
          L~append("            import datetime")
          L~append('            today = int(datetime.date.today().strftime("%Y%m%d"))')
        end
        L~append("        due = self."self~snake(act~cond~operand) "if today < self."self~snake(act~cond~date) "else 0")
      end
      if act~fee \== .nil then do
        fee = act~fee
        unit = "1"
        if fee~places > 0 then unit = "0."copies("0", fee~places - 1)"1"
        rounding = "ROUND_HALF_UP"
        if fee~round == "down" then rounding = "ROUND_DOWN"
        L~append("        from decimal import Decimal," rounding)
        L~append("        value = Decimal(str("self~snake(fee~arg)"))")
        word = "if"
        do i = fee~bands~items to 1 by -1
          band = fee~bands[i]
          if i == 1 & fee~bands~items > 1 then L~append("        else:")
          else if fee~bands~items > 1 then do
            L~append("        "word "value >=" band~from":")
            word = "elif"
          end
          pad = "    "
          if fee~bands~items == 1 then pad = ""
          L~append("        "pad'fee = Decimal("'band~fixed'") + value * Decimal("'band~rate'")')
        end
        L~append('        fee = float(fee.quantize(Decimal("'unit'"), rounding='rounding'))')
      end
      do chk over act~checks
        L~append("        if" self~test(chk, "self.")":")
        L~append('            raise RuleBroken('self~refusal(chk, "self.")')')
      end
      /* another thing first: if it refuses, nothing here has changed */
      do e over act~effects
        if e~thing == .nil | e~thing == "" then iterate
        th = self~thingNamed(c, e~thing)
        if th == .nil then iterate
        via = self~viaAction(th, e~field)
        pad = ""
        if e~cond == .true then do
          L~append("        if due > 0:")
          pad = "    "
        end
        if via \== .nil then L~append("        "pad || self~snake(th~name)"."self~snake(via~name)"("self~operand(e, "self.")")")
        else L~append("        "pad || self~snake(th~name)"."self~snake(e~field) "+=" self~operand(e, "self."))
      end
      do e over act~effects
        if e~thing \== .nil & e~thing \== "" then iterate
        if e~dir == "set" then do
          L~append("        self."self~snake(e~field) "=" e~value "  #" e~word)
          iterate
        end
        sign = "+"
        if e~dir == "down" then sign = "-"
        L~append("        self."self~snake(e~field) "= self."self~snake(e~field) sign self~operand(e, "self."))
      end
      do d over act~days
        value = '""'
        if d~word == "today" then value = "self._today or _day_now()"
        L~append("        self."self~snake(d~field) "=" value)
      end
      if act~days~items > 0 & cls~dayOrders \== .nil then L~append("        self._days_in_order()")
      if cls~autos~items > 0 then L~append("        self._settle()")
      else if act~effects~items == 0 & act~days~items == 0 then L~append("        pass")
    end
    sets = .false
    do act over cls~actions
      if act~days \== .nil then if act~days~items > 0 then sets = .true
    end
    if cls~dayOrders \== .nil then if sets | cls~dayOrderUntyped == .true then do
      L~append("")
      L~append("    def _days_in_order(self):")
      do chk over cls~dayOrders
        L~append("        if" self~dayTest(chk, "self.")":")
        L~append('            raise RuleBroken("'chk~text'")')
      end
    end
    if cls~autos~items > 0 then do
      L~append("")
      L~append("    def _settle(self):")
      L~append('        """What changes by itself: after each action, and when a list changes a value."""')
      do line over self~settleLines(cls, "        ")
        L~append(line)
      end
    end
    do act over cls~actions
      if \act~composite then iterate
      params = "first, second"
      args = ""
      sep = ""
      do a over act~args
        params = params", "self~snake(a~name)
        args = args || sep || self~snake(a~name)
        sep = ", "
      end
      L~append("")
      L~append("")
      L~append("def" self~verb(act~name)"("params"):")
      do chk over act~checks
        L~append("    if" self~test(chk, "")":")
        L~append('        raise RuleBroken("'chk~text'")')
      end
      do st over act~steps
        L~append("    "st~who"."self~snake(st~name)"("args")")
      end
      if act~steps~items == 0 then L~append("    pass")
    end
    /* the values worked out from other values: read like any value */
    do comp over cls~computed
      unit = "1"
      if comp~places > 0 then unit = "0."copies("0", comp~places - 1)"1"
      rounding = "ROUND_HALF_UP"
      if comp~round == "down" then rounding = "ROUND_DOWN"
      L~append("")
      L~append("    @property")
      L~append("    def" self~snake(comp~name)"(self):")
      L~append('        """'comp~text'"""')
      L~append("        from decimal import Decimal," rounding)
      do part over comp~parts
        if part~kind == "number" then one = 'Decimal("'part~value'")'
        else if part~via \== "" then one = "Decimal(str(self."self~snake(part~via)"."self~snake(part~name)"))"
        else one = "Decimal(str(self."self~snake(part~name)"))"
        if part~percent \== "" then one = "("one '* Decimal("'part~percent'") / Decimal("100"))'
        select
          when part~op == "" then L~append("        value =" one)
          when part~op == "plus" then L~append("        value = value +" one)
          when part~op == "minus" then L~append("        value = value -" one)
          when part~op == "times" then L~append("        value = value *" one)
          otherwise L~append("        value = value /" one)
        end
      end
      L~append('        return float(value.quantize(Decimal("'unit'"), rounding='rounding'))')
    end
    /* the named things of this class: one of each */
    do th over c~things
      if th~cls == cls then do
        L~append("")
        L~append("")
        L~append(self~snake(th~name) "=" self~pascal(cls~name)"("self~thingArgs(cls, "None")")")
      end
    end
    out~append(self~file(dir || self~module(cls~name)".py", L))

    if self~testLines(c, cls)~items > 0 then do
    T = .array~new
    T~append('"""Test of' self~pascal(cls~name)':' self~header'"""')
    T~append("from" self~module(cls~name) "import *")
    T~append("")
    T~append("checks = 0")
    T~append("")
    T~append("")
    T~append("def check(ok, what):")
    T~append("    global checks")
    T~append("    if not ok:")
    T~append('        raise SystemExit("FAIL " + what)')
    T~append("    checks += 1")
    T~append("")
    T~append("")
    T~append("def refused(action, *args):")
    T~append("    try:")
    T~append("        action(*args)")
    T~append("    except RuleBroken:")
    T~append("        return True")
    T~append("    return False")
    T~append("")
    T~append("")
    do line over self~testLines(c, cls)
      T~append(line)
    end
    T~append('print("PASS python3:", checks, "checks")')
    out~append(self~file(dir"test_"self~module(cls~name)".py", T))
    self~addRun(dir, "python3 test_"self~module(cls~name)".py")
    end
  end
  self~values(c, out)
  .P42ListPython~new~emit(c, self, out)
  return out

/* dev18: the lines of what changes by itself */
::method settleLines
  use arg cls, pad
  lines = .array~new
  if cls~autos~items == 0 then return lines
  lines~append(pad"# what changes by itself")
  if cls~autos~items > 1 then do
    lines~append(pad"for turn in range("cls~autos~items"):")
    pad = pad"    "
  end
  do a over cls~autos
    sign = "=="
    if a~op == "over" then sign = ">"
    if a~op == "under" then sign = "<"
    lines~append(pad"if self."self~snake(a~field) sign a~value":  #" a~text)
    lines~append(pad"    self."self~snake(a~target) "=" a~tvalue "  #" a~tword)
  end
  return lines

::method tThingBefore
  use arg thing, field
  return "before =" self~snake(thing)"."self~snake(field)

::method tThingDelta
  use arg thing, field, value
  return "check(abs("self~snake(thing)"."self~snake(field) "- before - ("value")) < 0.005" || ', "'field "of" thing "went up by" value'")'

::method test
  use arg chk, me
  return self~testText(chk, me, "or")

::method nm
  use arg name
  return self~snake(name)

::method tNew
  use arg var, cls, givens = .nil
  args = ""
  sep = ""
  do f over self~givenAll(cls)
    args = args || sep || self~givenValue(f, givens, '"x"')
    sep = ", "
  end
  return var "=" self~pascal(cls~name)"("args")"

::method tCall
  use arg var, cls, act, value
  if act~args~items == 0 then return var"."self~verb(act~name)"()"
  return var"."self~verb(act~name)"("value")"

::method tExpect
  use arg var, cls, field, value
  return "check(abs("var"."self~snake(field) "- ("value")) < 0.005" || ', "'field "is" value'")'

::method tRefused
  use arg var, cls, act, value
  if act~args~items == 0 then return "check(refused("var"."self~verb(act~name)'), "'act~phrase "is refused" || '")'
  return "check(refused("var"."self~verb(act~name)"," value'), "'act~phrase value "is refused" || '")'

::method tBoth
  use arg a, b, cls, act, value
  return self~verb(act~name)"("a"," b"," value")"

::method tBothRefused
  use arg a, b, cls, act, value
  return "check(refused("self~verb(act~name)"," a"," b"," value'), "'act~phrase value "is refused" || '")'


/* limited values: reading typed text, and showing */
::method values
  use arg c, out
  if c~values~items == 0 then return
  dir = ""
  if c~valuesPackage \== "" then dir = c~valuesPackage"/"
  L = .array~new
  T = .array~new
  L~append('"""Limited values: read typed text, show a value.')
  L~append("")
  L~append(self~header)
  L~append('"""')
  L~append("import re")
  T~append('"""Test of the limited values:' self~header'"""')
  T~append("from values import *")
  T~append("")
  T~append("checks = 0")
  T~append("")
  T~append("")
  T~append("def check(ok, what):")
  T~append("    global checks")
  T~append("    if not ok:")
  T~append('        raise SystemExit("FAIL " + what)')
  T~append("    checks += 1")
  T~append("")
  T~append("")
  T~append("def refused(read, text):")
  T~append("    try:")
  T~append("        read(text)")
  T~append("    except ValueError:")
  T~append("        return True")
  T~append("    return False")
  T~append("")
  T~append("")
  do v over c~values
    n = self~snake(v~name)
    pattern = "-?[0-9]+"
    if v~places > 0 then pattern = pattern"(\.[0-9]{0,"v~places"})?"
    convert = "float"
    if v~whole then convert = "int"
    L~append("")
    L~append("")
    L~append("def read_"n"(text):")
    L~append('    """Text a person typed -> the' v~name', or ValueError."""')
    L~append("    text = text.strip()")
    L~append('    if not re.fullmatch(r"'pattern'", text):')
    L~append('        raise ValueError("the' v~name 'must be a number with at most' v~places 'decimal places")')
    L~append("    value =" convert"(text)")
    L~append("    if value <" v~low "or value >" v~high":")
    L~append('        raise ValueError("'v~text'")')
    L~append("    return value")
    L~append("")
    L~append("")
    L~append("def show_"n"(value):")
    L~append('    """The' v~name 'as text:' v~width 'wide,' v~places 'decimal places."""')
    L~append('    return format(value, ".'v~places'f").rjust('v~width')')
    do k over v~cases
      select
        when k~op == "read" then T~append("check(read_"n'("'k~given'") ==' k~wanted', "read' k~given'")')
        when k~op == "refuse" then T~append("check(refused(read_"n', "'k~given'"), "'k~given 'is refused")')
        otherwise T~append("check(show_"n"("k~given') == "'k~wanted'", "show' k~given'")')
      end
    end
  end
  T~append('print("PASS python3 values:", checks, "checks")')
  out~append(self~file(dir"values.py", L))
  out~append(self~file(dir"test_values.py", T))
  self~addRun(dir, "python3 test_values.py")

/* -------------------------------------------------------------- Java */

::method notEnough
  use arg chk, me
  shown = "str("me || self~nm(chk~field)")"
  if chk~places > 0 then shown = "format("me || self~nm(chk~field)", '."chk~places"f')"
  return '"not enough' chk~field': " + 'shown' + " left"'

::class P42EmitJava public subclass P42Emitter

::method reserved
  return "abstract assert boolean break byte case catch char class const continue default do double else enum extends final finally float for goto if implements import instanceof int interface long native new package private protected public return short static strictfp super switch synchronized this throw throws transient try void volatile while"

::method reservedClasses
  return "Path Files List ArrayList TreeMap Locale Holder String Object Integer Double Long Boolean Math System Runnable BigDecimal StandardCharsets StandardCopyOption IOException Values Override Void Thread Number Record Character Byte Short Float Iterable Comparable Process Class Enum Error Exception Module Package StringBuilder"

::method language
  return "java"

/* letters, and not the halves that Java keeps some of them in */
::method lenTest
  use arg chk
  n = self~camel(chk~arg)
  /* dev67: a day that there is, in the years 1000 to 8999 */
  if chk~day == .true & chk~mayEmpty == .true then return "!"n".isEmpty() && !p42IsDay("n")"
  if chk~day == .true then return "!p42IsDay("n")"
  return n".codePointCount(0," n".length()) <" chk~low "||" n".codePointCount(0," n".length()) >" chk~high

/* dev67: days are texts such as 2027-01-31, so they sort as days sort */
::method dayTest
  use arg chk, me = ""
  sign = "<"
  if chk~side == "after" then sign = ">"
  guard = ""
  do name over chk~mayBlank
    guard = guard || "!"me || self~camel(name)".isEmpty() && "
  end
  return guard || me || self~camel(chk~arg)".compareTo("me || self~camel(chk~other)")" sign "0"

::method emptyTest
  use arg name, empty
  if empty then return name".strip().isEmpty()"
  return "!"name".strip().isEmpty()"

::method setsDays
  use strict arg cls
  do act over cls~actions
    if act~days \== .nil then if act~days~items > 0 then return .true
  end
  return .false

/* what a class with days has beside its actions */
::method dayMethods
  use strict arg cls
  L = .array~new
  typed = .false
  do chk over cls~givenChecks
    if chk~day == .true then typed = .true
  end
  if typed then L~appendAll(.array~of("", "    /** A day that there is, written as 2027-01-31, in the years 1000 to 8999. */", "    private static boolean p42IsDay(String text) {", '        if (!text.matches("[1-8][0-9]{3}-[0-9]{2}-[0-9]{2}")) {', "            return false;", "        }", "        try {", "            java.time.LocalDate.parse(text);", "            return true;", "        } catch (java.time.DateTimeException wrong) {", "            return false;", "        }", "    }"))
  sets = self~setsDays(cls)
  if sets then L~appendAll(.array~of("", '    private String p42Day = "";          // a list puts the day of its clock here', "", "    private String p42Today() {", "        return p42Day.isEmpty() ? java.time.LocalDate.now().toString() : p42Day;", "    }", "", "    void p42Clock(String day) {", "        p42Day = day;", "    }"))
  if cls~dayOrders \== .nil then if sets | cls~dayOrderUntyped == .true then do
    L~append("")
    L~append("    void p42Order() {")
    do chk over cls~dayOrders
      L~append("        if ("self~dayTest(chk, "this.")") {")
      L~append('            throw new IllegalStateException("'chk~text'");')
      L~append("        }")
    end
    L~append("    }")
  end
  return L

/* what a field holds before anybody gives it something */
::method startOf
  use strict arg f
  if f~type \== "text" then return f~initial
  if f~initial == "today" then return "java.time.LocalDate.now().toString()"
  if f~initial == "empty" then return '""'
  return f~initial

::method jtype
  use arg type
  if type == "whole" | type == "int64" then return "long"
  if type == "int32" then return "int"
  if type == "double" then return "double"
  if type == "text" then return "String"
  return "Object"

::method emit
  use arg c
  out = .array~new
  lister = .P42ListJava~new
  do cls over c~classes
    if cls~base \== "" then do
      self~notes~append("'"cls~name"' is a kind of '"cls~base"': kinds are not derived in this language yet.")
      iterate
    end
    if self~usesThings(cls) | self~hasFees(cls) | self~isBacked(cls) then do
      self~notes~append("'"cls~name"' has a fee, changes a named thing or is backed by another thing: that is not derived in this language yet, so the class is left out.")
      iterate
    end
    pkg = cls~package
    dir = ""
    if pkg \== "" then dir = pkg"/"
    name = self~pascal(cls~name)
    L = .array~new
    L~append("//" self~header)
    if pkg \== "" then L~append("package" pkg";")
    L~append("")
    L~append("public class" name "{")
    do f over cls~fields
      if f~initial == .nil then L~append("    private" self~jtype(f~type) self~camel(f~name)";")
      else L~append("    private" self~jtype(f~type) self~camel(f~name) "=" self~startOf(f)";")
    end
    params = ""
    sep = ""
    do f over self~given(cls)
      params = params || sep || self~jtype(f~type) self~camel(f~name)
      sep = ", "
    end
    L~append("")
    L~append("    public" name"("params") {")
    do chk over cls~givenChecks
      if chk~kind == "textlen" then L~append("        "self~camel(chk~arg) "=" self~camel(chk~arg) '== null ? "" :' self~camel(chk~arg)".strip();")
    end
    do chk over cls~givenChecks
      L~append("        if ("self~test(chk, "")") {")
      L~append('            throw new IllegalStateException("'chk~text'");')
      L~append("        }")
    end
    do f over self~given(cls)
      L~append("        this."self~camel(f~name) "=" self~camel(f~name)";")
    end
    L~append("    }")
    do f over cls~fields
      L~append("")
      L~append("    public" self~jtype(f~type) "get"self~pascal(f~name)"() {")
      L~append("        return this."self~camel(f~name)";")
      L~append("    }")
    end
    /* dev64: the values that are worked out from others, in exact decimals */
    do comp over cls~computed
      L~append("")
      L~append("    /** "self~sentence(comp~text)". */")
      L~append("    public double get"self~pascal(comp~name)"() {")
      L~append("        java.math.MathContext digits = new java.math.MathContext(28);")
      do part over comp~parts
        if part~kind == "number" then one = 'new java.math.BigDecimal("'part~value'")'
        else if self~isComputed(cls, part~name) then one = "java.math.BigDecimal.valueOf(get"self~pascal(part~name)"())"
        else one = "java.math.BigDecimal.valueOf(this."self~camel(part~name)")"
        if part~percent \== "" then one = one'.multiply(new java.math.BigDecimal("'part~percent'")).movePointLeft(2)'
        select
          when part~op == "" then L~append("        java.math.BigDecimal value =" one";")
          when part~op == "plus" then L~append("        value = value.add("one", digits);")
          when part~op == "minus" then L~append("        value = value.subtract("one", digits);")
          when part~op == "times" then L~append("        value = value.multiply("one", digits);")
          otherwise L~append("        value = value.divide("one", digits);")
        end
      end
      way = "HALF_UP"
      if comp~round == "down" then way = "DOWN"
      L~append("        return value.setScale("comp~places", java.math.RoundingMode."way").doubleValue();")
      L~append("    }")
    end
    do act over cls~actions
      params = ""
      args = ""
      sep = ""
      do a over act~args
        params = params || sep || self~jtype(a~type) self~camel(a~name)
        args = args || sep || self~camel(a~name)
        sep = ", "
      end
      L~append("")
      if act~composite then do
        both = name "first," name "second"
        if params \== "" then both = both"," params
        L~append("    public static void" self~camel(act~name)"("both") {")
        me = ""
      end
      else do
        L~append("    public void" self~camel(act~name)"("params") {")
        me = "this."
      end
      do chk over act~checks
        L~append("        if ("self~test(chk, me)") {")
        L~append('            throw new IllegalStateException("'chk~text'");')
        L~append("        }")
      end
      do e over act~effects
        if e~dir == "set" then do
          L~append("        this."self~camel(e~field) "=" e~value";   //" e~word)
          iterate
        end
        sign = "+"
        if e~dir == "down" then sign = "-"
        L~append("        this."self~camel(e~field) "= this."self~camel(e~field) sign self~camel(e~arg)";")
      end
      if act~days \== .nil then do
        do d over act~days
          value = '""'
          if d~word == "today" then value = "p42Today()"
          L~append("        this."self~camel(d~field) "=" value";")
        end
        if act~days~items > 0 & cls~dayOrders \== .nil then L~append("        p42Order();")
      end
      do st over act~steps
        L~append("        "st~who"."self~camel(st~name)"("args");")
      end
      L~append("    }")
    end
    L~appendAll(self~dayMethods(cls))
    kept = lister~readyFor(c, self, cls)
    if kept \== .nil then L~appendAll(lister~classLines(self, kept))
    L~append("}")
    out~append(self~file(dir || name".java", L))

    if self~testLines(c, cls)~items > 0 then do
    T = .array~new
    T~append("//" self~header)
    if pkg \== "" then T~append("package" pkg";")
    T~append("")
    T~append("public class" name"Test {")
    T~append("    static int checks = 0;")
    T~append("")
    T~append("    static void check(boolean ok, String what) {")
    T~append("        if (!ok) {")
    T~append('            System.out.println("FAIL " + what);')
    T~append("            System.exit(1);")
    T~append("        }")
    T~append("        checks++;")
    T~append("    }")
    T~append("")
    T~append("    static boolean refused(Runnable action) {")
    T~append("        try {")
    T~append("            action.run();")
    T~append("        } catch (IllegalStateException e) {")
    T~append("            return true;")
    T~append("        }")
    T~append("        return false;")
    T~append("    }")
    T~append("")
    T~append("    public static void main(String[] args) {")
    do line over self~testLines(c, cls)
      T~append("        "line)
    end
    do bad over self~badTexts(c, cls)
      args = ""
      do f over self~given(cls)
        value = self~givenValue(f, bad~givens, '"x"')
        if f~name == bad~field then value = '"x".repeat('bad~letters')'
        args = args"," value
      end
      T~append("        check(refused(() -> new" self~pascal(cls~name)"("args~substr(3)")), """bad~what""");")
    end
    T~append('        System.out.println("PASS java: " + checks + " checks");')
    T~append("    }")
    T~append("}")
    out~append(self~file(dir || name"Test.java", T))
    main = name"Test"
    if pkg \== "" then main = pkg"."name"Test"
    self~addRun("", "javac" dir || "*.java 2>/dev/null && java -cp ." main "2>/dev/null")
    end
  end
  self~values(c, out)
  lister~emit(c, self, out)
  return out

::method test
  use arg chk, me
  return self~testText(chk, me, "||")

::method placesTest
  use arg name, places
  scaled = name "*" (10 ** places)".0"
  return "Math.abs(Math.rint("scaled") -" scaled") > 1e-6"

::method nm
  use arg name
  return self~camel(name)

::method tNew
  use arg var, cls, givens = .nil
  args = ""
  sep = ""
  do f over self~given(cls)
    args = args || sep || self~givenValue(f, givens, '"x"')
    sep = ", "
  end
  return self~pascal(cls~name) var "= new" self~pascal(cls~name)"("args");"

::method tCall
  use arg var, cls, act, value
  if act~args~items == 0 then return var"."self~camel(act~name)"();"
  return var"."self~camel(act~name)"("value");"

::method tExpect
  use arg var, cls, field, value
  if self~isComputed(cls, field) then return "check(Math.abs("var".get"self~pascal(field)"() - ("value")) < 0.0005" || ', "'field "is" value'");'
  return "check("var".get"self~pascal(field)"() ==" value', "'field "is" value'");'

::method tRefused
  use arg var, cls, act, value
  if act~args~items == 0 then return "check(refused(() ->" var"."self~camel(act~name)'()), "'act~phrase "is refused" || '");'
  return "check(refused(() ->" var"."self~camel(act~name)"("value')), "'act~phrase value "is refused" || '");'

::method tBoth
  use arg a, b, cls, act, value
  return self~pascal(cls~name)"."self~camel(act~name)"("a"," b"," value");"

::method tBothRefused
  use arg a, b, cls, act, value
  return "check(refused(() ->" self~pascal(cls~name)"."self~camel(act~name)"("a"," b"," value')), "'act~phrase value "is refused" || '");'


/* limited values: reading typed text, and showing */
::method values
  use arg c, out
  if c~values~items == 0 then return
  pkg = c~valuesPackage
  dir = ""
  if pkg \== "" then dir = pkg"/"
  L = .array~new
  T = .array~new
  L~append("//" self~header)
  T~append("//" self~header)
  if pkg \== "" then do
    L~append("package" pkg";")
    T~append("package" pkg";")
  end
  L~append("")
  L~append("public final class Values {")
  T~append("")
  T~append("public class ValuesTest {")
  T~append("    static int checks = 0;")
  T~append("")
  T~append("    static void check(boolean ok, String what) {")
  T~append("        if (!ok) {")
  T~append('            System.out.println("FAIL " + what);')
  T~append("            System.exit(1);")
  T~append("        }")
  T~append("        checks++;")
  T~append("    }")
  T~append("")
  T~append("    static boolean refused(Runnable read) {")
  T~append("        try {")
  T~append("            read.run();")
  T~append("        } catch (IllegalArgumentException e) {")
  T~append("            return true;")
  T~append("        }")
  T~append("        return false;")
  T~append("    }")
  T~append("")
  T~append("    public static void main(String[] args) {")
  do v over c~values
    n = self~pascal(v~name)
    pattern = "-?[0-9]+"
    if v~places > 0 then pattern = pattern"(\\.[0-9]{0,"v~places"})?"
    type = "double"
    convert = "Double.parseDouble"
    shape = "%"v~width"."v~places"f"
    if v~whole then do
      type = "long"
      convert = "Long.parseLong"
      shape = "%"v~width"d"
    end
    L~append("    /** Text a person typed -> the" v~name", or IllegalArgumentException. */")
    L~append("    public static" type "read"n"(String text) {")
    L~append("        text = text.trim();")
    L~append('        if (!text.matches("'pattern'")) {')
    L~append('            throw new IllegalArgumentException("the' v~name 'must be a number with at most' v~places 'decimal places");')
    L~append("        }")
    L~append("        "type "value =" convert"(text);")
    L~append("        if (value <" v~low "|| value >" v~high") {")
    L~append('            throw new IllegalArgumentException("'v~text'");')
    L~append("        }")
    L~append("        return value;")
    L~append("    }")
    L~append("")
    L~append("    /** The" v~name "as text:" v~width "wide," v~places "decimal places. */")
    L~append("    public static String show"n"("type "value) {")
    L~append('        return String.format(java.util.Locale.ROOT, "'shape'", value);')
    L~append("    }")
    L~append("")
    do k over v~cases
      select
        when k~op == "read" then T~append("        check(Values.read"n'("'k~given'") ==' k~wanted', "read' k~given'");')
        when k~op == "refuse" then T~append("        check(refused(() -> Values.read"n'("'k~given'")), "'k~given 'is refused");')
        otherwise T~append("        check(Values.show"n"("k~given').equals("'k~wanted'"), "show' k~given'");')
      end
    end
  end
  L~append("}")
  T~append('        System.out.println("PASS java values: " + checks + " checks");')
  T~append("    }")
  T~append("}")
  out~append(self~file(dir"Values.java", L))
  out~append(self~file(dir"ValuesTest.java", T))
  main = "ValuesTest"
  if pkg \== "" then main = pkg".ValuesTest"
  self~addRun("", "javac" dir || "*.java 2>/dev/null && java -cp ." main "2>/dev/null")

/* ----------------------------------------------------------------- C */
::class P42EmitC public subclass P42Emitter

::method reserved
  return "auto break case char const continue default do double else enum extern float for goto if inline int long register restrict return short signed sizeof static struct switch typedef union unsigned void volatile while"

::method language
  return "c"

::method lenTest
  use arg chk
  n = self~snake(chk~arg)
  return "letters("n") <" chk~low "|| letters("n") >" chk~high

::method ctype
  use arg type
  if type == "whole" then return "long"
  if type == "int64" then return "int64_t"
  if type == "int32" then return "int32_t"
  if type == "double" then return "double"
  if type == "text" then return "const char *"
  return "const void *"

::method decl
  use arg type, name
  t = self~ctype(type)
  if t~right(1) == "*" then return t || name
  return t name

::method prefix
  use arg cls
  if cls~package == "" then return self~snake(cls~name)
  return cls~package"_"self~snake(cls~name)

::method emit
  use arg c
  out = .array~new
  do cls over c~classes
    if cls~base \== "" then do
      self~notes~append("'"cls~name"' is a kind of '"cls~base"': kinds are not derived in this language yet.")
      iterate
    end
    if self~usesThings(cls) | self~hasFees(cls) | self~isBacked(cls) then do
      self~notes~append("'"cls~name"' has a fee, changes a named thing or is backed by another thing: that is not derived in this language yet, so the class is left out.")
      iterate
    end
    pkg = cls~package
    dir = ""
    if pkg \== "" then dir = pkg"/"
    p = self~prefix(cls)
    guard = p~upper"_H"
    H = .array~new
    S = .array~new
    H~append("/*" self~header "*/")
    H~append("#ifndef" guard)
    H~append("#define" guard)
    H~append("")
    H~append("#include <stdint.h>")
    H~append("")
    H~append("typedef struct {")
    do f over cls~fields
      H~append("    "self~decl(f~type, self~snake(f~name))";")
    end
    H~append("}" p";")
    H~append("")
    H~append("/* Every action returns 1 when done and 0 when a rule refused it;")
    H~append("   then" p"_refusal says which rule. */")
    H~append("extern const char *"p"_refusal;")
    H~append("")
    S~append("/*" self~header "*/")
    S~append("#include <stddef.h>")
    S~append('#include "'self~snake(cls~name)'.h"')
    S~append("")
    S~append("const char *"p'_refusal = "";')
    texts = .false
    do chk over cls~givenChecks
      if chk~kind == "textlen" & chk~day \== .true then texts = .true
    end
    if texts then do line over .array~of("", "/* the letters of a text in UTF-8, without the blanks around it; none for NULL */", "static long letters(const char *text)", "{", "    long all = 0, kept = 0;", "", "    if (text == NULL) return 0;", "    while (*text == ' ') text++;", "    for (; *text; text++) {", "        if (((unsigned char) *text & 0xC0) != 0x80) all++;", "        if (*text != ' ') kept = all;", "    }", "    return kept;", "}")
      S~append(line)
    end
    params = p "*self"
    do f over self~given(cls)
      params = params"," self~decl(f~type, self~snake(f~name))
    end
    H~append("int" p"_init("params");")
    S~append("")
    S~append("int" p"_init("params")")
    S~append("{")
    do chk over cls~givenChecks
      S~append("    if ("self~test(chk, "")") {")
      S~append("        "p'_refusal = "'chk~text'";')
      S~append("        return 0;")
      S~append("    }")
    end
    do f over cls~fields
      if f~initial == .nil then S~append("    self->"self~snake(f~name) "=" self~snake(f~name)";")
      else S~append("    self->"self~snake(f~name) "=" f~initial";")
    end
    S~append("    return 1;")
    S~append("}")
    do act over cls~actions
      params = p "*self"
      me = "self->"
      if act~composite then do
        params = p "*first," p "*second"
        me = ""
      end
      args = ""
      do a over act~args
        params = params"," self~decl(a~type, self~snake(a~name))
        args = args"," self~snake(a~name)
      end
      H~append("int" p"_"self~verb(act~name)"("params");")
      S~append("")
      S~append("int" p"_"self~verb(act~name)"("params")")
      S~append("{")
      do chk over act~checks
        S~append("    if ("self~test(chk, me)") {")
        S~append("        "p'_refusal = "'chk~text'";')
        S~append("        return 0;")
        S~append("    }")
      end
      do e over act~effects
        if e~dir == "set" then do
          S~append("    self->"self~snake(e~field) "=" e~value";   /*" e~word "*/")
          iterate
        end
        sign = "+"
        if e~dir == "down" then sign = "-"
        S~append("    self->"self~snake(e~field) "= self->"self~snake(e~field) sign self~snake(e~arg)";")
      end
      do st over act~steps
        S~append("    if (!"p"_"self~snake(st~name)"("st~who || args")) {")
        S~append("        return 0;")
        S~append("    }")
      end
      S~append("    return 1;")
      S~append("}")
    end
    /* dev64: the values that are worked out from others */
    if cls~computed~items > 0 then do line over .array~of("", "/* a half goes away from zero, or always toward zero */", "static double rounded(double value, int places, int down)", "{", "    double scale = 1, near = down ? 0.000000001 : 0.500000001;", "", "    while (places-- > 0) scale = scale * 10;", "    return (double) (long long) (value * scale + (value < 0 ? -near : near)) / scale;", "}")
      S~append(line)
    end
    do comp over cls~computed
      H~append("/*" self~sentence(comp~text)" */")
      H~append("double" p"_"self~snake(comp~name)"(const" p "*self);")
      S~append("")
      S~append("double" p"_"self~snake(comp~name)"(const" p "*self)")
      S~append("{")
      do part over comp~parts
        if part~kind == "number" then one = part~value
        else if self~isComputed(cls, part~name) then one = p"_"self~snake(part~name)"(self)"
        else one = "self->"self~snake(part~name)
        if part~percent \== "" then one = "("one "*" part~percent "/ 100.0)"
        select
          when part~op == "" then S~append("    double value =" one";")
          when part~op == "plus" then S~append("    value = value +" one";")
          when part~op == "minus" then S~append("    value = value -" one";")
          when part~op == "times" then S~append("    value = value *" one";")
          otherwise S~append("    value = value /" one";")
        end
      end
      S~append("    return rounded(value," comp~places"," (comp~round == "down")");")
      S~append("}")
    end
    H~append("")
    H~append("#endif")
    out~append(self~file(dir || self~snake(cls~name)".h", H))
    out~append(self~file(dir || self~snake(cls~name)".c", S))

    if self~testLines(c, cls)~items > 0 then do
    T = .array~new
    T~append("/* Test of" p":" self~header "*/")
    T~append("#include <stdio.h>")
    T~append('#include "'self~snake(cls~name)'.h"')
    T~append("")
    T~append("static int checks = 0;")
    T~append("")
    T~append("static int check(int ok, const char *what)")
    T~append("{")
    T~append("    if (!ok) {")
    T~append('        printf("FAIL %s\n", what);')
    T~append("        return 0;")
    T~append("    }")
    T~append("    checks++;")
    T~append("    return 1;")
    T~append("}")
    T~append("")
    T~append("int main(void)")
    T~append("{")
    body = self~testLines(c, cls)
    do line over body
      if line~abbrev("NEW ") then do
        parse var line "NEW " var " " rest
        T~append("    "p var";")
        T~append("    "rest)
      end
    end
    do line over body
      if \line~abbrev("NEW ") then T~append("    "line)
    end
    wrong = self~badTexts(c, cls)
    if wrong~items > 0 then do
      T~append("    {")
      T~append("        "p "bad;")
      do bad over wrong
        args = ""
        do f over self~given(cls)
          value = self~givenValue(f, bad~givens, '"x"')
          if f~name == bad~field then value = '"'copies("x", bad~letters)'"'
          args = args"," value
        end
        T~append("        if (!check("p"_init(&bad"args') == 0, "'bad~what'")) return 1;')
      end
      T~append("    }")
    end
    T~append('    printf("PASS c: %d checks\n", checks);')
    T~append("    return 0;")
    T~append("}")
    out~append(self~file(dir"test_"self~snake(cls~name)".c", T))
    self~addRun(dir, "gcc -Wall -Werror -o test_"self~snake(cls~name) self~snake(cls~name)".c test_"self~snake(cls~name)".c && ./test_"self~snake(cls~name))
    end
  end
  self~values(c, out)
  return out

::method test
  use arg chk, me
  return self~testText(chk, me, "||")

/* without the maths library: the nearest whole number, by hand */
::method placesTest
  use arg name, places
  scaled = name "*" (10 ** places)".0"
  near = "(double) (long long) ("scaled "+ ("name "< 0 ? -0.5 : 0.5))"
  return near "-" scaled "> 1e-6 ||" scaled "-" near "> 1e-6"

::method nm
  use arg name
  return self~snake(name)

/* C declares before it uses: a new thing is "NEW var init-call", and the
   emitter moves the declarations to the top of main. */
::method tNew
  use arg var, cls, givens = .nil
  args = ""
  do f over self~given(cls)
    args = args", "self~givenValue(f, givens, '"x"')
  end
  return "NEW" var self~prefix(cls)"_init(&"var || args");"

::method tCall
  use arg var, cls, act, value
  if act~args~items == 0 then return "if (!check("self~prefix(cls)"_"self~verb(act~name)"(&"var') == 1, "'act~phrase "is done" || '")) return 1;'
  return "if (!check("self~prefix(cls)"_"self~verb(act~name)"(&"var"," value') == 1, "'act~phrase value "is done" || '")) return 1;'

::method tExpect
  use arg var, cls, field, value
  if self~isComputed(cls, field) then do
    one = self~prefix(cls)"_"self~snake(field)"(&"var")"
    return "if (!check("one "- ("value") < 0.0005 && ("value") -" one '< 0.0005, "'field "is" value'")) return 1;'
  end
  return "if (!check("var"."self~snake(field) "==" value', "'field "is" value'")) return 1;'

::method tRefused
  use arg var, cls, act, value
  if act~args~items == 0 then return "if (!check("self~prefix(cls)"_"self~verb(act~name)"(&"var') == 0, "'act~phrase "is refused" || '")) return 1;'
  return "if (!check("self~prefix(cls)"_"self~verb(act~name)"(&"var"," value') == 0, "'act~phrase value "is refused" || '")) return 1;'

::method tBoth
  use arg a, b, cls, act, value
  return "if (!check("self~prefix(cls)"_"self~verb(act~name)"(&"a", &" || b"," value') == 1, "'act~phrase value "is done" || '")) return 1;'

::method tBothRefused
  use arg a, b, cls, act, value
  return "if (!check("self~prefix(cls)"_"self~verb(act~name)"(&"a", &" || b"," value') == 0, "'act~phrase value "is refused" || '")) return 1;'


/* limited values: reading typed text, and showing */
::method values
  use arg c, out
  if c~values~items == 0 then return
  pkg = c~valuesPackage
  dir = ""
  p = ""
  if pkg \== "" then do
    dir = pkg"/"
    p = pkg"_"
  end
  H = .array~new
  S = .array~new
  T = .array~new
  H~append("/*" self~header "*/")
  H~append("#ifndef" p~upper"VALUES_H")
  H~append("#define" p~upper"VALUES_H")
  H~append("")
  H~append("#include <stddef.h>")
  H~append("")
  H~append("/* read: text a person typed -> the value; 1 when read, 0 when refused.")
  H~append("   show: the value as text into out (size bytes). */")
  S~append("/*" self~header "*/")
  S~append("#include <stdio.h>")
  S~append("#include <stdlib.h>")
  S~append('#include "values.h"')
  T~append("/* Test of the limited values:" self~header "*/")
  T~append("#include <stdio.h>")
  T~append("#include <string.h>")
  T~append('#include "values.h"')
  T~append("")
  T~append("static int checks = 0;")
  T~append("")
  T~append("static int check(int ok, const char *what)")
  T~append("{")
  T~append("    if (!ok) {")
  T~append('        printf("FAIL %s\n", what);')
  T~append("        return 0;")
  T~append("    }")
  T~append("    checks++;")
  T~append("    return 1;")
  T~append("}")
  T~append("")
  T~append("int main(void)")
  T~append("{")
  T~append("    char out[64];")
  do v over c~values
    n = self~snake(v~name)
    type = "double"
    convert = "strtod(start, NULL)"
    shape = "%"v~width"."v~places"f"
    if v~whole then do
      type = "long"
      convert = "strtol(start, NULL, 10)"
      shape = "%"v~width"ld"
    end
    refuseDot = ""
    if v~places == 0 then refuseDot = " || dot"
    H~append("int" p"read_"n"(const char *text," type "*value);")
    H~append("void" p"show_"n"("type "value, char *out, size_t size);")
    S~append("")
    S~append("int" p"read_"n"(const char *text," type "*value)")
    S~append("{")
    S~append("    const char *at = text;")
    S~append("    const char *start;")
    S~append("    int digits = 0, places = 0, dot = 0;")
    S~append("    "type "read;")
    S~append("")
    S~append("    while (*at == ' ') at++;")
    S~append("    start = at;")
    S~append("    if (*at == '-') at++;")
    S~append("    while (*at >= '0' && *at <= '9') { at++; digits++; }")
    S~append("    if (*at == '.') {")
    S~append("        dot = 1;")
    S~append("        at++;")
    S~append("        while (*at >= '0' && *at <= '9') { at++; places++; }")
    S~append("    }")
    S~append("    while (*at == ' ') at++;")
    S~append("    (void)dot;")
    S~append("    if (digits == 0 || *at != '\0' || places >" v~places || refuseDot") return 0;")
    S~append("    read =" convert";")
    S~append("    if (read <" v~low "|| read >" v~high") return 0;")
    S~append("    *value = read;")
    S~append("    return 1;")
    S~append("}")
    S~append("")
    S~append("void" p"show_"n"("type "value, char *out, size_t size)")
    S~append("{")
    S~append('    snprintf(out, size, "'shape'", value);')
    S~append("}")
    T~append("    "type n"_value = 0;")
    do k over v~cases
      select
        when k~op == "read" then T~append("    if (!check("p"read_"n'("'k~given'", &'n"_value) == 1 &&" n"_value ==" k~wanted', "read' k~given'")) return 1;')
        when k~op == "refuse" then T~append("    if (!check("p"read_"n'("'k~given'", &'n'_value) == 0, "'k~given 'is refused")) return 1;')
        otherwise do
          T~append("    "p"show_"n"("k~given", out, sizeof out);")
          T~append('    if (!check(strcmp(out, "'k~wanted'") == 0, "show' k~given'")) return 1;')
        end
      end
    end
  end
  H~append("")
  H~append("#endif")
  T~append('    printf("PASS c values: %d checks\n", checks);')
  T~append("    return 0;")
  T~append("}")
  out~append(self~file(dir"values.h", H))
  out~append(self~file(dir"values.c", S))
  out~append(self~file(dir"test_values.c", T))
  self~addRun(dir, "gcc -Wall -Werror -o test_values values.c test_values.c && ./test_values")

/* ------------------------------------------------------------ ooRexx */
::class P42EmitOoRexx public subclass P42Emitter

/* dev43: nine digits are not enough for 99999999.99 */
::method file
  use arg path, lines
  if path~right(4) == ".cls" | path~right(4) == ".rex" then lines~append("::options digits 20")
  return self~file:super(path, lines)

/* the classes of ooRexx, of ooDialog and of the derived code itself */
::method reservedClasses
  return "Alarm AlarmNotification ArgUtil Array Bag Buffer CaselessColumnComparator CaselessComparator" ,
    "CaselessDescendingComparator CircularQueue Class Collection ColumnComparator Comparable Comparator" ,
    "Date DateTime DescendingComparator Directory EventSemaphore File IdentityTable InputOutputStream" ,
    "InputStream InvertingComparator List MapCollection Message MessageNotification Method Monitor" ,
    "MutableBuffer MutexSemaphore NumericComparator Object OrderedCollection Orderable OutputStream" ,
    "Package Pointer Properties Queue RegularExpression Relation RexxContext RexxContextStackFrame" ,
    "RexxInfo RexxQueue Routine Session Set SetCollection StackFrame Stem Stream StreamSupplier String" ,
    "StringTable Supplier Table Ticker TimeSpan Validate VariableReference WeakReference App Page Column" ,
    "Owner Button Commit Person Scoped Accounts Screen FormScreen ThingScreen ThingPane ListScreen" ,
    "UserDialog Json Nil Environment Local True False Output Input Error Stdin Stdout Stderr Context" ,
    "Methods Routines Resources RS Line Application"

/* the files of the derived code itself */
::method reservedModules
  return "app scope signin screens screen_model pages values accounts"

::method reserved
  return P42RexxWords()

::method language
  return "oorexx"

::method lenTest
  use arg chk
  n = self~camel(chk~arg)
  if chk~day == .true & chk~mayEmpty == .true then return n '\== "" & \isDay('n')'
  if chk~day == .true then return "\isDay("n")"
  return n"~length <" chk~low "|" n"~length >" chk~high

::method dayTest
  use arg chk
  sign = "<<"
  if chk~side == "after" then sign = ">>"
  guard = ""
  do name over chk~mayBlank
    guard = guard || self~camel(name) '\== "" & '
  end
  return guard || self~camel(chk~arg) sign self~camel(chk~other)

/* dev58: the day of the clock of the list, and the order of two days */
::method dayMethods
  use arg cls
  L = .array~new
  sets = .false
  do act over cls~actions
    if act~days \== .nil then if act~days~items > 0 then sets = .true
  end
  if sets then L~appendAll(.array~of("", "/* today: by the clock of the list when it gave one */", "::method p42_today", "  expose p42day", '  if var("p42day") then return p42day', "  return .DateTime~new~isoDate~left(10)", "::method p42_clock", "  expose p42day", "  use strict arg p42day"))
  if cls~dayOrders \== .nil then if sets | cls~dayOrderUntyped == .true then do
    L~append("")
    L~append("::method p42_order")
    used = ""
    do chk over cls~dayOrders
      do name over .array~of(chk~arg, chk~other)
        if used~wordPos(self~camel(name)) == 0 then used = used self~camel(name)
      end
    end
    L~append("  expose"used)
    do chk over cls~dayOrders
      L~append("  if" self~dayTest(chk) 'then raise syntax 93.900 array("'chk~text'")')
    end
  end
  return L

::method emptyTest
  use arg name, empty
  if empty then return name'~strip == ""'
  return name'~strip \== ""'

::method neWord
  return "\="

::method farRef
  use arg via, far
  return "self~"self~camel(via)"~"self~camel(far)

::method make
  use arg cls, args
  return "."self~pascal(cls~name)"~new("args")"

::method always
  return ".true"

::method emit
  use arg c
  out = .array~new
  do cls over c~classes
    pkg = cls~package
    dir = ""
    if pkg \== "" then dir = pkg"/"
    name = self~pascal(cls~name)
    kind = (cls~base \== "")
    me = ""
    if kind then me = "self~"
    L = .array~new
    L~append("/*" self~header "*/")
    L~append("/* Package" pkg": class" name". A refused action raises SYNTAX 93.900 with the rule as its message. */")
    L~append("")
    if kind then L~append("::class" name "subclass" self~pascal(cls~base) "public")
    else L~append("::class" name "public")
    all = ""
    do f over cls~fields
      L~append("::attribute" self~camel(f~name))
      all = all self~camel(f~name)
    end
    L~append("")
    L~append("::method init")
    if all \== "" then L~append("  expose"all)
    params = ""
    sep = ""
    do f over self~givenAll(cls)
      params = params || sep || self~camel(f~name)
      sep = ", "
    end
    if params \== "" then L~append("  use arg" params)
    if kind then do
      up = ""
      sep = ""
      do f over self~givenAll(cls~parent)
        up = up || sep || self~camel(f~name)
        sep = ", "
      end
      L~append("  self~init:super("up")")
    end
    do chk over cls~givenChecks
      if chk~kind == "textlen" then L~append("  "self~camel(chk~arg) "=" self~camel(chk~arg)"~strip")
    end
    do chk over cls~givenChecks
      L~append("  if" self~test(chk, "") 'then raise syntax 93.900 array("'chk~text'")')
    end
    do f over cls~fields
      if f~ofCls \== .nil then L~append("  if \"self~camel(f~name)"~isA(."self~pascal(f~ofCls~name)') then raise syntax 93.900 array("a' cls~name 'is backed by a' f~ofCls~name'")')
      if f~initial == "empty" then L~append("  "self~camel(f~name) '= ""')
      else if f~initial == "today" then L~append("  "self~camel(f~name) "= .DateTime~new~isoDate~left(10)")
      else if f~initial \== .nil then L~append("  "self~camel(f~name) "=" f~initial)
    end
    /* dev18: what changes by itself, also in a thing that was just made */
    do line over self~settleLinesRexx(cls)
      L~append(line)
    end
    do act over cls~actions
      if act~composite then iterate
      used = ""
      if \kind then do
        do e over act~effects
          if used~wordpos(self~camel(e~field)) == 0 then used = used self~camel(e~field)
        end
        do chk over act~checks
          if chk~kind == "bound" | chk~kind == "limit" | chk~kind == "state" then do
            if used~wordpos(self~camel(chk~field)) == 0 then used = used self~camel(chk~field)
          end
          if chk~kind == "bound" & chk~via == .nil then do
            if used~wordpos(self~camel(chk~bound)) == 0 then used = used self~camel(chk~bound)
          end
        end
      end
      params = ""
      sep = ""
      do a over act~args
        params = params || sep || self~camel(a~name)
        sep = ", "
      end
      if act~cond \== .nil then do
        if act~cond~given == .true then params = params", today"
        else params = params', today = (date("S"))'
      end
      L~append("")
      L~append("::method" self~camel(act~name))
      if used \== "" then L~append("  expose"used)
      if params \== "" then L~append("  use arg" params)
      if act~cond \== .nil then do
        if act~cond~given == .true then L~append('  if \arg('act~args~items + 1', "E") then raise syntax 93.900 array("the day must be given")')
        L~append("  due = 0")
        L~append("  if today < self~"self~camel(act~cond~date) "then due = self~"self~camel(act~cond~operand))
      end
      if act~fee \== .nil then do
        fee = act~fee
        if fee~bands~items == 1 then L~append("  fee =" fee~bands[1]~fixed "+" self~camel(fee~arg) "*" fee~bands[1]~rate)
        else do
          L~append("  select")
          do i = fee~bands~items to 2 by -1
            band = fee~bands[i]
            L~append("    when" self~camel(fee~arg) ">=" band~from "then fee =" band~fixed "+" self~camel(fee~arg) "*" band~rate)
          end
          L~append("    otherwise fee =" fee~bands[1]~fixed "+" self~camel(fee~arg) "*" fee~bands[1]~rate)
          L~append("  end")
        end
        if fee~round == "down" then L~append("  fee = fee~trunc("fee~places")")
        else L~append("  fee = fee~format(," fee~places")")
      end
      do chk over act~checks
        L~append("  if" self~test(chk, me) 'then raise syntax 93.900 array('self~refusal(chk, me)')')
      end
      /* another thing first: if it refuses, nothing here has changed */
      do e over act~effects
        if e~thing == .nil | e~thing == "" then iterate
        th = self~thingNamed(c, e~thing)
        if th == .nil then iterate
        via = self~viaAction(th, e~field)
        it = self~camel(th~name)"()"
        guard = ""
        if e~cond == .true then guard = "if due > 0 then "
        if via \== .nil then L~append("  "guard || it"~"self~camel(via~name)"("self~operand(e, "self~")")")
        else L~append("  "guard || it"~"self~camel(e~field) "=" it"~"self~camel(e~field) "+" self~operand(e, "self~"))
      end
      do e over act~effects
        if e~thing \== .nil & e~thing \== "" then iterate
        if e~dir == "set" then do
          L~append("  "me || self~camel(e~field) "=" e~value "  /*" e~word "*/")
          iterate
        end
        sign = "+"
        if e~dir == "down" then sign = "-"
        L~append("  "me || self~camel(e~field) "=" me || self~camel(e~field) sign self~operand(e, "self~"))
      end
      do d over act~days
        value = '""'
        if d~word == "today" then value = "self~p42_today"
        L~append("  self~"self~camel(d~field) "=" value)
      end
      if act~days~items > 0 & cls~dayOrders \== .nil then L~append("  self~p42_order")
      if cls~autos~items > 0 then L~append("  self~settle")
    end
    L~appendAll(self~dayMethods(cls))
    if cls~autos~items > 0 then do
      L~append("")
      L~append("/* what changes by itself: after each action, and when a list changes a value */")
      L~append("::method settle")
      do line over self~settleLinesRexx(cls)
        L~append(line)
      end
    end
    do act over cls~actions
      if \act~composite then iterate
      params = "first, second"
      args = ""
      sep = ""
      do a over act~args
        params = params", "self~camel(a~name)
        args = args || sep || self~camel(a~name)
        sep = ", "
      end
      L~append("")
      L~append("::routine" self~camel(act~name) "public")
      L~append("  use arg" params)
      do chk over act~checks
        L~append("  if" self~test(chk, "") 'then raise syntax 93.900 array("'chk~text'")')
      end
      do st over act~steps
        L~append("  "st~who"~"self~camel(st~name)"("args")")
      end
    end
    /* the values worked out from other values: read like any value */
    do comp over cls~computed
      L~append("")
      L~append("::method" self~camel(comp~name))
      L~append("  /*" comp~text "*/")
      L~append("  numeric digits 20")
      do part over comp~parts
        if part~kind == "number" then one = part~value
        else if part~via \== "" then one = "self~"self~camel(part~via)"~"self~camel(part~name)
        else one = "self~"self~camel(part~name)
        if part~percent \== "" then one = "("one "*" part~percent "/ 100)"
        select
          when part~op == "" then L~append("  value =" one)
          when part~op == "plus" then L~append("  value = value +" one)
          when part~op == "minus" then L~append("  value = value -" one)
          when part~op == "times" then L~append("  value = value *" one)
          otherwise L~append("  value = value /" one)
        end
      end
      if comp~round == "down" then L~append("  return value~trunc("comp~places")")
      else L~append("  return value~format(," comp~places")")
    end
    /* the named things of this class: one of each, made at its first use */
    do th over c~things
      if th~cls == cls then do
        key = "P42.THING."th~name~upper~space(0)
        L~append("")
        L~append("::routine" self~camel(th~name) "public")
        L~append('  if \.local~hasIndex("'key'") then .local["'key'"] = .'name'~new('self~thingArgs(cls, ".nil")')')
        L~append('  return .local["'key'"]')
      end
    end
    if kind then do
      L~append("")
      L~append('::requires "'self~module(cls~base)'.cls"')
    end
    do other over self~thingClasses(c, cls)
      L~append("")
      L~append('::requires "'self~module(other~name)'.cls"')
    end
    days = .false
    do chk over cls~givenChecks
      if chk~day == .true then days = .true
    end
    if days then L~appendAll(.array~of("", "/* .true for a day that there is, written as 2027-01-31 */", "::routine isDay", "  use strict arg value", '  parse var value year "-" month "-" day', "  if value~length \= 10 | year~length \= 4 | month~length \= 2 then return .false", '  if value~changestr("-", "")~verify("0123456789") \= 0 then return .false', "  if year < 1000 | year > 8999 then return .false", "  signal on syntax", '  call date "B", year || month || day, "S"', "  return .true", "syntax:", "  return .false"))
    out~append(self~file(dir || self~module(cls~name)".cls", L))

    if self~testLines(c, cls)~items > 0 then do
    T = .array~new
    T~append("/* Test of" name":" self~header "*/")
    T~append("checks = 0")
    do line over self~testLines(c, cls)
      if line~abbrev("CHECK ") then do
        parse var line "CHECK " what "|" test
        T~append("if \("test") then do")
        T~append('  say "FAIL' what'"')
        T~append("  exit 1")
        T~append("end")
        T~append("checks = checks + 1")
      end
      else T~append(line)
    end
    T~append('say "PASS oorexx:" checks "checks"')
    T~append("exit 0")
    T~append("")
    T~append("/* .true when the action was refused by a rule */")
    T~append("::routine refused")
    T~append("  use arg thing, action, amount, today = .nil")
    T~append("  signal on syntax")
    T~append("  /* a message object: an action may be called send */")
    T~append("  if today == .nil then ignore = .Message~new(thing, action, ""I"", amount)~~send")
    T~append("  else ignore = .Message~new(thing, action, ""I"", amount, today)~~send")
    T~append("  return .false")
    T~append("syntax:")
    T~append('  if condition("O")~code == 93.900 then return .true')
    T~append('  say "unexpected condition" rc "at line" sigl":" condition("C") condition("D")')
    T~append("  return .false")
    do act over cls~actions
      if \act~composite then iterate
      T~append("")
      T~append("::routine refused_"self~camel(act~name))
      T~append("  use arg first, second, amount")
      T~append("  signal on syntax")
      T~append("  call" self~camel(act~name) "first, second, amount")
      T~append("  return .false")
      T~append("syntax:")
      T~append('  if condition("O")~code == 93.900 then return .true')
      T~append('  say "unexpected condition" rc "at line" sigl":" condition("C") condition("D")')
      T~append("  return .false")
    end
    T~append("")
    T~append('::requires "'self~module(cls~name)'.cls"')
    out~append(self~file(dir"test_"self~module(cls~name)".rex", T))
    self~addRun(dir, "rexx test_"self~module(cls~name)".rex")
    end
  end
  self~values(c, out)
  .P42ListOoRexx~new~emit(c, self, out)
  return out

/* dev18: the lines of what changes by itself */
::method settleLinesRexx
  use arg cls
  lines = .array~new
  if cls~autos~items == 0 then return lines
  pad = "  "
  lines~append(pad"/* what changes by itself */")
  if cls~autos~items > 1 then do
    lines~append(pad"do" cls~autos~items)
    pad = pad"  "
  end
  do a over cls~autos
    sign = "="
    if a~op == "over" then sign = ">"
    if a~op == "under" then sign = "<"
    lines~append(pad"if self~"self~camel(a~field) sign a~value "then self~"self~camel(a~target) "=" a~tvalue "  /*" a~tword "*/")
  end
  if cls~autos~items > 1 then lines~append("  end")
  return lines

::method tThingBefore
  use arg thing, field
  return "before =" self~camel(thing)"()~"self~camel(field)

::method tThingDelta
  use arg thing, field, value
  return "CHECK" field "of" thing "went up by" value"|"self~camel(thing)"()~"self~camel(field) "- before =" value

::method test
  use arg chk, me = ""
  return self~testText(chk, me, "|")

::method placesTest
  use arg name, places
  return name "\= " || name"~format(," places")"

::method nm
  use arg name
  return self~camel(name)

::method tNew
  use arg var, cls, givens = .nil
  args = ""
  sep = ""
  do f over self~givenAll(cls)
    args = args || sep || self~givenValue(f, givens, '"x"')
    sep = ", "
  end
  return var "= ."self~pascal(cls~name)"~new("args")"

::method tCall
  use arg var, cls, act, value
  if act~args~items == 0 then return var"~"self~camel(act~name)
  return var"~"self~camel(act~name)"("value")"

::method tExpect
  use arg var, cls, field, value
  return "CHECK" field "is" value"|"var"~"self~camel(field) "==" value

::method tRefused
  use arg var, cls, act, value
  if act~args~items == 0 then return "CHECK" act~phrase "is refused|refused("var', "'self~camel(act~name)'")'
  return "CHECK" act~phrase value "is refused|refused("var', "'self~camel(act~name)'",' value")"

::method tBoth
  use arg a, b, cls, act, value
  return "call" self~camel(act~name) a"," b"," value

::method tBothRefused
  use arg a, b, cls, act, value
  return "CHECK" act~phrase value "is refused|refused_"self~camel(act~name)"("a"," b"," value")"

/* limited values: reading typed text, and showing */
::method values
  use arg c, out
  if c~values~items == 0 then return
  dir = ""
  if c~valuesPackage \== "" then dir = c~valuesPackage"/"
  L = .array~new
  T = .array~new
  L~append("/*" self~header "*/")
  L~append("/* Limited values: read typed text (SYNTAX 93.900 when refused), show a value. */")
  T~append("/* Test of the limited values:" self~header "*/")
  T~append("checks = 0")
  do v over c~values
    n = self~pascal(v~name)
    noDot = ""
    if v~places == 0 then noDot = ' & text~pos(".") == 0'
    L~append("")
    L~append("::routine read"n "public")
    L~append("  use arg text")
    L~append("  text = text~strip")
    L~append("  body = text")
    L~append('  if body~left(1) == "-" then body = body~substr(2)')
    L~append('  parse var body whole "." fraction')
    L~append('  good = whole \== "" & whole~verify("0123456789") == 0 & fraction~verify("0123456789") == 0 & fraction~length <=' v~places || noDot)
    L~append('  if \good then raise syntax 93.900 array("the' v~name 'must be a number with at most' v~places 'decimal places")')
    L~append("  if text <" v~low "| text >" v~high 'then raise syntax 93.900 array("'v~text'")')
    L~append("  return text")
    L~append("")
    L~append("::routine show"n "public")
    L~append("  use arg value")
    L~append("  return value~format(," v~places")~right("v~width")")
    do k over v~cases
      select
        when k~op == "read" then test = "read"n'("'k~given'") =' k~wanted
        when k~op == "refuse" then test = 'refused("read'n'", "'k~given'")'
        otherwise test = "show"n"("k~given') == "'k~wanted'"'
      end
      T~append("if \("test") then do")
      T~append('  say "FAIL' k~op k~given'"')
      T~append("  exit 1")
      T~append("end")
      T~append("checks = checks + 1")
    end
  end
  T~append('say "PASS oorexx values:" checks "checks"')
  T~append("exit 0")
  T~append("")
  T~append("/* .true when the read routine refused the text */")
  T~append("::routine refused")
  T~append("  use arg name, text")
  T~append("  signal on syntax")
  T~append("  interpret 'call' name 'text'")
  T~append("  return .false")
  T~append("syntax:")
  T~append('  if condition("O")~code == 93.900 then return .true')
  T~append('  say "unexpected condition" rc "at line" sigl":" condition("C") condition("D")')
  T~append("  return .false")
  T~append("")
  T~append('::requires "values.cls"')
  out~append(self~file(dir"values.cls", L))
  out~append(self~file(dir"test_values.rex", T))
  self~addRun(dir, "rexx test_values.rex")

::method notEnough
  use arg chk, me
  return '"not enough' chk~field':" 'me || self~nm(chk~field)'~format(,' chk~places') "left"'

::requires "Plan42EmitList.cls"
::requires "Plan42EmitListJava.cls"
