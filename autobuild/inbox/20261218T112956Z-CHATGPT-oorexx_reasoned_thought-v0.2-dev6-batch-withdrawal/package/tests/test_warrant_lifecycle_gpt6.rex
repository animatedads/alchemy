/* Synthetic host lifecycle checks; no real-world authorization claimed. */
signal on syntax name failedSyntax
checks=0
a=.array~of('w1','g1','imageA','advert','SUPPORT','DOCUMENTARY','ad','','IMAGE_A_DISPLAY','observed')
b=.array~of('w2','g2','imageB','banner','SUPPORT','DOCUMENTARY','banner','','IMAGE_B_DISPLAY','observed')
b1=.array~of('w1','Image A displays advert','rev1')
b2=.array~of('w2','Image B displays banner','rev2')
c1=.array~of('ad',b1[2],b1[3])
c2=.array~of('banner',b2[2],b2[3])
life=.WarrantLifecycle~new(.array~of(a,b),.array~of(b1,b2))
call check \life~inspect('w1')[4] & \life~inspect('w1')[5], 'initial pending state'
wrong=c1~copy; wrong[2]='The advert endorses the banner'
r=life~consume(.array~of(b,a),.array~of(wrong,c2))
call check r['status']=='CLAIM_REVISION_MISMATCH' & r['records']~items=0, 'changed meaning rejected'
call check \life~inspect('w2')[4], 'mixed batch leaves earlier record pending'
wrong=c1~copy; wrong[3]='rev9'
r=life~consume(.array~of(a),.array~of(wrong))
call check r['status']=='CLAIM_REVISION_MISMATCH', 'changed policy revision rejected'
r=life~consume(.array~of(a),.array~of(c2))
call check r['status']=='CLAIM_NOT_PRESENT', 'missing claim rejected'
r=life~consume(.array~of(a),.array~of(c1,c1))
call check r['status']=='INVALID_LIVE_CLAIMS', 'duplicate live claim rejected'
r=life~consume(.array~of(a),.array~of(.array~of('ad','text')))
call check r['status']=='INVALID_LIVE_CLAIMS', 'malformed live claim rejected'
changed=a~copy; changed[6]='PROVENANCE'
r=life~consume(.array~of(changed),.array~of(c1))
call check \r['approved'] & \life~inspect('w1')[4], 'altered evidence rejected without consumption'
b1[2]='mutated'; a[6]='PROVENANCE'
r=life~consume(.array~of(a),.array~of(c1))
call check \r['approved'], 'trusted grant mutation isolated'
a[6]='DOCUMENTARY'
r=life~consume(.array~of(a),.array~of(c1))
call check r['approved'] & r['records']~items=1, 'original grant and text still match'
call check life~inspect('w1')[4], 'consumption recorded'
r=life~consume(.array~of(b,a),.array~of(c1,c2))
call check r['status']=='ALREADY_CONSUMED' & r['records']~items=0, 'replay rejected in full'
call check \life~inspect('w2')[4], 'replay did not consume pending warrant'
view=life~inspect('w1'); view[4]=.false
call check life~inspect('w1')[4], 'inspection returns detached copy'
call check life~withdraw('w1')=='WITHDRAWN', 'consumed grant withdrawal recorded'
call check life~inspect('w1')[4] & life~inspect('w1')[5], 'consumption history survives withdrawal'
r=life~consume(.array~of(a),.array~of(c1))
call check r['status']=='WITHDRAWN', 'withdrawn grant denied'
call check life~withdraw('w1')=='ALREADY_WITHDRAWN', 'withdrawal idempotent'
call check life~withdraw('unknown')=='UNKNOWN_WARRANT', 'unknown withdrawal not accepted'
call check life~inspect('unknown')==.nil, 'unknown inspection absent'
call check life~withdraw('w2')=='WITHDRAWN', 'pending grant withdrawn'
call check \life~inspect('w2')[4] & life~inspect('w2')[5], 'pending withdrawal does not imply consumption'
b1[2]=c1[2]
other=.WarrantLifecycle~new(.array~of(a,b),.array~of(b1,b2))
r=other~consume(.array~of(b,a),.array~of(c2,c1))
call check r['approved'] & r['records']~items=2, 'valid reordered batch consumed'
call check other~inspect('w1')[4] & other~inspect('w2')[4], 'both records committed to ledger'
call check life~inspect('w1')[5] & \other~inspect('w1')[5], 'instance boundary explicit'
batch=.WarrantLifecycle~new(.array~of(a,b),.array~of(b1,b2))
r=batch~withdrawBatch(.array~of('w1','missing'))
call check r['status']=='UNKNOWN_WARRANT' & \batch~inspect('w1')[5], 'unknown ID leaves batch unchanged'
r=batch~withdrawBatch(.array~of('w1','w1'))
call check r['status']=='DUPLICATE_WARRANT' & \batch~inspect('w1')[5], 'duplicate leaves batch unchanged'
r=batch~withdrawBatch(.array~new)
call check r['status']=='INVALID_IDS', 'empty withdrawal rejected'
holes=.array~new; holes[2]='w2'
r=batch~withdrawBatch(holes)
call check r['status']=='INVALID_IDS' & \batch~inspect('w2')[5], 'sparse withdrawal rejected'
r=batch~consume(.array~of(a),.array~of(c1))
call check r['approved'], 'consume before batch withdrawal'
r=batch~withdrawBatch(.array~of('w1','w2'))
call check r['approved'] & r['records']~items=2, 'batch withdrawal returns snapshots'
call check r['records'][1][4] & \r['records'][2][4], 'consumption history preserved in batch'
r['records'][1][5]=.false
call check batch~inspect('w1')[5] & batch~inspect('w2')[5], 'batch snapshots detached'
r=batch~withdrawBatch(.array~of('w2','w1'))
call check r['approved'] & r['records'][1][1]=='w2', 'repeated withdrawal is idempotent and ordered'
r=batch~consume(.array~of(b),.array~of(c2))
call check r['status']=='WITHDRAWN', 'batch withdrawal prevents later consumption'
say 'WARRANT LIFECYCLE PASS ('checks' checks)'
exit 0
check:
 use strict arg ok, description
 checks+=1
 if ok then do; say 'PASS' description; return; end
 say 'FAIL' description
 exit 1
failedSyntax:
 say 'SYNTAX' rc sigl condition('D')
 exit 2
::requires 'WarrantLifecycle.cls'
