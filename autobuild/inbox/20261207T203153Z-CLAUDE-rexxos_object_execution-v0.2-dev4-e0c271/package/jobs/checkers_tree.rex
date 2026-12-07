/* checkers_tree.rex [opening [depth [SEQUENTIAL]]]
   Black's best reply to a White opening, searched to a fixed depth.
   The search tree is split min(2, depth) plies down (Black reply, White answer);
   every resulting line is a ClusterObject searched wherever the cluster puts it.
   The main program then does the top two plies of minimax itself.
   SEQUENTIAL runs the engine's own single alpha-beta search instead (the check).

   Engine (CheckersEngine): Gemini (minimax + alpha-beta), with two crash fixes and
   a deterministic first-best tie-break by Claude (Opus 5.5).
   Distribution: Claude (Opus 5.5). Architecture: Tom Dyer.
   dev4 (Claude (Opus 5.5)): ChatGPT's dev3 engine fixes adopted here too: every
   root move gets its own full window (exact root scores); a position with no
   legal move is scored as terminal before the depth limit; depth <= 0 is a leaf;
   at depth 1 the split is one ply. Depth must be a whole number of at least 1. */
parse arg opening depth mode .
if opening = '' then opening = '6,1-5,2'
if depth = '' then depth = 9
if \datatype(depth, 'W') then raise syntax 93.900 array('depth must be a whole number of at least 1:' depth)
if depth < 1 then raise syntax 93.900 array('depth must be a whole number of at least 1:' depth)
engine = .CheckersEngine~new

if translate(mode) = 'SEQUENTIAL' then do
  parse value engine~bestReply(opening, depth) with move score
  say 'SEQUENTIAL Black plays' move 'eval' score 'depth' depth
  exit
end

frontier = engine~frontier(opening, depth)
say 'White opened' opening'; searching' frontier~items 'lines to depth' depth
lines = .ClusterArray~new(frontier~items, .Line)
lines~search(opening, depth)
parse value engine~decide(frontier, lines~values) with move score
say 'DISTRIBUTED Black plays' move 'eval' score 'depth' depth 'digest' lines~digest

::class Line inherit ClusterObject
::method init
  use strict arg id
  self~value = 0
::method search
  use strict arg opening, depth
  engine = .CheckersEngine~new
  parse value engine~frontier(opening, depth)[self~id] with blackMove whiteMove
  state = engine~applyMove(engine~applyMove(engine~startBoard, opening), blackMove)
  if whiteMove == '=' then                                      -- depth 1: one ply
    self~value = engine~minimax(state, depth - 1, -999999, 999999, .false)
  else if whiteMove == '-' then self~value = 10000 + depth - 1 -- White has no answer
  else do
    state = engine~applyMove(state, whiteMove)
    self~value = engine~minimax(state, depth - 2, -999999, 999999, .true)
  end

::class CheckersEngine
::method startBoard
  board = .Array~new(8, 8)
  do r = 1 to 8
    do c = 1 to 8
      board[r, c] = "."
      if (r + c) // 2 = 1 then do
        if r <= 3 then board[r, c] = "b"
        if r >= 6 then board[r, c] = "w"
      end
    end
  end
  return board

::method frontier                 -- "blackMove whiteMove" lines min(2, depth) plies below the opening
  use strict arg opening, depth=2
  out = .array~new
  afterOpening = self~applyMove(self~startBoard, opening)
  do bm over self~getLegalMoves(afterOpening, "b")
    if depth < 2 then do                    -- '=' marks a one-ply line
      out~append(bm '=')
      iterate
    end
    afterBlack = self~applyMove(afterOpening, bm)
    answers = self~getLegalMoves(afterBlack, "w")
    if answers~items = 0 then out~append(bm '-')
    do wm over answers
      out~append(bm wm)
    end
  end
  return out

::method decide                   -- White minimises over its answers, Black maximises; first best wins
  use strict arg frontier, scores
  best = ''; bestScore = -999999
  i = 1
  do while i <= frontier~items
    bm = word(frontier[i], 1)
    worst = 999999
    do while i <= frontier~items
      if word(frontier[i], 1) \== bm then leave
      worst = min(worst, scores[i])
      i = i + 1
    end
    if worst > bestScore then do
      best = bm; bestScore = worst
    end
  end
  return best bestScore

::method bestReply                -- Gemini's chooseBestMove, first-best instead of random
  use strict arg opening, depth
  state = self~applyMove(self~startBoard, opening)
  bestScore = -999999; best = ''
  do m over self~getLegalMoves(state, "b")   -- own full window: an exact score per root move
    score = self~minimax(self~applyMove(state, m), depth - 1, -999999, 999999, .false)
    if score > bestScore then do
      bestScore = score; best = m
    end
  end
  return best bestScore

