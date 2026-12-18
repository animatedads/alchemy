/* Qualification: MAS pre8 service observations -> management compatibility directory. */
parse source . . here
here=filespec('location',here)
src=here||'../src/'
masRoot=value('MAS_PRE8_ROOT',,'ENVIRONMENT')
logRoot=value('OOREXX_LOGGING_SRC',,'ENVIRONMENT')
if masRoot='' then do
  say 'NOT_RUN MAS_PRE8_ROOT is required'
  exit 2
end
if logRoot='' then do
  say 'NOT_RUN OOREXX_LOGGING_SRC is required'
  exit 2
end
call addPath src
call addPath masRoot||'/HOST/src'
call addPath logRoot

services=.MasVirtualServices~new
/* Any non-NIL object is sufficient for PATH presence observation; PATH
 * semantics remain owned by MasStorageFabricDsfsService and have their own tests. */
pathPresence=.directory~new
provider=.MvsMasServiceStatusProvider~new(services,pathPresence)
logger=.HerculesManagementLogger~new('hs-dev4-test')
directory=.MvsServiceDirectory~new
bridge=.MvsMasServiceDirectoryBridge~new(provider,directory,logger,'ED209Z')
obs=bridge~refresh('RUN-DEV4','TX-DEV4-1')
call assert obs~items=5,'five observations'
call assert directory~service('QUEUE')~state='AVAILABLE','queue available'
call assert directory~service('DB2P')~state='AVAILABLE','db2p available'
call assert directory~service('SMTP')~state='AVAILABLE','smtp available'
call assert directory~service('IMAP')~state='AVAILABLE','imap available'
call assert directory~service('PATH')~state='AVAILABLE','path available'
call assert directory~service('DB2P')~endpoint='mvs.alchemy/1:DB2P','db2p endpoint'
call assert directory~service('PATH')~capabilities~items=7,'path capabilities'
call assert logger~target~count>=7,'logging request observations commit'
automatic=bridge~refresh()
if automatic~items<>5 then do
  say 'FAIL automatic transaction refresh'
  exit 1
end
say 'PASS MAS_SERVICE_BRIDGE'
say 'SERVICES='directory~services~items
say 'LOG_EVENTS='logger~target~count
exit 0

addPath: procedure
  parse arg p
  old=value('REXX_PATH',,'ENVIRONMENT')
  sep=':'
  if old='' then new=p
  else new=p||sep||old
  call value 'REXX_PATH',new,'ENVIRONMENT'
  return

assert: procedure
  parse arg condition,label
  if \condition then do
    say 'FAIL' label
    exit 1
  end
  return

::requires 'MasVirtualServices.cls'
::requires 'HerculesMasServiceBridge.cls'
