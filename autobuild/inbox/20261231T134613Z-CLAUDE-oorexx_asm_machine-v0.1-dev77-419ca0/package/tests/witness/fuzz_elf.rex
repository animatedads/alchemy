/* fuzz_elf.rex FILE COUNT SEED - damage an ELF file in COUNT ways.  Every copy must be read or refused by name;
 * a failure of the reader itself, or memory taken for a lying header, is a defect.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg file count seed .
.local~rndState=seed
s=.stream~new(file); s~open("read"); good=s~charin(1,s~chars); s~close
codes=.directory~new; read=0; bad=0; n=good~length
do i=1 to count
  b=.mutablebuffer~new(good)
  how=rnd(1,6)
  do rnd(1,3)
    select
      when how<=3 then at=rnd(1,min(n,400))         /* the headers */
      when how=4 then at=max(1,n-rnd(0,min(n-1,2000)))    /* sections and names */
      otherwise at=rnd(1,min(n,60000))
    end
    v=.array~of("00"x,"FF"x,"7F"x,"80"x,d2c(rnd(0,255)))[rnd(1,5)]
    b~overlay(copies(v,rnd(1,8)),at)
  end
  t=b~string
  if how=6 then t=t~left(rnd(0,min(n,60000)))
  start=""
  if rnd(1,2)=1 then start="fib"
  r=try(t,start)
  if r=="" then read=read+1
  else do
    if codes[r]==.nil then codes[r]=0
    codes[r]=codes[r]+1
    if r="INTERNAL_ERROR" | r="TOO BIG" then bad=bad+1
  end
end
t=read "read"
do k over codes~allIndexes~sort; t=t"," codes[k] k; end
say count "damaged copies of" file~substr(file~lastPos("/")+1)":" t";" bad "defects"
exit bad>0
try: procedure
  use arg t,start
  signal on syntax
  p=.AsmElf~read(t,start); m=0
  do s over p~segments; m=m+s~size; end
  if m>16777216 then return "TOO BIG"
  return ""
syntax: f=faultFrom(condition("O"))
  if f~code="INTERNAL_ERROR" then say f~message
  return f~code
::requires "AsmElf.cls"
::options digits 45
::routine rnd
  use arg low,high
  .local~rndState=(.local~rndState*25214903917+11)//281474976710656
  return low+.local~rndState%65536//(high-low+1)
