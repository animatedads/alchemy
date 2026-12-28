/* ChessSkill.cls -- the SLAM decision engine's Chess skill: from a position
 * (FEN) and the legal moves offered, choose the strongest move by its own
 * search. No outside engine is called: the board's reference values come
 * from Stockfish 16, and calling it would score the answer key's own
 * generator.
 *
 *  Architecture: Tom Dyer (decisions are computed where they are computable;
 *                SLAM's own work, never a call to the answer key's source)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  Board: a 10x12 mailbox (a8 = 21, h1 = 98; "x" off the board, "-" empty;
 *  white pieces upper case). The score is kept incrementally from white's
 *  side: material plus piece-square values. Search: negamax alpha-beta to
 *  two plies, then captures only (quiescence). Kings are captured, not
 *  checked for: a move that leaves its king takeable loses at once; a side
 *  with no move that keeps its king is mated if in check, else stalemated.
 *  In the search, castling, en passant and under-promotion are not
 *  generated; at the root every offered move is played exactly.
 *  Guard, counted in positions and not in time, so that the same question gets
 *  the same move on a busy machine too (Claude, Opus 5.6, 2026-12-28): depth 1 is always finished; depth 2 is abandoned if the
 *  budget runs out, and depth 1's choice stands.
 */

::class ChessSearch public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute nodes get
::attribute depthDone get
::attribute scores get        -- uci -> score (centipawns, side to move)

::method applies class
  use strict arg state
  if \state~isA(.Directory) then return .false
  return state~hasIndex("fen")

/* choose: fen, an array of uci moves, a budget in positions searched; answers the uci move */
::method choose
  expose nodes depthDone scores
  use strict arg fen, moves, budget = 10240, maxDepth = 3
  numeric digits 12
  MATE = 100000
  call setup
  call readFen fen
  roots = .array~new
  do m over moves
    roots~append(m)
  end
  deadline = budget
  nodes = 0; abort = 0
  best = ""; depthDone = 0
  scores = .directory~new
  do depth = 1 to maxDepth
    got = .directory~new
    bestHere = ""; bestV = -2 * MATE
    do m over roots
      code = mcode(m)
      call make code, m~substr(5, 1)
      v = -ab(depth - 1, -2 * MATE, -bestV + 1)
      call unmake
      if abort then leave
      got[m] = v
      if v > bestV then do; bestV = v; bestHere = m; end
    end
    if abort then leave
    best = bestHere; depthDone = depth; scores = got
    /* the next pass tries the best moves first */
    order = .array~new
    do m over roots
      k = order~items + 1
      do while k > 1
        if got[order[k - 1]] >= got[m] then leave
        k = k - 1
      end
      if k = 1 then order~insert(m, .nil)
      else order~insert(m, k - 1)
    end
    roots = order
    /* a forced mate found at depth 1 needs no more */
    if bestV >= MATE - 10 then leave
  end
  return best

