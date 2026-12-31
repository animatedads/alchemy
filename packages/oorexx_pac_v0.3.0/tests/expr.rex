/* expr.rex FILE - random expressions, compared with Node's answers           */
parse arg file .
parse source . . me
dir = me~left(me~lastPos("/"))"data/"
same = 0; wrong = 0; refused = 0; other = 0
do line over .stream~new(dir || file)~makeArray
  parse var line e "09"x want
  if e == "" then iterate
  r = .PacTry~run("function FindProxyForURL(url, host) { var m; alert(" || e || "); return 'DIRECT'; }")
  if r[1] then do
    if r[3]~alerts[1] == want then same += 1
    else do
      wrong += 1
      if wrong <= 10 then say "  WRONG" e "Node:" want "pac.cls:" r[3]~alerts[1]
    end
  end
  else if r[2]~abbrev("PAC-") then refused += 1
  else do
    other += 1
    if other <= 10 then say "  OTHER" e r[2]
  end
end
say "EXPR" file "same" same "refused" refused "wrong" wrong "other errors" other
exit wrong + other > 0
::requires "lib.cls"
