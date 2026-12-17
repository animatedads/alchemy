/* Native HTTP application-contract qualification, no live listener. */
root=value('WEBDAV_TEST_STAGE_ROOT',,'ENVIRONMENT')
call must root<>'','explicit test stage directory'
cat=.StorageCatalogue~new
env=.StorageEnvironment~new('HTTP7',.StorageEnvironmentKind~LIVE,'',0,0,.StorageWritePolicy~DIRECT)
ns=.StorageNamespace~new('HTTP7',cat,env)
ad=.WebDavStorageAdapter~new(ns,.WebDavMemoryContentStore~new)
call must ad~makeCollection('/data')~ok,'mkcol'
http=.WebDavHttpsAdapter~new(ad,'/dav')
bridge=.WebDavHttpsStreamingAdapter~new(ad,'/dav',root,1024,http)

/* A small source-backed object must not be buffered for HEAD or full GET. */
ref=.StorageRef~new('probe-source','sha256:probe-source')
obj=.StorageObject~new(ref,'probe.bin',4096,'application/octet-stream')
cat~put(obj); ns~bind('/data/probe.bin',ref,.StorageWritePolicy~DIRECT)
factory=.ProbeFactory~new
ad~byteSources~registerFactory(ref,factory)
h=.directory~new; h['range']='bytes=0-10'
req=.HttpRequest~new('HEAD','/dav/data/probe.bin','/dav/data/probe.bin','','HTTP/1.1',h,'',.true)
r=http~beforeRequest(req,.nil)
call eq r~status,200,'HEAD ignores Range'
call eq r~contentLength,4096,'HEAD public wire length'
call eq r~body,'','HEAD body empty'
call must \r~isStreaming,'HEAD no streaming body'
call eq factory~calls,0,'HEAD never opens or constructs source'
req=.HttpRequest~new('GET','/dav/data/probe.bin','/dav/data/probe.bin','','HTTP/1.1',.directory~new,'',.true)
a=http~beforeRequest(req,.nil); b=http~beforeRequest(req,.nil)
call must a~isStreaming & b~isStreaming,'small full GET remains streaming'
call eq a~contentLength,4096,'GET length'
call eq a~body,'','GET response not buffered'
call eq factory~calls,2,'one source per GET'
call must a~bodySource\==b~bodySource,'separate GET sources'
a~bodySource~openAt(0); b~bodySource~openAt(2048)
call eq a~bodySource~readChunk(4)~offset,0,'first independent cursor'
call eq b~bodySource~readChunk(4)~offset,2048,'second independent cursor'
call eq a~bodySource~readChunk(4)~offset,4,'first cursor retained'
a~bodySource~close; b~bodySource~close

/* Drive the actual WebDAV HTTP consumer through success and terminal denial. */
h=.directory~new; h['content-length']='2048'; h['content-type']='application/octet-stream'
req=.HttpRequest~new('PUT','/dav/data/upload.bin','/dav/data/upload.bin','','HTTP/1.1',h,'',.true)
ctx=.ProbeContext~new('allowed')
c=bridge~beginRequestBody(req,ctx)
call must c<>.nil,'ordinary PUT claimed'
call eq c~maximumChunkBytes,1024,'consumer bound'
call must c~acceptChunk(copies('A',1024)),'first chunk accepted'
call must \ad~exists('/data/upload.bin'),'not published before finish'
call must c~acceptChunk(copies('B',1024)),'second chunk accepted'
r=c~finish; call eq r~status,201,'HTTP finish publishes'
call eq ad~readRange('/data/upload.bin',1020,8),copies('A',4)||copies('B',4),'published bytes'

h['if-none-match']='*'
req=.HttpRequest~new('PUT','/dav/data/upload.bin','/dav/data/upload.bin','','HTTP/1.1',h,'',.true)
c=bridge~beginRequestBody(req,.ProbeContext~new('denied'))
call must c~acceptChunk(copies('X',1024)),'denied first chunk'
call must c~acceptChunk(copies('Y',1024)),'denied second chunk'
r=c~finish; call eq r~status,412,'terminal precondition denial'
call eq ad~readRange('/data/upload.bin',1020,8),copies('A',4)||copies('B',4),'denial preserved original'
call SysFileTree root||'/webdav-denied-*.stage','deniedFiles.','FO'
call eq deniedFiles.0,0,'denied staging cleaned'

h~remove('if-none-match')
req=.HttpRequest~new('PUT','/dav/data/abort.bin','/dav/data/abort.bin','','HTTP/1.1',h,'',.true)
c=bridge~beginRequestBody(req,.ProbeContext~new('abort'))
call must c~acceptChunk(copies('Z',1024)),'partial HTTP upload'
call must c~abort('fixture-disconnect'),'abort cleanup'
call must \ad~exists('/data/abort.bin'),'abort never publishes'
call SysFileTree root||'/webdav-abort-*.stage','abortedFiles.','FO'
call eq abortedFiles.0,0,'aborted staging cleaned'

do ct over .array~of('application/vnd.oorexx.card-deck.ascii','application/vnd.oorexx.paper-listing.ascii','application/vnd.oorexx.awstape','application/x-hercules-awstape')
  h['content-type']=ct
  req=.HttpRequest~new('PUT','/dav/data/media','/dav/data/media','','HTTP/1.1',h,'',.true)
  call must bridge~beginRequestBody(req,.ProbeContext~new('media'))==.nil,'media remains codec-aware'
end
say 'WEBDAV DEV7 HTTP STREAMING CONTRACT: OK'
exit 0
must: procedure
  use arg c,l
  if \c then do; say 'FAIL:' l; exit 1; end
  return
eq: procedure
  use arg a,e,l
  if a<>e then do; say 'FAIL:' l 'expected='e 'actual='a; exit 1; end
  return

::class ProbeContext
::attribute requestId get
::method init
  expose requestId
  use strict arg requestId

::class ProbeFactory
::attribute calls get
::method init
  expose calls
  calls=0
::method newSource
  expose calls
  calls+=1
  return .ProbeByteSource~new

::class ProbeByteSource
::method init
  expose cursor
  cursor=0
::method sizeBytes
  return 4096
::method openAt
  expose cursor
  use strict arg cursor
  return self
::method readChunk
  expose cursor
  use strict arg count
  chunk=.StorageByteChunk~new(cursor,copies('Q',count),.false)
  cursor+=count
  return chunk
::method close
  return self

::requires 'WebDavStreaming.cls'