::method minimax
  use strict arg state, depth, alpha, beta, isMaximizing
  side = "w"
  if isMaximizing then side = "b"
  moves = self~getLegalMoves(state, side)
  if moves~items = 0 then do               -- terminal before the depth limit
    if isMaximizing then return -10000 - max(depth, 0)
    else return 10000 + max(depth, 0)
  end
  if depth <= 0 then return self~evaluate(state)
  if isMaximizing then do
    maxEval = -999999
    do m over moves
      eval = self~minimax(self~applyMove(state, m), depth - 1, alpha, beta, .false)
      maxEval = max(maxEval, eval)
      alpha = max(alpha, eval)
      if beta <= alpha then leave
    end
    return maxEval
  end
  minEval = 999999
  do m over moves
    eval = self~minimax(self~applyMove(state, m), depth - 1, alpha, beta, .true)
    minEval = min(minEval, eval)
    beta = min(beta, eval)
    if beta <= alpha then leave
  end
  return minEval

::method evaluate
  use strict arg state
  score = 0
  do r = 1 to 8
    do c = 1 to 8
      p = state[r, c]
      if p = "." then iterate
      select
        when p == "b" then do
          val = 100 + ((r - 1) * 5)
          if r = 1 then val += 15
          if c = 1 | c = 8 then val += 5
          score += val
        end
        when p == "B" then do
          val = 175
          if r >= 3 & r <= 6 & c >= 3 & c <= 6 then val += 15
          score += val
        end
        when p == "w" then do
          val = 100 + ((8 - r) * 5)
          if r = 8 then val += 15
          if c = 1 | c = 8 then val += 5
          score -= val
        end
        when p == "W" then do
          val = 175
          if r >= 3 & r <= 6 & c >= 3 & c <= 6 then val += 15
          score -= val
        end
        otherwise nop
      end
    end
  end
  return score

::method getLegalMoves
  use strict arg state, side
  jumps = .Array~new
  steps = .Array~new
  do r = 1 to 8
    do c = 1 to 8
      p = state[r, c]
      if p~lower \= side then iterate
      do j over self~findJumps(r, c, p, state, r","c)
        jumps~append(j)
      end
      if jumps~items = 0 then do
        do d over self~getDirs(p)
          parse var d dr dc
          nr = r + dr; nc = c + dc
          if self~inBounds(nr, nc) then     /* fix: Rexx '&' does not short-circuit */
            if state[nr, nc] = "." then steps~append(r","c"-"nr","nc)
        end
      end
    end
  end
  if jumps~items > 0 then return jumps
  return steps

::method findJumps
  use strict arg r, c, piece, curBoard, path
  results = .Array~new
  side = piece~lower
  do d over self~getDirs(piece)
    parse var d dr dc
    mr = r + dr; mc = c + dc
    lr = r + (dr * 2); lc = c + (dc * 2)
    if self~inBounds(lr, lc) then do
      mid = curBoard[mr, mc]
      if mid \= "." & mid~lower \= side & curBoard[lr, lc] = "." then do
        nextBoard = curBoard~copy
        nextBoard[r, c] = "."
        nextBoard[mr, mc] = "."
        nextPiece = self~promoteIfEnd(lr, piece)
        nextBoard[lr, lc] = nextPiece
        nextPath = path"-"lr","lc
        if nextPiece \= piece then subJumps = .Array~new
        else subJumps = self~findJumps(lr, lc, nextPiece, nextBoard, nextPath)
        if subJumps~items = 0 then results~append(nextPath)
        else do sj over subJumps
          results~append(sj)
        end
      end
    end
  end
  return results

::method applyMove
  use strict arg state, moveStr
  nextState = state~copy
  coords = moveStr~makeArray("-")
  do i = 1 to coords~items - 1
    parse value coords[i] with r1 "," c1
    parse value coords[i + 1] with r2 "," c2
    piece = nextState[r1, c1]
    nextState[r1, c1] = "."
    if abs(r2 - r1) = 2 then nextState[(r1 + r2) % 2, (c1 + c2) % 2] = "."
    nextState[r2, c2] = self~promoteIfEnd(r2, piece)
  end
  return nextState

::method getDirs
  use strict arg piece
  if piece == "b" then return .Array~of("1 -1", "1 1")
  if piece == "w" then return .Array~of("-1 -1", "-1 1")
  return .Array~of("1 -1", "1 1", "-1 -1", "-1 1")

::method promoteIfEnd
  use strict arg row, piece
  if piece == "b" & row = 8 then return "B"
  if piece == "w" & row = 1 then return "W"
  return piece

::method inBounds
  use strict arg r, c
  return (r >= 1 & r <= 8 & c >= 1 & c <= 8)
