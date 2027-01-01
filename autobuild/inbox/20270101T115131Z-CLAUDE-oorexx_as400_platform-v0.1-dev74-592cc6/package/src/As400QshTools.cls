/* As400QshTools.cls - utilities of Qshell: db2, liblist, getjobid.  (system is in As400Pase.cls.)
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), January 2027.
 * db2 after IBM's page "Qshell db2 utility" (7.1): statements from the command line, a file or the standard input; -- a comment, ! a line for the shell,
 * @ a CL command, echo, exit, quit; a backslash at the end of a line goes on in the next.  The look of a result is ours as far as its widths go. */
::requires "As400Core.cls"
::requires "As400Services.cls"

::class As400QshTools public
::method init
  expose pase door
  use strict arg pase, door
::method getjobid
  expose pase
  use strict arg exec, argv, io
  j = pase~job; io[1]~write("Process identifier is" j~number + 0", and qualified job name is" j"."||"0A"x); return 0
/* liblist [-acdfl] [library ...] */
::method liblist
  expose pase door
  use strict arg exec, argv, io
  j = pase~job; o = ""; i = 2; do while i <= argv~items; if argv[i]~left(1) \== "-" then leave; o = o || argv[i]~substr(2); i += 1; end
  if o~verify("acdfl") > 0 | (o~pos("a") > 0 & o~pos("d") > 0) then do; io[2]~write("liblist: usage: liblist [-acdfl] [library ...]"||"0A"x); return 1; end
  if i > argv~items then do; n = 0; do l over j~libraryList; n += 1; t = "USR"; if n = 1 then t = "SYS"; if n = 2 then t = "CUR"; io[1]~write(l~name~left(11) t"0A"x); end; return 0; end
  bad = 0
  do k = i to argv~items
    w = argv[k]; if o~pos("c") > 0 then c = "CHGCURLIB" w; else if o~pos("d") > 0 then c = "RMVLIBLE" w; else c = "ADDLIBLE" w word("*FIRST *LAST", 1 + (o~pos("l") > 0))
    if w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789$#@_*") > 0 then do; io[2]~write("liblist:" w": no library"||"0A"x); bad = 1; iterate; end
    a = .array~of("system", "-q", c); if door~cl(exec, a, io) \= 0 then bad = 1
  end
  return bad
/* db2 [-v] [-S] [-i] [-t | -d | -T c] [-f file [library] | statement] */
::method db2
  expose pase door echo thin failed
  use strict arg exec, argv, io
  echo = .false; thin = .false; failed = 0; stop = ""; file = .nil; i = 2; sql = ""
  do while i <= argv~items
    w = argv[i]; if w~left(1) \== "-" | w~left(2) == "--" then leave; i += 1
    select case w
      when "-v" then echo = .true
      when "-S" then thin = .true
      when "-i" then nop
      when "-t" then stop = ";"
      when "-d" then stop = "!"
      when "-T" then do; if i > argv~items then return self~usage(io, "-T needs a character"); stop = argv[i]; i += 1; if stop~length \= 1 then return self~usage(io, "-T takes one character"); end
      when "-f" then do; if i > argv~items then return self~usage(io, "-f needs the name of a file"); file = argv[i]; i += 1; end
      when "-r", "-u", "-p" then return self~usage(io, w "is for a remote database, and there is none here")
      otherwise return self~usage(io, w "is no option")
    end
  end
  rest = .array~new; do k = i to argv~items; rest~append(argv[k]); end
  if file \== .nil then do
    n = exec~world~node(file); if n == .nil then return self~usage(io, file "is not there"); if n["type"] == "d" then return self~usage(io, file "is a directory")
    if rest~items > 1 then return self~usage(io, "behind the file stands one library at most"); if rest~items = 1 then do; a = .array~of("system", "-q", "CHGCURLIB" rest[1]); if rest[1]~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789$#@_") > 0 then return self~usage(io, rest[1] "is no library"); was = pase~job~currentLibrary; if door~cl(exec, a, io) \= 0 then return 1; self~lines(exec, io, n["data"]~string, stop); pase~job~currentLibrary = was; return failed; end
    self~lines(exec, io, n["data"]~string, stop); return failed
  end
  if rest~items > 0 then do; sql = rest~makeString("L", " ")~strip; if stop \== "" & sql~right(1) == stop then sql = sql~left(sql~length - 1); self~statement(io, sql); return failed; end
  if io["in"] == "" then return self~usage(io, "a statement behind it, -f FILE, or statements from a pipe are needed: db2 does not ask for them at a terminal here")
  self~lines(exec, io, io["in"], stop); return failed
