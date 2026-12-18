parse arg source fixture
s=charin(source,1,chars(source)); call stream source,'c','close'
d=charin(fixture,1,chars(fixture)); call stream fixture,'c','close'
c=.Package~new('UsbInventoryAuditJob',s~makeArray('0a'x))~findClass('UsbInventoryAuditJob')
if c==.nil then exit 1
j=c~new(d,1)
if j~steps<>24 then exit 2
n=j~zero
m=j~zero
do i=1 to j~steps
  v=j~compute(i)
  expected=0; if wordpos(i,"3 4 5 7 8 10")>0 then expected=1
  if v<>expected then do; say "FAIL row" i "expected" expected "got" v; exit 6; end
  if v<>j~compute(i) then exit 3
  n=j~add(n,v)
  m=j~add(j~compute(j~steps-i+1),m)
end
if n<>6 | m<>n then do
  say 'FAIL inventory expected 6 rejected; actual' n m
  exit 4
end
if j~report(n)<>'inventory-rejected=6' then exit 5
/* CRLF exports and blank separators must preserve the same audit result. */
portable='03 03'||'0d0a'x||'20090d0a'x||'03 08'||'0d0a'x
p=c~new(portable,1)
if p~steps<>2 then exit 7
if p~compute(1)<>0 | p~compute(2)<>1 then exit 8
say 'PASS offline USB inventory audit: 24 records, 6 rejected, replay and reverse aggregation'
say 'PASS CRLF and whitespace separator handling'
exit 0
