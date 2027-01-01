/* signin_mutants.rex -- the derived tests of the ooRexx log on and of its screens find a broken guard.

     rexx tests/signin_mutants.rex APPFOLDER WORKFOLDER     (derived from examples/guarded_shop.p42)

   Each guard of signin.cls and screen_model.cls is broken in turn, in a copy; test_screens.rex
   must fail each time.  A test that passes with a broken guard would prove nothing.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 Jan 2027. */
parse arg app work .
B = .array~new
B~append(.array~of("signin.cls", 'if a["wrong"] >= self~TRIES then do', 'if .false then do'))
B~append(.array~of("signin.cls", 'a["wrong"] = a["wrong"] + 1', 'nop'))
B~append(.array~of("signin.cls", 'if a == .nil | waits | \right then return .nil', 'if a == .nil | \right then return .nil'))
B~append(.array~of("signin.cls", 'if a == .nil | waits | \right then return .nil', 'if a == .nil | waits then return .nil'))
B~append(.array~of("signin.cls", 'if \a["on"] then return .nil', 'nop'))
B~append(.array~of("signin.cls", 'if person == .nil then return .nil', 'if person == .nil then person = .Person~new(name, a["role"], a["number"])'))
B~append(.array~of("signin.cls", 'if store~closed(a["number"]) \== "" then return .nil', 'nop'))
B~append(.array~of("signin.cls", 'if password~length < self~SHORTEST | password~length > self~LONGEST then', 'if .false then'))
B~append(.array~of("signin.cls", 'if seen~items < 4 | self~plain(password) == a["name"] then', 'if .false then'))
B~append(.array~of("signin.cls", 'if \rules["signUp"]~hasIndex(role) | directory \== .nil then', 'if .false then'))
B~append(.array~of("signin.cls", 'self~enter(trial, password)', 'nop'))
B~append(.array~of("signin.cls", 'a["key"] = self~derive(password, a["salt"], rounds)', 'a["key"] = password'))
B~append(.array~of("signin.cls", 'a["salt"] = self~random(16)', 'a["salt"] = "00"~copies(16)'))
B~append(.array~of("signin.cls", 'right = password \== "" & answer~ok', 'right = .true'))
B~append(.array~of("signin.cls", 'right = password \== "" & answer~ok', 'right = answer~ok'))
B~append(.array~of("signin.cls", 'if self~logOn(name, now) == .nil then raise', 'if .false then raise'))
B~append(.array~of("signin.cls", 'if directory \== .nil then raise', 'if .false then raise'))
B~append(.array~of("signin.cls", 'if \rules["roles"]~hasItem(role) then raise', 'if .false then raise'))
M = "screen_model.cls"
do line over .stream~new(app"/"M)~arrayIn
  /* whether a button, a page or a form may be there is asked of the list of this person */
  if line~pos("~may(") > 0 & line~strip~left(2) \== "/*" then B~append(.array~of(M, line~strip, without(line~strip)))
end
lived = 0
do one over B
  copy = work"/mutant_screens"
  address system "rm -rf" copy "&& cp -r" app copy
  s = .stream~new(copy"/"one[1])
  text = s~charIn(1, s~chars)
  s~close
  if text~pos(one[2]) == 0 then do
    say "NOT FOUND" one[1] "has no longer:" one[2]
    lived = lived + 1
    iterate
  end
  s = .stream~new(copy"/"one[1])
  s~open("write replace")
  s~charOut(text~changestr(one[2], one[3]))
  s~close
  address system "cd" copy "&& rexx test_screens.rex" with output stem q. error stem e.
  if rc == 0 then do
    say "NOT FOUND" one[1]":" one[2] "==>" one[3]
    lived = lived + 1
  end
end
say B~items "broken guards," lived "not found"
exit lived > 0

/* the same line, and everything may be done */
without: procedure
  parse arg line
  out = ""
  do while line~pos("~may(") > 0
    at = line~pos("~may(")
    start = at
    do while start > 1
      if verify(line~substr(start - 1, 1), xrange("alnum") || "~[]") > 0 then leave
      start = start - 1
    end
    stop = line~pos(")", at)
    out = out || line~left(start - 1)".true"
    line = line~substr(stop + 1)
  end
  return (out || line)~changestr("\.true", ".false")
