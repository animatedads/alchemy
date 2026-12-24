/* Architecture Tom Dyer; implementation ChatGPT.
 * Lossless compact carrier representation of an existing QFXTP record.
 * Authentication and encryption still use the exact original QFXTP fields.
 * Only for explicitly commissioned queue.transport.compact service. */
::class QueueXtpCompactFrame public
::constant LIMIT 49152
::constant STREAM_LIMIT 1048576
::method pack class
  use strict arg legacy,limit=49152
  if limit\=self~LIMIT & limit\=self~STREAM_LIMIT then return .nil
  if \legacy~isA(.String) then return .nil
  if legacy~length>limit*4+1024 then return .nil
  if legacy~left(16)=='UNAUTHENTICATED:' then do
    if legacy~length>128 then return .nil
    return 'QFXE1'||legacy
  end
  row=.QueueRecordCodec~decode(legacy)
  if row==.nil then return .nil
  if row~items\=12 then return .nil
  if row[1]\=='QFXTP' | row[2]\=='queue.transport/2' then return .nil
  if row[3]\=='REQ' & row[3]\=='RESP' then return .nil
  fields=.array~new
  do i=2 to 12; fields~append(row[i]); end
  if .QueueRecordCodec~encode('QFXTP',fields)\==legacy then return .nil
  out=.mutablebuffer~new('QFXC1')
  do i=2 to 12
    field=row[i]
    if i=11 | i=12 then do
      if field~length//2\=0 | verify(field,'0123456789abcdef')\=0 then return .nil
      if i=12 & field~length\=128 then return .nil
      field=x2c(field)
    end
    if out~length+4+field~length>limit then return .nil
    out~append(d2c(field~length,4)||field)
  end
  return out~string
::method unpack class
  numeric digits 20
  use strict arg compact,limit=49152
  if limit\=self~LIMIT & limit\=self~STREAM_LIMIT then return .nil
  if \compact~isA(.String) then return .nil
  if compact~length>limit then return .nil
  if compact~left(5)=='QFXE1' then do
    plain=compact~substr(6)
    if plain~length>128 | plain~left(16)\=='UNAUTHENTICATED:' then return .nil
    return plain
  end
  if compact~left(5)\=='QFXC1' then return .nil
  fields=.array~new; pos=6
  do i=2 to 12
    if pos+3>compact~length then return .nil
    n=c2d(compact~substr(pos,4)); pos+=4
    if n>compact~length-pos+1 then return .nil
    if n=0 then field=''
    else field=compact~substr(pos,n)
    pos+=n
    if i=11 | i=12 then field=c2x(field)~lower
    fields~append(field)
  end
  if pos\=compact~length+1 then return .nil
  legacy=.QueueRecordCodec~encode('QFXTP',fields)
  if self~pack(legacy,limit)\==compact then return .nil
  return legacy
::requires 'ObjectQueueFabric.cls'