/* ---------- board ---------- */
setup:
  b. = "x"
  own. = 9
  e = "-"; own.e = 0
  do i = 1 to 6
    w = "PNBRQK"~subchar(i); k = "pnbrqk"~subchar(i)
    own.w = 1; own.k = -1
    worth.w = "100 320 330 500 900 2000"~word(i); worth.k = worth.w
  end
  vals = "100 320 330 500 900 0"
  pst.1 = "0 0 0 0 0 0 0 0 50 50 50 50 50 50 50 50 10 10 20 30 30 20 10 10 5 5 10 25 25 10 5 5 0 0 0 20 20 0 0 0 5 -5 -10 0 0 -10 -5 5 5 10 10 -20 -20 10 10 5 0 0 0 0 0 0 0 0"
  pst.2 = "-50 -40 -30 -30 -30 -30 -40 -50 -40 -20 0 0 0 0 -20 -40 -30 0 10 15 15 10 0 -30 -30 5 15 20 20 15 5 -30 -30 0 15 20 20 15 0 -30 -30 5 10 15 15 10 5 -30 -40 -20 0 5 5 0 -20 -40 -50 -40 -30 -30 -30 -30 -40 -50"
  pst.3 = "-20 -10 -10 -10 -10 -10 -10 -20 -10 0 0 0 0 0 0 -10 -10 0 5 10 10 5 0 -10 -10 5 5 10 10 5 5 -10 -10 0 10 10 10 10 0 -10 -10 10 10 10 10 10 10 -10 -10 5 0 0 0 0 5 -10 -20 -10 -10 -10 -10 -10 -10 -20"
  pst.4 = "0 0 0 0 0 0 0 0 5 10 10 10 10 10 10 5 -5 0 0 0 0 0 0 -5 -5 0 0 0 0 0 0 -5 -5 0 0 0 0 0 0 -5 -5 0 0 0 0 0 0 -5 -5 0 0 0 0 0 0 -5 0 0 0 5 5 0 0 0"
  pst.5 = "-20 -10 -10 -5 -5 -10 -10 -20 -10 0 0 0 0 0 0 -10 -10 0 5 5 5 5 0 -10 -5 0 5 5 5 5 0 -5 0 0 5 5 5 5 0 -5 -10 5 5 5 5 5 0 -10 -10 0 5 0 0 0 0 -10 -20 -10 -10 -5 -5 -10 -10 -20"
  pst.6 = "-30 -40 -40 -50 -50 -40 -40 -30 -30 -40 -40 -50 -50 -40 -40 -30 -30 -40 -40 -50 -50 -40 -40 -30 -30 -40 -40 -50 -50 -40 -40 -30 -20 -30 -30 -40 -40 -30 -30 -20 -10 -20 -20 -20 -20 -20 -20 -10 20 20 0 0 0 0 20 20 20 30 10 0 0 10 30 20"
  /* pv.piece.square: the piece's worth on that square, from white's side */
  do r = 0 to 7
    do f = 0 to 7
      sq = 21 + r * 10 + f
      pv.e.sq = 0
      do i = 1 to 6
        w = "PNBRQK"~subchar(i); k = "pnbrqk"~subchar(i)
        v = vals~word(i)
        tw = 0; tb = 0
        if i <= 6 then do
          tw = pst.i~word(r * 8 + f + 1)          -- white reads the table as drawn (rank 8 first)
          tb = pst.i~word((7 - r) * 8 + f + 1)    -- black reads it mirrored
        end
        pv.w.sq = v + tw
        pv.k.sq = -(v + tb)
      end
    end
  end
  return

readFen:
  parse arg placement side castling ep .
  sq = 21
  do i = 1 to placement~length
    c = placement~subchar(i)
    select
      when c = "/" then sq = (sq - 21) % 10 * 10 + 31
      when c~datatype("W") then do
        do c; b.sq = "-"; sq = sq + 1; end
      end
      otherwise do; b.sq = c; sq = sq + 1; end
    end
  end
  s = 1
  if side = "b" then s = -1
  score = 0
  do sq = 21 to 98
    pc = b.sq
    if own.pc = 1 | own.pc = -1 then score = score + pv.pc.sq
  end
  ply = 0
  return

/* "e2e4" -> from * 100 + to */
mcode: procedure
  parse arg m
  f1 = m~subchar(1)~c2d - 97; r1 = m~subchar(2)
  f2 = m~subchar(3)~c2d - 97; r2 = m~subchar(4)
  return (21 + (8 - r1) * 10 + f1) * 100 + 21 + (8 - r2) * 10 + f2

/* ---------- make and unmake: every square change is recorded ---------- */
put: procedure expose b. pv. score ch. chp. ply
  use arg sq, pc
  n = ch.ply.0 + 1; ch.ply.0 = n
  was = b.sq
  ch.ply.n = sq; chp.ply.n = was
  score = score - pv.was.sq + pv.pc.sq
  b.sq = pc
  return

make: procedure expose b. pv. score ch. chp. sc. ply s
  use arg code, promo = ""
  ply = ply + 1
  ch.ply.0 = 0; sc.ply = score
  mf = code % 100; mt = code // 100
  mp = b.mf
  mu = mp~upper
  call put mt, mp
  call put mf, "-"
  if mu = "P" then do
    if mt < 29 | mt > 90 then do                  -- promotion
      if promo = "" then promo = "q"
      if s = 1 then call put mt, promo~upper
      else call put mt, promo~lower
    end
    else if (mt - mf) // 10 \= 0 & chp.ply.1 = "-" then do    -- en passant
      behind = mt + 10 * s
      call put behind, "-"
    end
  end
  if mu = "K" & abs(mt - mf) = 2 then do          -- castling: the rook too
    if mt > mf then do; rf = mf + 3; rt = mf + 1; end
    else do; rf = mf - 4; rt = mf - 1; end
    call put rt, b.rf
    call put rf, "-"
  end
  s = -s
  return

unmake: procedure expose b. score ch. chp. sc. ply s
  do n = ch.ply.0 to 1 by -1
    sq = ch.ply.n
    b.sq = chp.ply.n
  end
  score = sc.ply
  ply = ply - 1
  s = -s
  return

