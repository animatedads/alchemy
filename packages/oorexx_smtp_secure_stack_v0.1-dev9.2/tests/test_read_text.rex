/* The text after DATA, read in blocks: given in pieces of 1 to 12 bytes it must always come out the same.
 * Coding: Claude (Opus 5.6), 24 Dec 2026, dev9.2. */
crlf="0d0a"x; bad=0; n=0; end="."crlf
do t over .array~of("a"crlf"b"crlf,"","..x"crlf"...y"crlf".."crlf," ."crlf". "crlf,crlf,crlf""crlf,"z"~copies(38)crlf)
  do size=1 to 12
    r=.SmtpLineReader~new(.Pieces~new(t||end"QUIT"crlf,size)); n+=1
    if r~readText(40)\==t | r~tooLong | r~readLine\=="QUIT" then do; bad+=1; say "FAIL" size t~c2x; end
  end
end
do size=1 to 12
  r=.SmtpLineReader~new(.Pieces~new("z"~copies(39)crlf||end"QUIT"crlf,size)); n+=1
  if r~readText(40)\=="" | \r~tooLong | r~readLine\=="QUIT" then do; bad+=1; say "FAIL too long" size; end
  r=.SmtpLineReader~new(.Pieces~new("abc"crlf".",size)); n+=1; if r~readText(40)<>.nil then do; bad+=1; say "FAIL cut" size; end
end
if bad=0 then say "test_read_text: PASS ("n "cases)"
exit bad<>0
::class Pieces
::method init; expose t n; use arg t,n
::method recv; expose t n; use arg m; c=t~left(min(n,t~length)); t=t~substr(n+1); return c
::requires "src/SmtpWireServer.cls"
