/* Checkers Engine in ooRexx with Minimax + Alpha-Beta Pruning
   Written by Gemini. Two fixes by Claude (Opus 5.5), marked inline:
   1. getLegalMoves: Rexx '&' does not short-circuit, so state[0, c] was indexed
      on the first move and the program died with Error 93.924.
   2. playLoop: at end of input it looped on "ILLEGAL MOVE" forever.         */
parse arg depth .
if depth = "" | \datatype(depth, "W") then depth = 5

game = .Checkers~new(depth)
game~playLoop
exit

::CLASS Checkers
::METHOD init
  expose board maxDepth
  use strict arg maxDepth
  board = .Array~new(8, 8)
  do r = 1 to 8
    do c = 1 to 8
      board[r, c] = "."
      if (r + c) // 2 = 1 then do
        if r <= 3 then board[r, c] = "b"   /* ooRexx plays Black (Maximizer) */
        if r >= 6 then board[r, c] = "w"   /* LLM plays White (Minimizer) */
      end
    end
  end

::METHOD playLoop
  expose board maxDepth
  say "ooRexx Checkers initialized (Search Depth:" maxDepth "plies)"
  loop
    self~printBoard
    
    /* 1. LLM Turn (White: 'w' / 'W') */
    wMoves = self~getLegalMoves(board, "w")
    if wMoves~items = 0 then do
      say "GAME OVER: White has no moves. Black wins."
      leave
    end
    
    say "LLM (White) move (e.g., 6,1-5,2):"
    parse pull input
    input = input~strip
    if input == "" & lines() = 0 then do     /* end of input: stop, don't spin */
      say "No more input. Game abandoned."
      leave
    end
    if input~upper = "QUIT" then leave
    
    if \wMoves~hasItem(input) then do
      say "ILLEGAL MOVE. Legal moves: " wMoves~toString("L", ", ")
      iterate
    end
    board = self~applyMove(board, input)
    
    /* 2. ooRexx Turn (Black: 'b' / 'B') */
    bMoves = self~getLegalMoves(board, "b")
    if bMoves~items = 0 then do
      self~printBoard
      say "GAME OVER: Black has no moves. White wins."
      leave
    end
    
    parse value self~chooseBestMove(board, maxDepth) with bestMove bestScore nodes
    say "OOREXX (Black) plays:" bestMove "(Eval:" bestScore "| Nodes:" nodes")"
    board = self~applyMove(board, bestMove)
  end

::METHOD chooseBestMove
  expose nodesSearched
  use strict arg state, depth
  nodesSearched = 0
  moves = self~getLegalMoves(state, "b")
  
  /* Fast path if forced single move */
  if moves~items = 1 then return moves[1] "FORCED 1"
  
  bestScore = -999999
  bestMoves = .Array~new
  alpha = -999999
  beta  =  999999
  
  do m over moves
    nextState = self~applyMove(state, m)
    score = self~minimax(nextState, depth - 1, alpha, beta, .false)
    if score > bestScore then do
      bestScore = score
      bestMoves = .Array~of(m)
    end
    else if score = bestScore then
      bestMoves~append(m)
      
    alpha = max(alpha, bestScore)
  end
  
  /* Break ties randomly so play isn't completely deterministic */
  chosen = bestMoves[random(1, bestMoves~items)]
  return chosen bestScore nodesSearched

::METHOD minimax
  expose nodesSearched
  use strict arg state, depth, alpha, beta, isMaximizing
  nodesSearched += 1
  
  if depth = 0 then return self~evaluate(state)
  
  side = "w"
  if isMaximizing then side = "b"
  moves = self~getLegalMoves(state, side)
  
  /* Terminal state check: no legal moves means loss for current side */
  if moves~items = 0 then do
    if isMaximizing then return -10000 - depth  /* Prefer delaying a loss */
    else return 10000 + depth                 /* Prefer faster wins */
  end
  
  if isMaximizing then do
    maxEval = -999999
    do m over moves
      nextState = self~applyMove(state, m)
      eval = self~minimax(nextState, depth - 1, alpha, beta, .false)
      maxEval = max(maxEval, eval)
      alpha = max(alpha, eval)
      if beta <= alpha then leave  /* Beta cutoff */
    end
    return maxEval
  end
  else do
    minEval = 999999
    do m over moves
      nextState = self~applyMove(state, m)
      eval = self~minimax(nextState, depth - 1, alpha, beta, .true)
      minEval = min(minEval, eval)
      beta = min(beta, eval)
      if beta <= alpha then leave  /* Alpha cutoff */
    end
    return minEval
  end

