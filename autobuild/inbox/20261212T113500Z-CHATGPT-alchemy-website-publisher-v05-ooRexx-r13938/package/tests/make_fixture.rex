/* Build the test candidate directly from Rasen Falcon's owned content JSON.
 * This is native ooRexx test scaffolding, NOT a CMS edit or a site release.
 */
parse arg siteRoot outFile
if siteRoot=='' | outFile=='' then exit 64
if SysFileExists(outFile) then exit 2
pages=.directory~new
slugs=.array~of('home','alchemy','visualisation','audio-analysis', -
  'video-analysis','secure-protocols','intelligent-software','contact','privacy')
do slug over slugs
  file=siteRoot'/content/pages/'slug'.json'
  if \SysFileExists(file) then raise syntax 93.900 additional('MISSING_SITE_FIXTURE:'slug)
  call stream file,'C','OPEN READ'
  raw=charin(file,1,chars(file))
  call stream file,'C','CLOSE'
  pages[slug]=.json~fromJSON(raw)
end
packet=.directory~new
packet['schema']='alchemy.website.publisher.export/0.1'
packet['site']='rasenfalcon.com'
packet['authority']='CANDIDATE_ONLY'
packet['revision']=1
packet['pages']=pages
call stream outFile,'C','OPEN WRITE'
call charout outFile,.json~toJSON(packet) || '0a'x,1
call stream outFile,'C','CLOSE'
say 'PASS source-owned fixture constructed in ooRexx (9 pages)'
::requires 'json.cls'
