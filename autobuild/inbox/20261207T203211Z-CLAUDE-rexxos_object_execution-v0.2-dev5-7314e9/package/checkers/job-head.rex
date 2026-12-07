/* Cluster checkers: one object per legal root move; exact independent minimax.
   Generated with Checkers.cls appended, so the runner can ship one file. */
g = .Checkers~new(3)
state = g~applyMove(g~position, '6,1-5,2')
moves = g~getLegalMoves(state, 'b')
workers = .ClusterArray~new(moves~items, .Candidate)
do depth = 1 to 4
  workers~search(g~encode(state), depth)
  scores = workers~values
  best = -999999; choice = ''; total = 0
  do i = 1 to moves~items
    numeric digits 20
    score = scores[i] % 1000000000 - 100000
    visited = scores[i] // 1000000000
    say 'CANDIDATE' depth i moves[i] score visited
    total += visited
    if score > best then do
      best = score; choice = moves[i]
    end
  end
  say 'BEST' depth choice best total
  if g~chooseBestMove(state, depth) \== choice best total then raise syntax 93.900 array('serial mismatch')
end
say 'rounds' workers~rounds 'digest' workers~digest

::class Candidate inherit ClusterObject
::method init
  use strict arg id
  self~value = 0
::method inputs
  use strict arg encoded, depth
  return .array~new
::method search
  use strict arg encoded, depth
  numeric digits 20
  g = .Checkers~new(depth)
  state = g~decode(encoded)
  moves = g~getLegalMoves(state, 'b')
  parse value g~scoreMove(state, moves[self~id], depth) with score visited
  if visited >= 1000000000 then raise syntax 93.900 array('node counter exceeds encoding')
  self~value = (score + 100000) * 1000000000 + visited
