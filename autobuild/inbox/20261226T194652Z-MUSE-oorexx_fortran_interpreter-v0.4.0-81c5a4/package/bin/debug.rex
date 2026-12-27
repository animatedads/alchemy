/* bin/debug.rex — cornerman-style step-through for Fortran
 * s step | b back | g N go to step N | e finish
 * v variables | w NAME who wrote it | p output | q quit
 */
::requires "FtSession.cls"

parse arg file .
if file = "" | \SysFileExists(file) then do
  say "usage: rexx bin/debug.rex FILE.f"
  exit 2
end

source = charin(file, 1, chars(file))
s = .FtSession~new(source)
say "Fortran debugger (journal replay) — cornerman ready"
say "s step | b back | g N go to | e end | v vars | w NAME writes | p output | q quit"
call show s~goTo(1)

do forever
  call charout , "fdbg> "
  if lines() = 0 then leave
  parse pull c x
  c = c~lower; x = x~strip
  select
    when c == "q" then leave
    when c == "s" then call show s~step
    when c == "b" then call show s~back
    when c == "e" then call show s~finish
    when c == "g" & x~datatype("W") then call show s~goTo(x)
    when c == "v" then do
      vars = s~variables
      do k over vars~allIndexes
        say "  " k "=" vars[k]
      end
    end
    when c == "w" then do
      ws = s~writes(x)
      do w over ws
        say "step" w[1] w[2] "from" w[3] "to" w[4]
      end
    end
    when c == "p" then call charout , s~result["output"]
    otherwise say "not understood:" c
  end
end
exit 0

show:
  use arg r
  if r == .nil then return
  say "step" r["steps"] ":" r["outcome"] r["what"]
  return
