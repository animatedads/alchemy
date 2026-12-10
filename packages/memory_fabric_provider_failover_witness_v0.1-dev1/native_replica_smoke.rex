parse arg root
numeric digits 30
live=.ReplicaBag~new('LIVE','MU-LON',root||'/live.bag',1)
backup=.ReplicaBag~new('BACKUP','MU-EDI',root||'/backup.bag',2)
live~seed
call check live~verify,'live seeded'
do p=1 to 32; backup~put(p,live~readPage(p)); end
call check backup~verify,'backup copied and verified 32 pages'
call check backup~spare,'backup reserved'
reg=.MemoryFabricRegistry~new('MF-FAILOVER')
a=.MemoryFabricProvider~new('LIVE','MU','MU-LON','','UK','LON','memory.block.read',2097152,2097152,'ACTIVE','ACCEPTING',1,1,'live-boot')
b=.MemoryFabricProvider~new('BACKUP','MU','MU-EDI','','UK','EDI','memory.block.read',2097152,2097152,'SPARE','RESERVED',2,1,'backup-boot')
call check reg~registerProvider(a) & reg~registerProvider(b),'two provider registry'
call check reg~publishBlock(.MemoryFabricBlockRef~new('DATA',1,'LIVE',0,2097152,'REPLICATED','BACKUP',1)),'publish generation 1'
sum=0
do p=1 to 5; bytes=live~readPage(p); sum+=c2d(bytes~left(1))*bytes~length; end
call check live~fence,'old attachment fenced'
call check reg~transitionProvider('LIVE',1,'OFFLINE','CLOSED')\==.nil,'owner offline'
call check reg~resolveBlock('DATA',1)==.nil,'old reference refused'
call check reg~transitionProvider('BACKUP',2,'ACTIVE','ACCEPTING')\==.nil,'backup activated'
call check backup~activate,'native backup active'
call check reg~publishBlock(.MemoryFabricBlockRef~new('DATA',2,'BACKUP',0,2097152,'REPLICATED','',2)),'publish generation 2'
call check reg~resolveBlock('DATA',2)~providerId=='BACKUP','resolve promoted owner'
call check reg~resolveBlock('DATA',1)==.nil,'old generation still refused'
do p=6 to 32; bytes=backup~readPage(p); sum+=c2d(bytes~left(1))*bytes~length; end
call check sum==34603008,'exact reduction across owner change'
call check backup~close,'backup released to zero'
call check live~close,'live closed'
say 'PASS native two-bag registry/replica preflight (single process, no emulator or XTP)'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array('FAIL' label)
  say 'PASS' label
  return
::requires 'ReplicaBag.cls'
::requires 'MemoryFabric.cls'
