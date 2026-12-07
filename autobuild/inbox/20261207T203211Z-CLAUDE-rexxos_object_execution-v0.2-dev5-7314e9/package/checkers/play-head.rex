/* Interactive cluster game. Seven logical workers; each evaluates a stride
   of the legal root moves, so later positions may have more or fewer moves.
   Source is identical for local and distributed execution. */
g = .Checkers~new(3)
state = g~position
workers = .ClusterArray~new(7, .SearchWorker)
turn = 0
do forever
  say '  1 2 3 4 5 6 7 8'
  do r=1 to 8
    line=r
    do c=1 to 8; line=line state[r,c]; end
    say line
  end
  white = g~getLegalMoves(state,'w')
  if white~items=0 then do; say 'Black wins'; leave; end
  say 'White move (QUIT to finish):'
  input = .input~linein
  if input=='' & .input~state \= 'READY' then leave
  input = input~strip
  if input~upper=='QUIT' then leave
  if \white~hasItem(input) then do; say 'ILLEGAL MOVE' white~makeString('L',', '); iterate; end
  state = g~applyMove(state,input)
  moves = g~getLegalMoves(state,'b')
  if moves~items=0 then do; say 'White wins'; leave; end
  workers~search(g~encode(state),3)
  best=-999999; index=0
  numeric digits 20
  do v over workers~values
    score=v%1000000-1000000
    i=v//1000000
    if i=0 then iterate
    if score>best | (score=best & i<index) then do; best=score; index=i; end
  end
  if index=0 then raise syntax 93.900 array('No result for legal position')
  turn += 1
  say 'BLACK' turn moves[index] best
  state=g~applyMove(state,moves[index])
end
say 'rounds' workers~rounds 'digest' workers~digest

::class SearchWorker inherit ClusterObject
::method init
  use strict arg id
  self~value=0
::method inputs
  use strict arg encoded, depth
  return .array~new
::method search
  use strict arg encoded, depth
  numeric digits 20
  g=.Checkers~new(depth); state=g~decode(encoded); moves=g~getLegalMoves(state,'b')
  if moves~items>=1000000 then raise syntax 93.900 array('Too many root moves')
  best=-999999; index=0
  do i=self~id to moves~items by self~population
    parse value g~scoreMove(state,moves[i],depth) with score .
    if score>best then do; best=score; index=i; end
  end
  self~value=(best+1000000)*1000000+index
