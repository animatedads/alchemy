/* Independent unpruned minimax oracle and English draughts rule fixtures. */
g = .Checkers~new(4)
s = g~position
call check g~getLegalMoves(s,'w')~items = 7, 'opening white legal moves'
call check g~getLegalMoves(s,'b')~items = 7, 'opening black legal moves'
call check g~encode(g~decode(g~encode(s))) == g~encode(s), 'board serialization round trip'
empty = copies('.',64)
s = g~decode(empty); s[3,2]='b'; s[4,3]='w'; s[6,5]='w'; s[3,8]='b'
m = g~getLegalMoves(s,'b')
call check m~items=1 & m[1]=='3,2-5,4-7,6', 'mandatory complete multi-capture; no quiet moves'
t = g~applyMove(s,m[1]); call check t[7,6]=='b' & t[4,3]=='.' & t[6,5]=='.', 'multi-capture removes both victims'
call check s[3,2]=='b' & s[4,3]=='w', 'applyMove leaves original state unchanged'
s = g~decode(empty); s[6,1]='b'; s[7,2]='w'; s[7,4]='w'
m = g~getLegalMoves(s,'b'); call check m~items=1 & m[1]=='6,1-8,3', 'crowning ends capture turn'
t = g~applyMove(s,m[1]); call check t[8,3]=='B' & t[7,4]=='w', 'crown and keep uncaptured piece'
s = g~decode(empty); s[5,4]='B'; s[4,3]='w'
m = g~getLegalMoves(s,'b'); call check m~items=1 & m[1]=='5,4-3,2', 'king captures backwards'
s = g~decode(empty); s[3,2]='b'; s[4,3]='w'
parse value g~scoreMove(s,'3,2-5,4',1) with score .
call check score=10000, 'terminal win at depth horizon'
s = g~applyMove(g~position,'6,1-5,2')
do d=1 to 4
  moves=g~getLegalMoves(s,'b'); best=-999999; chosen=''
  do m over moves
    parse value g~scoreMove(s,m,d) with score .
    v=oracle(g,g~applyMove(s,m),d-1,'w')
    call check score=v, 'exact alpha-beta vs exhaustive depth' d m
    if v>best then do; best=v; chosen=m; end
  end
  parse value g~chooseBestMove(s,d) with m score .
  call check m==chosen & score=best, 'root chooses exact deterministic optimum depth' d
end
s=g~decode('.b.b.b.bw.b.b.b......b.bb.................w.w.w....w.w.ww.w.w.w.')
parse value g~scoreMove(s,'3,8-4,7',2) with exact .
bound=g~minimax(g~applyMove(s,'3,8-4,7'),1,-130,999999,.false)
call check bound=-130 & exact=-135, 'reproduced false root tie: bound -130 is not exact -135'
say 'PASS all rule and search assertions'
exit 0
check: procedure
  use arg ok,label
  if \ok then do; say 'FAIL' label; exit 1; end
  say 'PASS' label
  return
oracle: procedure
  use arg g,s,d,side
  m=g~getLegalMoves(s,side)
  if m~items=0 then do
    if side=='b' then return -10000-d
    return 10000+d
  end
  if d=0 then return g~evaluate(s)
  if side=='b' then do
    val=-999999
    do x over m; val=max(val,oracle(g,g~applyMove(s,x),d-1,'w')); end
  end
  else do
    val=999999
    do x over m; val=min(val,oracle(g,g~applyMove(s,x),d-1,'b')); end
  end
  return val
::requires '../../checkers/Checkers.cls'
