/* Independent PGC1 fixtures and round-trip tests; no external dependencies. */
parse source . . self
p=filespec('location',self)
call SysFileTree p||'shape-stream.rex','found.','F'
if found.0<>1 then exit 1
/* Two shared shapes, translated occurrences and a different RGB palette. */
a='PGC1'||'0808'x||'FFFFFF'x||'0202'x||'010202020303'x||'000101112233010404445566'x
b='PGC1'||'0808'x||'000000'x||'0202'x||'010202020303'x||'000202445566010303112233'x
call write 'test-a.pgc',a
call write 'test-b.pgc',b
address system 'rexx shape-stream.rex pack test.pgs test-a.pgc test-b.pgc'
if rc<>0 then exit 1
address system 'rexx shape-stream.rex unpack test.pgs test-out-'
if rc<>0 then exit 1
if read('test-out-1.pgc')\==a | read('test-out-2.pgc')\==b then exit 1
s=read('test.pgs')
do k=1 to length(s)-1
 call write 'test-bad.pgs',left(s,k)
 address system 'rexx shape-stream.rex unpack test-bad.pgs bad-out-'
 if rc=0 then do;say 'truncation accepted at' k;exit 1;end
end
call write 'test-bad.pgs',s||'00'x
address system 'rexx shape-stream.rex unpack test-bad.pgs bad-out-'
if rc=0 then exit 1
if stream('bad-out-1.pgc','c','query exists')<>'' then exit 1
say 'PASS: exact reconstruction and' length(s) 'malformed-stream rejections'
exit 0
::routine write
 use arg f,s
 call stream f,'c','open write replace';if charout(f,s)<>0 then exit 1
 call stream f,'c','close'
::routine read
 use arg f
 n=stream(f,'c','query size');if \datatype(n,'W') then exit 1
 s=charin(f,1,n);call stream f,'c','close';return s
