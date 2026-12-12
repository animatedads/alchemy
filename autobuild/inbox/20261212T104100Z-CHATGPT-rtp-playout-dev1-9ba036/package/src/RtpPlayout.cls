/* RTP narrowband playout. Caller owns clock, source admission and lifecycle.
   Fixed 160 sample/20 ms S16LE frames; no private socket, clock or worker. */
::class RtpPlayout public
::method init
  expose delay window pending started closed expected timestamp due lastNow played concealed skipped rejected
  use strict arg delay=3, window=32
  if \datatype(delay,'W') | \datatype(window,'W') then raise syntax 88.900 array('Invalid playout bounds')
  if delay<1 | delay>10 | window<delay+1 | window>128 then raise syntax 88.900 array('Invalid playout bounds')
  pending=.table~new; started=.false; closed=.false; lastNow=.nil
  expected=0; timestamp=0; due=0
  played=0; concealed=0; skipped=0; rejected=0
::method checkTime private
  expose lastNow
  use strict arg now
  numeric digits 30
  if \datatype(now,'W') then raise syntax 88.900 array('Whole clock microseconds required')
  if lastNow\==.nil then if now<lastNow then raise syntax 88.900 array('Clock moved backwards')
  lastNow=now
::method offer
  expose delay window pending started closed expected timestamp due rejected
  use strict arg seq, stamp, pcm, now
  numeric digits 30
  if closed then return 'CLOSED'
  self~checkTime(now)
  if \datatype(seq,'W') | \datatype(stamp,'W') then return 'INVALID'
  if seq<0 | seq>65535 | stamp<0 | stamp>4294967295 then return 'INVALID'
  if pcm~class\==.String then return 'INVALID'
  if pcm~length\==320 then return 'INVALID'
  seq=seq+0; stamp=stamp+0
  if \started then do
    expected=seq; timestamp=stamp; due=now+delay*20000; started=.true
  end
  offset=(seq-expected+65536)//65536
  if offset>=32768 then do; rejected+=1; return 'LATE'; end
  if offset>=window then do; rejected+=1; return 'WINDOW'; end
  if stamp\==(timestamp+offset*160)//4294967296 then do; rejected+=1; return 'TIMESTAMP'; end
  if now>due+offset*20000 then do; rejected+=1; return 'LATE'; end
  if pending~hasIndex(seq) then do; rejected+=1; return 'DUPLICATE'; end
  pending[seq]=pcm
  return 'ACCEPTED'
::method read
  expose pending started closed expected timestamp due played concealed skipped
  use strict arg now
  numeric digits 30
  if closed then return .nil
  self~checkTime(now)
  if \started then return .nil
  if now<due then return .nil
  missed=(now-due)%20000
  if missed>0 then do
    do key over pending~allIndexes
      if (key-expected+65536)//65536<missed then pending~remove(key)
    end
    expected=(expected+missed)//65536
    timestamp=(timestamp+missed*160)//4294967296
    due+=missed*20000; skipped+=missed
  end
  pcm=pending~remove(expected)
  if pcm==.nil then do
    pcm='00'x~copies(320); kind='CONCEALED'; concealed+=1
  end
  else do; kind='AUDIO'; played+=1; end
  frame=.array~of(kind,expected,timestamp,pcm,due)
  expected=(expected+1)//65536; timestamp=(timestamp+160)//4294967296; due+=20000
  return frame
::method nextDue
  expose started closed due
  if \started | closed then return .nil
  return due
::method stats
  expose pending played concealed skipped rejected
  return .array~of(played,concealed,skipped,rejected,pending~items)
::method close
  expose closed pending
  closed=.true; pending=.table~new
  return .true
