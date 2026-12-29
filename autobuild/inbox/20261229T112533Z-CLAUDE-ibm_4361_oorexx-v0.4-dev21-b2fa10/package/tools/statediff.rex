/* which records differ between two state files.  Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg a b .
x=.recs~of(a); y=.recs~of(b)
do k over x~allIndexes~sort; if y[k]\==x[k] then do; p=1; if y[k]\==.nil then p=x[k]~compare(y[k]); say k "at" p; say "  A" x[k]~substr(max(1,p-60),120)~translate("|","0a"x); if y[k]\==.nil then say "  B" y[k]~substr(max(1,p-60),120)~translate("|","0a"x); end; end
do k over y~allIndexes~sort; if x[k]==.nil then say k "only in B"; end
::class recs
::method of class
  use arg f
  s=charin(f,1,chars(f)); p=s~pos("0a"x)+1; d=.directory~new
  do while p<=s~length; e=s~pos("0a"x,p); if e=0 then leave; parse value s~substr(p,e-p) with k n; d[k]=s~substr(e+1,n); p=e+n+2; end
  return d
