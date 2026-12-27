/* Replay detached, unescaped 3270 host records as hex, one per line.
 * No live connection, no AID, no network and no unsupported capabilities.
 * Output is the native graphics plane as PPM; optional PS plane as PBM. */
parse arg input output psout textout
if input="" | output="" then do
  say "Usage: rexx gddm_screen_replay.rex host.hex screen.ppm [symbols.pbm] [text.txt]"
  exit 2
end
if input=output | (psout<>"" & (psout=input | psout=output)) | (textout<>"" & (textout=input | textout=output | textout=psout)) then do
  say "Refusing overlapping input/output paths"
  exit 2
end
if stream(input,"C","QUERY EXISTS")="" then do
  say "Input does not exist"
  exit 2
end
s=.DataStream3270~new
i=0; count=0
do while lines(input)>0
  line=linein(input)~strip; i+=1
  if line="" | line~left(1)="#" then iterate
  hex=space(line,0)
  if \hex~datatype("X") | hex~length//2<>0 | hex~length>131072 then do
    say "REFUSED line" i "invalid or oversized host record"
    exit 1
  end
  r=s~applyHostRecord(hex~x2c)
  if \r~ok then do
    say "REFUSED line" i r~code r~detail
    exit 1
  end
  count+=1
  reply=s~drainStructuredReply
  if reply<>"" then say "QUERY_REPLY line" i reply~c2x
end
call stream input,"C","CLOSE"
if count=0 then do
  say "REFUSED no records"
  exit 1
end
if psout<>"" then do
  pbm=s~programmedSymbolsPBM
  if \pbm~ok then do; say "REFUSED" pbm~code; exit 1; end
  call save psout,pbm~value
end
call save output,s~graphicsPPM
if textout<>"" then call save textout,s~model~text(s~codepage)
say "PASS replay" count "records; graphics" output
exit 0
save:
  use arg path, data
  f=.stream~new(path)
  status=f~open("WRITE REPLACE")
  if status<>"READY:" then do; say "WRITE REFUSED" path status; exit 1; end
  remaining=f~charOut(data)
  f~close
  if remaining<>0 then do; say "WRITE INCOMPLETE" path remaining; exit 1; end
  return
::requires "DataStream3270.cls"
