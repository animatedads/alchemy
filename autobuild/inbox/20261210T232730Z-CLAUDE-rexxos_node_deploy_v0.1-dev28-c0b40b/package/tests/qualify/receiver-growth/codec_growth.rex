/* codec_growth.rex N: RSS while one receiver codec decodes N transmission envelopes, kept nowhere.  Claude (Opus 5.5). */
parse arg n .
codec = .QueueGraphPayloadCodec~new
mgr = .ObjectQueueManager~new(.nil, codec, 'admin')   /* registers the envelope type, as the handler's manager does */
scodec = .QueueGraphPayloadCodec~new
smgr = .ObjectQueueManager~new(.nil, scodec, 'admin')
p = .Directory~new; p['schema'] = 'x'; p['pad'] = copies('x', 600)
opts = .table~new
do i = 1 to n
  env = .QueueTransmissionEnvelope~new('xfer-'i, 'GRID.MN.T1', 'XMIT.REG', 'pkg-'i, 'GRID.MU.TEST', 'GRID.REG.T1', p, .nil, 0, .true, 'GRID')
  if i = 1 then do; say 'ENVELOPE' env~class~id; end
  bytes = scodec~encode(env)
  back = codec~decode(bytes)
  if i = 1000 then base = rss()
  if i // 2000 = 0 then say 'CODEC i='i 'rss_kb='rss() 'bytes='bytes~length
end
say 'CODEC GROWTH' format((rss() - base) / (n - 1000), , 2) 'kB per decode'
exit
rss: procedure
  s = .stream~new('/proc/self/status'); s~open('read'); v = 0
  do 60; l = s~linein; if l~left(6) = 'VmRSS:' then do; v = l~word(2); leave; end; end
  s~close; return v
::requires 'ObjectQueueChannels.cls'