::method usage private
  use strict arg io, why
  io[2]~write("db2:" why"."||"0A"x"usage: db2 [-v] [-S] [-t | -d | -T c] [-f file [library] | 'statement']"||"0A"x); return 2
::method lines private
  expose door
  use strict arg exec, io, text, stop
  open = ""
  do l over text~changeStr("0D"x, "")~makeArray("0A"x)
    s = l~strip
    if open == "" then do
      if s == "" | s~left(2) == "--" then iterate; u = s~upper; v = u~word(1)
      if s~left(1) == "@" then do; if door~cl(exec, .array~of("system", s~substr(2)~strip), io) \= 0 then self~bad; iterate; end
      if s~left(1) == "!" & stop \== "!" then do; r = exec~class~new(exec~world)~run(s~substr(2), ""); io[1]~write(r~out); io[2]~write(r~err); iterate; end
      if v == "ECHO" then do; io[1]~write(s~subWord(2)"0A"x); iterate; end
      v = v~strip("T", ";"); if wordPos(v, "EXIT QUIT") > 0 & u~words = 1 then return; if wordPos(v, "CONNECT TERMINATE") > 0 then iterate
      if v == "HELP" | v == "?" then do; io[1]~write("An SQL statement, or: -- comment, !shell command, @CL command, echo text, exit, quit"||"0A"x); iterate; end
    end
    if l~strip("T")~right(1) == "\" then do; l = l~strip("T"); open = open || l~left(l~length - 1); iterate; end
    if stop == "" then do; self~statement(io, (open || l)~strip); open = ""; iterate; end
    open = open || l
    do forever                             /* each statement to its terminator, outside of quotes */
      q = ""; at = 0; do k = 1 to open~length; c = open~subChar(k); if q \== "" then do; if c == q then q = ""; iterate; end; if c == "'" | c == '"' then q = c; else if c == stop then do; at = k; leave; end; end
      if at = 0 then leave; self~statement(io, open~left(at - 1)~strip); open = open~substr(at + 1)~strip
    end
    if open \== "" then open = open" "
  end
  if open~strip \== "" then self~statement(io, open~strip)
::method bad private
  expose failed
  failed = 1
::method statement private
  expose pase echo thin
  use strict arg io, sql
  if sql == "" then return; if echo then io[1]~write(sql"0A"x); signal on syntax name wrong; a = .As400SqlSession~new(pase~job)~execute(sql, .array~new); signal off syntax
  if \a~isQuery then do; io[1]~write("DB20000I  THE SQL COMMAND COMPLETED SUCCESSFULLY."||"0A"x); return; end
  heads = .array~new; widths = .array~new; right = .array~new; n = 0
  do c over a~columns; n += 1; h = c~alias; if h == "" then h = c~label(n); h = h~string~upper; if c~alias == "" & h == "" then h = right(n, 5, "0"); heads~append(h); w = h~length; do r over a~rows; v = r[n]; if v == .nil then v = "-"; w = max(w, v~strip("T")~length); end; widths~append(w); right~append(wordPos(c~typeName, "DECIMAL NUMERIC SMALLINT INTEGER BIGINT") > 0); end
  all = .array~new; if \thin then all~append(""); all~append(self~row(heads, widths, right, thin)); if \thin then do; d = .array~new; do w over widths; d~append(copies("-", w)); end; all~append(self~row(d, widths, right, .false)); end
  do r over a~rows; v = .array~new; do k = 1 to n; x = r[k]; if x == .nil then x = "-"; v~append(x~strip("T")); end; all~append(self~row(v, widths, right, thin)); end
  all~append(""); all~append(" " a~rows~items "RECORD(S) SELECTED."); all~append(""); io[1]~write(all~makeString("L", "0A"x)"0A"x); return
wrong:
  m = as400Caught(condition("O")); s = as400SqlState(m); self~bad
  io[2]~write(" **** CLI ERROR *****"||"0A"x"        SQLSTATE:" s[1]"0A"x"NATIVE ERROR CODE:" s[2]"0A"x || s[3]"0A"x)
::method row private
  use strict arg v, widths, right, thin
  t = ""; do k = 1 to v~items; x = v[k]; if \thin then if right[k] then x = x~right(widths[k]); else x = x~left(widths[k]); t = t x; end; return t~substr(2)~strip("T")
