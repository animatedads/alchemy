/* access.rex: all files, contacts and the place: what the app may use now, and how to change it.
   Each is optional.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
do name over .array~of("FILES", "CONTACTS", "LOCATION", "LOCATION_FINE")
  a = .Access~of(name)
  say name~left(14) a~state
  if \a~granted then say "   " a~answer a~howToFix
end
say
say "Type a name to ask for it (FILES, CONTACTS, LOCATION, LOCATION_FINE), SHOW to use"
say "what is allowed, or press Enter to end."
do forever
  parse upper pull line
  line = line~strip
  select
    when line == "" then leave
    when line == "SHOW" then do
      found = .Contacts~find( , 5)
      if found~ok then do
        say "Contacts:" found~items~items "(of the first 5)"
        do c over found~items; say "  " c["NAME"] c["PHONES"]~makeString("L", ", "); end
      end
      else say found~answer found~howToFix
      here = .Place~now( , 10)
      if here~ok then say "Here:" here~latitude here~longitude "within" here~accuracy "m," here~age "s ago, by" here~source
      else say here~answer here~howToFix
      say "Shared folders:" .Access~folders~makeString("L", "  ")
    end
    when "FILES CONTACTS LOCATION LOCATION_FINE"~wordPos(line) > 0 & line~words == 1 then do
      a = .Access~of(line)~request
      say line a~state
      if \a~granted then say a~answer a~howToFix
    end
    otherwise say "Not one of them."
  end
end
::requires "access.cls"
