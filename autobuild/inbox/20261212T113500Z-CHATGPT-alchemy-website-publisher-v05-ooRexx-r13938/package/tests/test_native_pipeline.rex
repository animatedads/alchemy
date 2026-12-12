/* Native exact-byte stage+preview; all authority remains NONE.
 * Usage: rexx tests/test_native_pipeline.rex fixture builder unused-work-prefix
 */
numeric digits 24
parse arg fixture builder root
if fixture=='' | builder=='' | root=='' then exit 64
stage=root'.stage';preview=root'.preview'
call assert \SysFileExists(stage) & \SysFileExists(preview),'unused output roots'
stager=.CmsPublisherNativeStage~new
receipt=stager~stage(fixture,builder,stage)
call assert receipt['pages']~items=9,'nine pages staged'
call assert receipt['authority']=='NONE','no staging authority'
call assert receipt['native_revision_verified']==0,'native identity not verified'
call assert receipt['production_build_allowed']==0,'production gate denied'
call assert SysFileExists(stage'/content/pages/home.json'),'home content staged'
call assert SysFileExists(stage'/staging.json'),'staging receipt written last'
call stream fixture,'C','OPEN READ';raw=charin(fixture,1,chars(fixture));call stream fixture,'C','CLOSE'
call assert receipt['input_sha256']==.SHA256~new(raw)~digest,'exact input SHA'
call assert rejectsStage(stager,fixture,builder,stage),'repeated stage refuses overwrite'
compiler=.CmsPublisherNativePreview~new
build=compiler~build(stage,builder,preview)
call assert build['mode']=='preview','preview mode only'
call assert build['not_a_wire_release']==1,'not Wire release'
call assert build['pages']~items=9,'nine previews'
call assert build['publication_authority']=='NONE','no release authority'
call assert build['deployment']=='NOT_PERFORMED','not deployed'
call assert SysFileExists(preview'/build-manifest.json'),'preview receipt last'
call assert SysFileExists(preview'/robots.txt'),'robots file'
do page over build['pages']
  file=preview'/'page['file']
  call assert SysFileExists(file),'preview exists 'page['slug']
  call stream file,'C','OPEN READ';html=charin(file,1,chars(file));call stream file,'C','CLOSE'
  call assert pos('noindex,nofollow',html)>0,'preview not indexable'
  if page['slug']=='home' then call assert page['sha256']==.SHA256~new(html)~digest,'home SHA matches'
end
call assert rejectsPreview(compiler,stage,builder,preview),'preview overwrite refused'
-- Modify one *staged* page after signing; compiler must refuse before creating output.
home=stage'/content/pages/home.json'
call stream home,'C','OPEN READ';rawhome=charin(home,1,chars(home));call stream home,'C','CLOSE'
doc=.json~fromJSON(rawhome)
doc['headline']='UNTRUSTED MUTATION AFTER STAGING'
call stream home,'C','OPEN WRITE';call charout home,.json~toJSON(doc),1;call stream home,'C','CLOSE'
call assert rejectsPreview(compiler,stage,builder,root'.tampered'),'staged tampering denied'
call assert \SysFileExists(root'.tampered'),'denial before output creation'
say 'PASS native ooRexx stage + preview + exact SHA + tamper/overwrite checks'
exit 0
assert: procedure
 use strict arg yes,note
 if \yes then raise syntax 93.900 additional('ASSERT:'note)
 return
rejectsStage: procedure
 use strict arg stager,fixture,builder,output
 signal on syntax name denied
 ignore=stager~stage(fixture,builder,output)
 return 0
denied:return 1
rejectsPreview: procedure
 use strict arg compiler,stage,builder,output
 signal on syntax name denied
 ignore=compiler~build(stage,builder,output)
 return 0
denied:return 1
::requires 'CmsPublisherNativeStage.cls'
::requires 'CmsPublisherNativePreview.cls'
