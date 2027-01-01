/* starter.rex -- one call: an explanation in, a starter app out.
 *
 *   rexx starter.rex EXPLANATION OUTDIR [LANGUAGES]
 *
 * A model writes what its customer wants, as an essay whose working sentences
 * have the known shapes.  This gives back OUTDIR with
 *   NEXT.md          what was built, what was decided, what was not built,
 *                    and what to do next
 *   explanation.md   the essay, unchanged
 *   built_from.p42   the sentences that were used
 *   PLAYBOOK.md      every sentence shape the engine knows
 *   app/             code and tests, one folder for each language
 * and OUTDIR.tar.gz, the same as one file.
 *
 * bin/plan42.rex derives nothing while a sentence is unknown.  Here the caller
 * has one call, so such a sentence is taken out, and NEXT.md says so first.
 * A sentence about who may do what is said apart: the app is then not for
 * other people yet.
 *
 * Return code: 0 built, all derived tests pass; 2 nothing could be built;
 * 3 built, a derived test failed; 4 the engine itself failed, and the essay is
 * not to blame.  NEXT.md is written in every case.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
parse arg essay outdir languages .
if essay == "" | outdir == "" then do
  say "usage: rexx starter.rex EXPLANATION OUTDIR [LANGUAGES]"
  exit 1
end
if languages == "" then languages = "python3"
/* dev46: these go to the shell */
if (essay outdir languages)~verify("'"||'"`$;&|<>()*?!\' || "0a0d00"x, "M") > 0 then do
  say "a path or a language has a character that the shell would act on; nothing is done."
  exit 1
end
if stream(essay, "C", "QUERY EXISTS") == "" then do
  say "no such file:" essay
  exit 1
end
if SysFileExists(outdir) then do
  say outdir "is there already. Give a new folder: nothing of yours is written over."
  exit 1
end
parse source . . me
bin = me~left(me~lastPos("/"))
home = bin"../"
text = charin(essay, 1, chars(essay))
call stream essay, "C", "CLOSE"

call SysMkDir outdir
call SysMkDir outdir"/app"
call put outdir"/explanation.md", text

/* An essay has paragraphs for people and lines that start with "- " for the
   engine.  When it has such lines only they are read; when it has none (a
   plain list of statements) every line is, without headings and quotes.
   dev54: an essay may have headings and no "- " at all.  Then a paragraph that
   stands alone (one line between two empty ones) is for people, and lines that
   stand under each other are sentences. */
listed = .false
do line over text~makeArray
  if mark(line) then listed = .true
end
lines = .array~new
prose = .array~new
rows = text~makeArray
blocks = .false
if \listed then do i = 1 to rows~items
  if rows[i]~strip~left(1) == "#" then blocks = .true
end
if blocks then do
  /* only when there is a block of several lines */
  blocks = .false
  do i = 1 to rows~items - 1
    if sentence(rows[i]) & sentence(rows[i + 1]) then blocks = .true
  end
end
do i = 1 to rows~items
  line = rows[i]
  s = line~strip
  if blocks & s \== "" then do
    above = .false
    under = .false
    if i > 1 then above = sentence(rows[i - 1])
    if i < rows~items then under = sentence(rows[i + 1])
    if sentence(s) & \above & \under then do
      prose~append(s)
      s = ""
    end
  end
  if s~left(1) == "#" | s~left(1) == ">" | s~left(3) == "---" | s~left(3) == "```" then s = ""
  else if mark(s) then s = s~substr(s~pos(" "))~strip~changestr("**", "")
  else if listed then do
    if s \== "" then prose~append(s)
    s = ""
  end
  lines~append(s)
end
work = lines~toString("L", "0a"x)

/* take out what is not read, until the rest is read */
notRead = .array~new
lost = 0
source = outdir"/built_from.p42"
report = .array~new
do round = 1 to 20
  call put source, work
  address system 'rexx "'bin'plan42.rex" "'source'" "'outdir'/app" 'languages "plan" with output stem o. error stem e.
  code = rc
  if code \== 2 then leave
  taken = 0
  do i = 1 to o.0
    parse var o.i "? line " n ":" what
    if n == "" then iterate
    parse var what "'" said "'. Say it"
    if said == "" then parse var what "'" said "'"
    at = 0
    /* of a line of an essay all goes or nothing: half an action would change
       the action before it */
    if said \== "" & \listed then at = work~caselessPos(said)
    if at == 0 then do
      /* not found word for word: the whole line goes */
      if \n~datatype("W") then iterate
      rows = work~makeArray
      if n > rows~items then iterate
      said = rows[n]~strip
      if said == "" then iterate
      if said~lower~abbrev("make ") then lost = lost + 1
      rows[n] = ""
      work = rows~toString("L", "0a"x)
    end
    else do
      long = said~length
      if work~substr(at + long, 1) == "." then long = long + 1
      work = work~left(at - 1) || work~substr(at + long)
    end
    notRead~append(said~strip)
    taken = taken + 1
  end
  if taken == 0 then leave
end

/* dev55: a return code that plan42.rex does not give for an essay: the engine
   itself broke.  Then nobody is told to change the essay. */
broke = (code \== 0 & code \== 2 & code \== 3)
built = (code == 0)
if built then do
  address system 'rexx "'bin'plan42.rex" "'source'" "'outdir'/app" 'languages "run" with output stem o. error stem e.
  code = rc
  if code \== 0 & code \== 3 then do
    built = .false
    broke = (code \== 2)
  end
end
if broke then do
  F = .array~of("plan42.rex ended with return code" code". What it said last:", "")
  do i = max(1, o.0 - 9) to o.0
    F~append(o.i)
  end
  do i = max(1, e.0 - 29) to e.0
    F~append(e.i)
  end
  call put outdir"/ENGINE_FAULT.txt", F~toString("L", "0a"x)
end
passed = .array~new
failed = .array~new
chosen = .array~new
others = .directory~new
notes = .array~new
wishes = .array~new
guard = .array~new
checks = 0
do i = 1 to o.0
  line = o.i
  select
    when line~abbrev("TEST: ") then do
      if line~pos(": PASS ") > 0 then do
        passed~append(line~substr(7))
        parse value line~reverse with "skcehc " k " " .
        if k~reverse~datatype("W") then checks = checks + k~reverse
      end
      else failed~append(line~substr(7))
    end
    when line~abbrev("CLARIFY ") then do
      parse var line "CLARIFY" . ": " what
      next = i + 1
      took = ""
      if next <= o.0 then parse var o.next "[1] " took
      also = ""
      do j = i + 2 to o.0 while o.j~strip~left(1) == "["
        parse var o.j "] " one
        also = also "or" one
      end
      if what~pos(" could not be said, and it is not in the code: ") > 0 then do
        parse var what ": '" said
        if said~right(1) == "'" then said = said~left(said~length - 1)
        said = said~strip~strip("T", ".")
        if said~right(1) == "'" then said = said~left(said~length - 1)
        if self_guard(said) then guard~append(said)
        else wishes~append(said)
      end
      else if what~pos("Do not let other people use") > 0 then guard~append(what)
      else if took == "accept this" then notes~append(what)
      else chosen~append(what "**"took"**" || also~strip~changestr("or ", " (could be: ") || copies(")", also \== ""))
    end
    when line~abbrev("NOTE: ") & line~right(11) == " was taken." then chosen~append(line~substr(7))
    when line~abbrev("DERIVE: ") & line~pos("Do not let other people use") > 0 then guard~append(line~substr(9))
    when line~abbrev("DERIVE: ") & (line~pos("not derived") > 0 | line~pos("no room") > 0) then notes~append(line~substr(9))
    otherwise nop
  end
end
/* nothing derived is nothing built, whatever the return code says */
if passed~items + failed~items == 0 then built = .false
picture = .array~new
c = .stream~new(outdir"/app/clarify.txt")
if c~query("exists") \== "" then do
  in = .false
  do line over c~arrayIn
    if line~abbrev("THE PICTURE") then in = .true
    else if line~abbrev("HOW TO REPLY") then in = .false
    else if in & line \== "" then picture~append(line)
  end
  c~close
end

plain = .array~new
if lost > 0 then notes~append("A line that makes a new kind of thing was not read. What came after it was read as part of the kind before. Put that line right first.")
do s over notRead
  if self_guard(s) then guard~append(s)
  else plain~append(s)
end

N = .array~new
N~append("# What to do next")
N~append("")
N~append("You are the model (or the person) who wrote `explanation.md`. This package was made from it in one call.")
N~append("")
N~append("## Where it stands")
N~append("")
select
  when broke then N~append("**Nothing was built, and that is not your doing.** The engine itself failed on this explanation. `ENGINE_FAULT.txt` holds what it said. Send the whole package to who looks after plan42_statements; another wording may get round it, but need not.")
  when \built then N~append("**Nothing was built.** The reasons are below. Change `explanation.md` and make the call again.")
  when failed~items > 0 then N~append("**Built, and" failed~items "derived test(s) fail.** Look at those first.")
  when notes~items > 0 then do
    N~append("**Built in part.**" checks "checks were derived from your sentences and all pass, but this was left out:")
    N~append("")
    do s over notes
      N~append("- "s)
    end
  end
  otherwise N~append("**Built.**" checks "checks were derived from your sentences and all pass.")
end
if guard~items > 0 then do
  N~append("")
  N~append("**Do not let other people use it yet.** You asked for a limit on who may see or do something, and it is not built:")
  N~append("")
  do s over guard
    N~append("- "s)
  end
end
if failed~items > 0 then call section N, "Tests that fail", "", failed
/* dev52: what is charged is said before anything is run; a wish for which there is a known API says so */
charged = .array~new
call SysFileTree outdir"/app/python3/*known_api.py", "x.", "FOS"
if x.0 > 0 then do i = 1 to o.0
  if \o.i~abbrev("RULE PLACED: ") then iterate
  if o.i~pos(" is charged") == 0 & o.i~pos(" sends the ") == 0 then iterate
  parse value o.i~substr(14) with "') gives: " what
  if what \== "" then charged~append(what)
end
if charged~items > 0 then do
  charged~append("The keys are never in the package. They go in the environment of the program: `RASENFALCON_KEY` for Rasen Falcon; `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `XAI_API_KEY`, `GEMINI_API_KEY` or `DEEPSEEK_API_KEY` for a model. Without its key a call is refused and nothing is asked.")
  charged~append("No call was made in the tests: a stand-in answered. Look up what a call costs, and whether the model name is right, before you switch it on.")
  charged~append("The customer chooses the supplier. Another one takes its place in `known_api.py` (ooRexx: `known_api.cls`, which needs the program curl), and nothing else changes.")
  call section N, "This app asks services that are charged", "Tell your customer before the first run.", charged
end
offers = .array~new
do wish over wishes
  hits = .P42KnownApis~forWish(wish)
  do a over hits
    state = "charged per answer"
    if a["state"] == "PLANNED" then state = "planned, no address yet"
    offers~append("'"wish"': `"a["code"]"`," a["what"] "("state"). Say: The app uses the known API" a["code"]".")
  end
end
if wishes~items > 0 then call section N, "Wanted, and not in the language", "You said that these could not be said. They are yours to write, or to agree with your customer to leave for later.", wishes
if offers~items > 0 then call section N, "There is a known API for some of these", "An offer and not a choice made for you. Rasen Falcon supplies them; another supplier is as good to this app. See `KNOWN_APIS.md`.", offers
if plain~items > 0 then call section N, "Not read", "These sentences are not in a shape the engine knows. If one is only a reason or a remark, leave it. If it says what the app must do, say it again in a shape of `PLAYBOOK.md`, or write the code yourself.", plain
if notes~items > 0 & (\built | failed~items > 0) then call section N, "Left out, and why", "", notes
if chosen~items > 0 then call section N, "Decided for you", "You did not say, so the first choice was taken. Ask your customer. To change one, say it in the explanation.", chosen
if picture~items > 0 then do
  N~append("")
  N~append("## What was built")
  N~append("")
  N~append("Read this against what your customer said.")
  N~append("")
  do line over picture
    N~append(line~changestr("(double, ", "(number, "))
  end
end
if built then do
  N~append("")
  N~append("## Run it")
  N~append("")
  call SysFileTree outdir"/app/*_web.py", "w.", "FOS"
  call SysFileTree outdir"/app/*app.py", "a.", "FOS"
  call SysFileTree outdir"/app/*signin.py", "s.", "FOS"
  signed = 0
  do i = 1 to s.0
    if s.i~right(10) == "/signin.py" then signed = i
  end
  site = ""
  do i = 1 to a.0
    if a.i~right(7) == "/app.py" then site = a.i
  end
  if site \== "" then do
    folder = site~substr(site~lastPos("/app/python3") + 1)~changestr("/app.py", "")
    N~append("The app has all its lists at one address. It prints the address to open on the same machine:")
    N~append("")
    N~append("```")
    N~append("cd" folder)
    if signed > 0 then do
      parse value firstRole(outdir) with role
      N~append('python3 signin.py add YOURNAME "'role'"')
    end
    N~append("python3 app.py")
    N~append("```")
    N~append("")
    if signed > 0 then do
      N~append("The first command makes the first account; it asks for a password of 12 letters or more. There is no account and no password in the package. `python3 signin.py` shows what else it can do.")
      N~append("")
      N~append("Who may see and do what stands in `scope.py`, and every list asks it, whichever page or program uses it. The log on itself is in `signin.py`, once.")
      N~append("")
      N~append("**Before other people use it over a network:** put a web server with HTTPS before it and set `P42_HTTPS=1`. By itself it answers this machine only.")
      N~append("")
    end
  end
  else if w.0 > 0 then do
    N~append("Each list has a page. Start one; it prints the address to open on the same machine:")
    N~append("")
    N~append("```")
    do i = 1 to w.0
      f = w.i~substr(w.i~lastPos("/app/") + 1)
      if f~pos("/test_") > 0 then iterate
      N~append("python3" f)
    end
    N~append("```")
    N~append("")
  end
  call SysFileTree outdir"/app/oorexx/*app.rex", "x.", "FOS"
  if x.0 > 0 then do
    folder = x.1~substr(x.1~lastPos("/app/oorexx") + 1)~changestr("/app.rex", "")
    N~append("The ooRexx app has ooDialog screens, for a phone and for a desk. It needs an ooRexx with ooDialog:")
    N~append("")
    N~append("```")
    N~append("cd" folder)
    N~append("rexx app.rex")
    N~append("```")
    N~append("")
    if SysFileExists(outdir"/"folder"/signin.cls") then do
      N~append("At its first start it asks who looks after the app. `rexx accounts.rex` makes more accounts and gives a new password to who has forgotten it. Who can open its files needs no log on: keep the folder where other people cannot.")
      N~append("")
    end
    N~append("The width of the screen chooses the layout; `APP_LAYOUT=PHONE` or `DESK` overrules it. For ooRexx on Android, zip what is in that folder, with `RXA-INF/MANIFEST`, to a file whose name ends in `.rxa`, and open it on the phone. The rules of the screens are in `LAYOUT_OODIALOG.md`.")
    N~append("")
  end
  if (","languages",")~pos(",oorexx,") > 0 then do
    N~append("The ooRexx app keeps its lists in files: only one program at a time may use them. The Python app keeps them in a database that several may use at once.")
    N~append("")
  end
  N~append("The tests:" passed~items "programs named `test_...` beside the code. Run them again after every change.")
end
N~append("")
N~append("## Change it")
N~append("")
N~append("- **What the app is** (a value, a limit, a rule, a list): change `explanation.md` and make the call again, into a new folder. Code and tests follow.")
N~append("- **What the sentences cannot say**: change the code in `app/`. A new call does not know of it, so keep such code in files of your own that use the made ones.")
N~append("")
N~append("## The order to do it in")
N~append("")
k = 0
if guard~items > 0 then call step "Settle who may see and do what. Until then it stays on your own machine."
if failed~items > 0 then call step "Mend the tests that fail."
if notes~items > 0 then call step "Put right what was left out: change the sentence it names, and call again."
if chosen~items > 0 then call step "Ask your customer about" chosen~items "decision(s) taken for you."
if plain~items > 0 then call step "Go through" plain~items "sentence(s) not read: remark, new wording, or your own code."
if wishes~items > 0 then call step "Plan the" wishes~items "wish(es) the language cannot say. Write them as files of your own beside the made ones."
if built then call step "Show your customer the running pages."
if broke then call step "Send the package, with `explanation.md` and `ENGINE_FAULT.txt` in it, to who looks after the engine."
else if \built then call step "Write again what the app must do, in the shapes of `PLAYBOOK.md`."
N~append("")
N~append("Made by plan42_statements (starter.rex). Architecture: Tom Dyer. Engine: Claude.")
call put outdir"/NEXT.md", english(N)~toString("L", "0a"x)
address system 'cp "'home'docs/KNOWN_APIS.md" "'outdir'/"; cp "'home'docs/STATEMENTS.md" "'outdir'/PLAYBOOK.md"; find "'outdir'" -name __pycache__ -prune -exec rm -rf {} +'
folder = outdir~strip("T", "/")
top = folder~substr(folder~lastPos("/") + 1)
above = "."
if folder~pos("/") > 0 then above = folder~left(folder~lastPos("/"))
address system 'tar czf "'folder'.tar.gz" -C "'above'" "'top'"'
say "NEXT:" outdir"/NEXT.md"
say "PACKAGE:" folder".tar.gz"
say "BUILT:" built "CHECKS:" checks "FAILED:" failed~items "NOT READ:" notRead~items "CANNOT SAY:" wishes~items + guard~items
if broke then exit 4
if \built then exit 2
if failed~items > 0 then exit 3
exit 0

step:
  parse arg what
  k = k + 1
  N~append(k"." what)
  return

/* the first role of the app, for the first account */
/* "a order" is not English */
::routine english
  use strict arg lines
  code = .false
  do i = 1 to lines~items
    if lines[i]~left(3) == "```" then code = \code
    if code then iterate
    do v over .array~of("a", "e", "i", "o")
      lines[i] = lines[i]~changestr(" a "v, " an "v)~changestr(" A "v, " An "v)
    end
    lines[i] = lines[i]~changestr(" an one", " a one")~changestr(" an once", " a once")
  end
  return lines

::routine firstRole
  use arg outdir
  call SysFileTree outdir"/app/*scope.py", "p.", "FOS"
  do i = 1 to p.0
    f = .stream~new(p.i)
    do line over f~arrayIn
      if line~abbrev("ROLES = ('") then do
        parse var line "('" role "'"
        f~close
        return role
      end
    end
    f~close
  end
  return "user"

::routine section
  use arg N, title, lead, items
  N~append("")
  N~append("##" title)
  N~append("")
  if lead \== "" then do
    N~append(lead)
    N~append("")
  end
  do s over items
    N~append("- "s)
  end

/* .true when a sentence is about who may see or do something */
::routine self_guard
  use arg s
  low = " "s~lower~translate(" ", ",.;:'")~space" "
  low = low~changestr(" a sign in after ", " ")      -- when somebody came, and not who may
  low = low~changestr(" expected to sign in ", " ")~changestr(" given permission ", " ")
  do w over .array~of("log on", "logs on", "log in", "logs in", "logged in", "login", "logon", "sign in", "signs in", "password", "passwords", "permission", "permissions", "admin", "administrator", "ldap", "accounts are kept", "may see", "sees only", "see only", "only see", "only sees", "own orders")
    if low~pos(" "w" ") > 0 then return .true
  end
  /* only, then who: "only the shop owner can ..." */
  who = low~substr(max(1, low~pos(" only ")))
  if low~pos(" only ") > 0 then do w over .array~of("owner", "staff", "me", "manager", "seller")
    at = who~wordPos(w)
    if at < 2 then iterate
    plain = .true
    do k = 2 to at - 1
      if wordPos(who~word(k), "the a shop my store business app") == 0 then plain = .false
    end
    if plain then return .true
  end
  return .false

/* dev54: a line of words: no heading, quote, rule or fence, and not empty */
::routine sentence
  use strict arg line
  s = line~strip
  return s \== "" & s~left(1) \== "#" & s~left(1) \== ">" & s~left(3) \== "---" & s~left(3) \== "```"


/* .true for a line of an essay that the engine is to read */
::routine mark
  use arg line
  s = line~strip
  return s~left(2) == "- " | s~left(2) == "* " | s~left(4) == "e280a2"x || " "

::routine put
  use arg path, text
  s = .stream~new(path)
  s~open("write replace")
  s~charOut(text)
  if \text~endsWith("0a"x) then s~charOut("0a"x)
  s~close

::requires "../src/Plan42KnownApis.cls"
