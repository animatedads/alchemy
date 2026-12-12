/* Native ooRexx Rasen Falcon candidate staging: no Python, no SQL, no network.
 * Approval and deployment NEVER inferred. Staging output is a private local
 * candidate directory with a verification receipt written LAST.
 * Admin supplies a new isolated output path; this is not a public service.
 */
::class CmsPublisherNativeStage public
::method init
  expose gate
  gate=.CmsPublisherCandidateGate~new

::method stage
  expose gate
  use strict arg source, siteRoot, destination
  if source=='' | siteRoot=='' | destination=='' then -
    raise syntax 93.900 additional('USAGE: candidate site-root new-output')
  if \SysFileExists(source) then raise syntax 93.900 additional('INPUT_MISSING')
  if SysFileExists(destination) then raise syntax 93.900 additional('OUTPUT_ALREADY_EXISTS')
  if pos('/../',destination)>0 | pos('\\',destination)>0 | destination~left(1)\='/' then -
    raise syntax 93.900 additional('OUTPUT_ABSOLUTE_PRIVATE_PATH_REQUIRED')
  configPath=siteRoot'/content/site.json'
  if \SysFileExists(configPath) then raise syntax 93.900 additional('SITE_CONFIGURATION_MISSING')
  raw=self~read(source)
  if raw~length<1 | raw~length>3000000 then raise syntax 93.900 additional('INPUT_BOUNDS')
  accepted=gate~admit(raw)
  config=.json~fromJSON(self~read(configPath))
  if \config~isA(.Directory) | config['schema']\='rasenfalcon.site/0.1' | config['domain']\='rasenfalcon.com' then -
    raise syntax 93.900 additional('WRONG_EXTERNAL_SITE')
  pages=accepted['pages']
  -- The owned builder's published page layout must be present and unchanged.
  do slug over pages~allIndexes
    file=siteRoot'/content/pages/'slug'.json'
    if \SysFileExists(file) then raise syntax 93.900 additional('SITE_PAGE_MISSING:'slug)
    existing=.json~fromJSON(self~read(file))
    if existing['slug']\=slug then raise syntax 93.900 additional('SITE_PAGE_IDENTITY')
  end
  rc=SysMkDir(destination)
  if rc\=0 then raise syntax 93.900 additional('OUTPUT_NOT_CREATED:'rc)
  rc=SysMkDir(destination'/content')
  if rc\=0 then raise syntax 93.900 additional('CONTENT_DIR_CREATE_FAILED')
  rc=SysMkDir(destination'/content/pages')
  if rc\=0 then raise syntax 93.900 additional('PAGES_DIR_CREATE_FAILED')
  self~write(destination'/content/site.json',.json~toJSON(config) || '0a'x)
  receipts=.array~new
  do slug over pages~allIndexes~sort
    page=pages[slug]
    bytes=.json~toJSON(page)
    self~write(destination'/content/pages/'slug'.json',bytes || '0a'x)
    item=.directory~new
    item['slug']=slug
    item['content_sha256']=.SHA256~new(bytes)~digest
    receipts~append(item)
  end
  report=.directory~new
  report['schema']='rasenfalcon.publisher-stage/0.1'
  report['state']='CANDIDATE_UNREVIEWED'
  report['authority']='NONE'
  report['site']='rasenfalcon.com'
  report['origin_schema']='alchemy.website.publisher.export/0.1'
  report['input_sha256']=.SHA256~new(raw)~digest
  report['site_config_sha256']=.SHA256~new(.json~toJSON(config))~digest
  report['publisher_revision']=accepted['editorial_revision']
  report['native_revision']=accepted['native_revision']
  report['native_revision_verified']=.json~false
  report['pages']=receipts
  report['cms_release_receipts']=.array~new
  report['wire_release_receipts']=.array~new
  report['production_build_allowed']=.json~false
  -- This is the LAST write. A partial output has no staging receipt.
  self~write(destination'/staging.json',.json~toJSON(report) || '0a'x)
  return report

::method read private
  use strict arg file
  call stream file,'C','OPEN READ'
  n=chars(file)
  bytes=charin(file,1,n)
  call stream file,'C','CLOSE'
  return bytes

::method write private
  use strict arg file,bytes
  if SysFileExists(file) then raise syntax 93.900 additional('FILE_EXISTS:'file)
  call stream file,'C','OPEN WRITE'
  written=charout(file,bytes,1)
  call stream file,'C','CLOSE'
  if written\=0 then raise syntax 93.900 additional('SHORT_WRITE')
  return 1

::requires 'CmsPublisherCandidateGate.cls'
::requires 'crypto.cls'