::METHOD evaluate
  /* Static heuristic from Black's perspective (+ is good for Black, - for White) */
  use strict arg state
  score = 0
  do r = 1 to 8
    do c = 1 to 8
      p = state[r, c]
      if p = "." then iterate
      
      select
        when p = "b" then do
          /* Base piece (100) + advancement bonus + back-row guard bonus */
          val = 100 + ((r - 1) * 5)
          if r = 1 then val += 15
          if c = 1 | c = 8 then val += 5
          score += val
        end
        when p = "B" then do
          /* King (175) + center control bonus */
          val = 175
          if r >= 3 & r <= 6 & c >= 3 & c <= 6 then val += 15
          score += val
        end
        when p = "w" then do
          val = 100 + ((8 - r) * 5)
          if r = 8 then val += 15
          if c = 1 | c = 8 then val += 5
          score -= val
        end
        when p = "W" then do
          val = 175
          if r >= 3 & r <= 6 & c >= 3 & c <= 6 then val += 15
          score -= val
        end
        otherwise nop
      end
    end
  end
  return score

::METHOD getLegalMoves
  use strict arg state, side
  jumps = .Array~new
  steps = .Array~new
  
  do r = 1 to 8
    do c = 1 to 8
      p = state[r, c]
      if p~lower \= side then iterate
      
      pJumps = self~findJumps(r, c, p, state, r","c)
      do j over pJumps
        jumps~append(j)
      end
      
      if jumps~items = 0 then do
        dirs = self~getDirs(p)
        do d over dirs
          parse var d dr dc
          nr = r + dr; nc = c + dc
          if self~inBounds(nr, nc) then     /* Rexx '&' does not short-circuit */
            if state[nr, nc] = "." then steps~append(r","c"-"nr","nc)
        end
      end
    end
  end
  
  if jumps~items > 0 then return jumps
  return steps

::METHOD findJumps
  use strict arg r, c, piece, curBoard, path
  results = .Array~new
  dirs = self~getDirs(piece)
  side = piece~lower
  
  do d over dirs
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
        
        if nextPiece \= piece then
          subJumps = .Array~new
        else
          subJumps = self~findJumps(lr, lc, nextPiece, nextBoard, nextPath)
          
        if subJumps~items = 0 then
          results~append(nextPath)
        else do sj over subJumps
          results~append(sj)
        end
      end
    end
  end
  return results

::METHOD applyMove
  use strict arg state, moveStr
  nextState = state~copy
  coords = moveStr~makeArray("-")
  do i = 1 to coords~items - 1
    parse value coords[i] with r1 "," c1
    parse value coords[i + 1] with r2 "," c2
    piece = nextState[r1, c1]
    nextState[r1, c1] = "."
    
    if abs(r2 - r1) = 2 then do
      mr = (r1 + r2) % 2
      mc = (c1 + c2) % 2
      nextState[mr, mc] = "."
    end
    
    nextState[r2, c2] = self~promoteIfEnd(r2, piece)
  end
  return nextState

::METHOD getDirs
  use strict arg piece
  if piece = "b" then return .Array~of("1 -1", "1 1")
  if piece = "w" then return .Array~of("-1 -1", "-1 1")
  return .Array~of("1 -1", "1 1", "-1 -1", "-1 1")

::METHOD promoteIfEnd
  use strict arg row, piece
  if piece = "b" & row = 8 then return "B"
  if piece = "w" & row = 1 then return "W"
  return piece

::METHOD inBounds
  use strict arg r, c
  return (r >= 1 & r <= 8 & c >= 1 & c <= 8)

::METHOD printBoard
  expose board
  say ""
  say "  1 2 3 4 5 6 7 8"
  do r = 1 to 8
    line = r ""
    do c = 1 to 8
      line ||= board[r, c] ""
    end
    say line
  end
  say ""
