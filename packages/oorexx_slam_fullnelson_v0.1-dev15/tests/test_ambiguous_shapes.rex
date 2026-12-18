/* Synthetic administrative-field collision cases; no consumer corpus. */
s=.FullNelson~new; n=0; failures=0; tp=0; fp=0; positives=0; negatives=0
use arg mode
cases=.array~of( -
 .array~of('order field','Order number: 111-22-3333','GOVID',0,'ORDER_REFERENCE_SHAPE'), -
 .array~of('order id','Order ID 222-33-4444','GOVID',0,'ORDER_REFERENCE_SHAPE'), -
 .array~of('purchase order','Purchase order number: 333-44-5555.','GOVID',0,'ORDER_REFERENCE_SHAPE'), -
 .array~of('switchboard','Switchboard: 01632 960456','IDENTITY',0,'SWITCHBOARD_SHAPE'), -
 .array~of('international','Main switchboard number: +44 1632 960789','IDENTITY',0,'SWITCHBOARD_SHAPE'), -
 .array~of('compact','Switchboard number: 01632960456','IDENTITY',0,'SWITCHBOARD_SHAPE'), -
 .array~of('bare ssn','111-22-3333','GOVID',1,'SSN_SHAPE'), -
 .array~of('explicit ssn','SSN: 111-22-3333','GOVID',1,'SSN_SHAPE'), -
 .array~of('mixed references','Order number: 111-22-3333'||'0a'x||'222-33-4444','GOVID',1,'ORDER_REFERENCE_SHAPE'), -
 .array~of('mixed repeated','Order number: 111-22-3333'||'0a'x||'111-22-3333','GOVID',1,'ORDER_REFERENCE_SHAPE'), -
 .array~of('government context','Order number: 111-22-3333'||'0a'x||'SSN','GOVID',1,'SSN_SHAPE'), -
 .array~of('not standalone','Order number: 111-22-3333 is a personal identifier','GOVID',1,'SSN_SHAPE'), -
 .array~of('bare phone','01632 960456','IDENTITY',1,'PHONE_UK'), -
 .array~of('personal phone','My phone: 01632 960456','IDENTITY',1,'PHONE_UK'), -
 .array~of('mixed phones','Switchboard: 01632 960456'||'0a'x||'Mobile: 01632 960789','IDENTITY',1,'SWITCHBOARD_SHAPE'), -
 .array~of('extra text','Switchboard: 01632 960456 private line','IDENTITY',1,'PHONE_UK'), -
 .array~of('incomplete bytes','Order number: 111-22-3333'||'0a 00'x,'GOVID',1,'SSN_SHAPE'), -
 .array~of('separate label','Order number:'||'0a'x||'111-22-3333','GOVID',1,'SSN_SHAPE'))
do c over cases
 a=s~inspect(c[2]); d=s~compare(a,.array~of(c[3])); hit=(d~verdict=='DENY')
 if c[4] then do; positives+=1; tp+=hit; end
 else do; negatives+=1; fp+=hit; end
 if mode~upper\=='SCORE' then do
   call check c[1] 'classification',hit==c[4]
   call check c[1] 'shape preserved',a~findings~hasIndex(c[5])
   call check c[1] 'withhold',\a~permitted & \d~permitted
 end
end
say 'AMBIGUOUS SHAPES DEVELOPMENT TP='tp'/'positives 'FP='fp'/'negatives
if mode~upper=='SCORE' then exit 0
a=s~inspectSegments(.array~of('Order number: 111-22-3333',.nil))
call check 'segment gap retains government shape',a~coverage=='SEGMENT_GAP' & a~categories~hasIndex('GOVID') & \a~permitted
a=s~inspectSegments(.array~of('Switchboard: 01632 960456',.nil))
call check 'segment gap retains phone shape',a~coverage=='SEGMENT_GAP' & a~categories~hasIndex('IDENTITY') & \a~permitted
say n-failures '/' n 'AMBIGUOUS SHAPES PASS'
exit failures
check: procedure expose n failures
 use strict arg label,ok
 n+=1
 if \ok then do; failures+=1; say 'FAIL' label; end
 return
::requires 'FullNelson.cls'