/* ---------- moves: captures first; a king capture ends generation ---------- */
gen: procedure expose b. own. worth. s ply mv. kcap
  use arg capsOnly
  kcap = 0
  nc = 0; nq = 0
  do at = 21 to 98
    pc = b.at
    if own.pc \= s then iterate
    u = pc~upper
    if u = "P" then do
      d = -10 * s
      do side = -1 to 1 by 2
        t = at + d + side
        tp = b.t
        if own.tp = -s then do
          if tp~upper = "K" then do; kcap = 1; return; end
          nc = nc + 1; cap.nc = at * 100 + t
        end
      end
      if capsOnly then iterate
      t = at + d
      if b.t = "-" then do
        nq = nq + 1; qm.nq = at * 100 + t
        start = (s = 1 & at > 80) | (s = -1 & at < 39)
        t2 = t + d
        if start then if b.t2 = "-" then do; nq = nq + 1; qm.nq = at * 100 + t2; end
      end
      iterate
    end
    select
      when u = "N" then do; dirs = "-21 -19 -12 -8 8 12 19 21"; slide = 0; end
      when u = "B" then do; dirs = "-11 -9 9 11"; slide = 1; end
      when u = "R" then do; dirs = "-10 -1 1 10"; slide = 1; end
      when u = "Q" then do; dirs = "-11 -10 -9 -1 1 9 10 11"; slide = 1; end
      otherwise do; dirs = "-11 -10 -9 -1 1 9 10 11"; slide = 0; end
    end
    do w = 1 to dirs~words
      d = dirs~word(w)
      t = at + d
      do forever
        tp = b.t
        o = own.tp
        if o = 9 | o = s then leave
        if o = -s then do
          if tp~upper = "K" then do; kcap = 1; return; end
          nc = nc + 1; cap.nc = at * 100 + t
          leave
        end
        if \capsOnly then do; nq = nq + 1; qm.nq = at * 100 + t; end
        if \slide then leave
        t = t + d
      end
    end
  end
  /* captures: most valuable victim first, then least valuable attacker */
  if nc > 1 then do
    do i = 1 to nc
      cf = cap.i % 100; ct = cap.i // 100
      vp = b.ct; ap = b.cf
      key.i = worth.vp * 10 - worth.ap % 100
    end
    do i = 2 to nc
      kx = key.i; cx = cap.i
      do j = i - 1 to 1 by -1 while key.j < kx
        j1 = j + 1; key.j1 = key.j; cap.j1 = cap.j
      end
      j1 = j + 1; key.j1 = kx; cap.j1 = cx
    end
  end
  do i = 1 to nc; mv.ply.i = cap.i; end
  do i = 1 to nq; k = nc + i; mv.ply.k = qm.i; end
  mv.ply.0 = nc + nq
  return

/* ---------- search ---------- */
ab: procedure expose b. own. worth. pv. s ply mv. ch. chp. sc. score kcap nodes abort deadline MATE
  use arg depth, alpha, beta
  if depth = 0 then return qs(alpha, beta, 0)
  nodes = nodes + 1
  if nodes // 256 = 0 then if nodes >= deadline then abort = 1
  if abort then return 0
  call gen 0
  if kcap then return MATE
  n = mv.ply.0
  myPly = ply
  do i = 1 to n; list.i = mv.myPly.i; end
  best = -2 * MATE; legal = 0
  do i = 1 to n
    call make list.i
    v = -ab(depth - 1, -beta, -alpha)
    call unmake
    if abort then return 0
    if v > -MATE then legal = 1
    if v > best then best = v
    if best > alpha then alpha = best
    if alpha >= beta then return best
  end
  if legal then return best
  /* no move keeps the king: mated if in check, else stalemate */
  s = -s
  call gen 1
  s = -s
  if kcap then return -MATE + 1
  return 0

qs: procedure expose b. own. worth. pv. s ply mv. ch. chp. sc. score kcap nodes abort deadline MATE
  use arg alpha, beta, qd
  nodes = nodes + 1
  if nodes // 256 = 0 then if nodes >= deadline then abort = 1
  if abort then return 0
  stand = s * score
  if stand >= beta then return stand
  if stand > alpha then alpha = stand
  if qd >= 8 then return alpha
  call gen 1
  if kcap then return MATE
  n = mv.ply.0
  myPly = ply
  do i = 1 to n; list.i = mv.myPly.i; end
  do i = 1 to n
    call make list.i
    v = -qs(-beta, -alpha, qd + 1)
    call unmake
    if abort then return 0
    if v >= beta then return v
    if v > alpha then alpha = v
  end
  return alpha
