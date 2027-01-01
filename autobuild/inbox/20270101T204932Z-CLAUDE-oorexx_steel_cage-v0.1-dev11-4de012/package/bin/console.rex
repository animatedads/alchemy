/* console.rex MODEL-OR-MATCH FOLDER - NAME: what is typed there | cut NAME | mend NAME | spoil NAME fault | rematch [n] | judge | quit
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg file root; m = .nil
if file~right(6) == ".match" then do; m = .Match~new(file, root); c = m~cage; say m~call; end; else c = .SteelCage~fromFile(file, root)
say "The cage is shut. NAME: line | cut NAME | mend NAME | spoil NAME fault | rematch [n] | judge | quit"
do while lines() > 0
  call charOut , "cage> "; parse pull l; if l~word(1)~lower == "quit" then leave; if l~strip \== "" then call one l
end
exit 0
one: procedure expose m c
  parse arg l; w = l~word(1)~lower; signal on syntax name wrong
  select
    when w == "rematch" then do; n = l~word(2); if m \== .nil & n == "" then say m~rematch; else do; if n == "" then n = c~steps~items; say c~rematch(n); end; end
    when w == "judge" then if m == .nil then say "There is nothing to judge in a model; open a match."; else do; say m~judge; do x over m~lines; say "  " x; end; end
    otherwise if m == .nil then say c~do(l); else say m~do(l)
  end
  return
wrong: say "steel cage:" condition("O")~message; return
::requires "Match.cls"
