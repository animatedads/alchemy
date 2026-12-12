/* Native GridService ABI test — actual ooRexx object, synthetic records. */
call main
exit 0
main: procedure
  a=.LocationGridService~new
  call check a~effects('ZONE A EPSG:4326 0 0 1 1 2020 - p1 h1 UK')=='NONE','no external effect'
  call check a~handle('COUNT',.nil)=='COUNT 0','initial count'
  call check a~handle('ZONE A EPSG:4326 0 0 1 1 2020 - p1 h1 UK',.nil)=='ADDED A','add country'
  call check a~handle('ZONE B EPSG:4326 0.5 0.5 1.5 1.5 2022 - p2 h2 UK',.nil)=='ADDED B','add overlay'
  call check a~handle('AT EPSG:4326 0.7 0.7 2025',.nil)=='FOUND A@p1:h1 B@p2:h2','overlap and lineage'
  call check a~handle('AT EPSG:4326 0.7 0.7 2021',.nil)=='FOUND A@p1:h1','historical version'
  call check a~handle('AT EPSG:4326 0.7 0.7 ?',.nil)=='UNKNOWN_TIME','unknown time'
  call check a~handle('AT EPSG:27700 0.7 0.7 2025',.nil)=='UNSUPPORTED_CRS','CRS fail-closed'
  s=a~state
  b=.LocationGridService~new
  b~state=s
  call check b~state==s,'RTO2 state byte roundtrip'
  call check b~handle('AT EPSG:4326 0.7 0.7 2025',.nil)=='FOUND A@p1:h1 B@p2:h2','replayed query'
  call check b~handle('ZONE A EPSG:4326 0 0 1 1 2020 - p1 h1 UK',.nil)=='REFUSED DUPLICATE_ID','duplicate refused'
  call check b~handle('ZONE EVIL EPSG:4326 0 0 1 1 2025 2024 p h UK',.nil)=='REFUSED INVALID_RECORD','invalid interval refused'
  call check b~handle('ZONE C EPSG:4326 0 0 1 1 2020 - p h UK extra',.nil)=='REFUSED BAD_ARITY','extra argument rejected'
  call check b~handle('ZONE C EPSG:4326 0 0 1 1 2020 - p|inject h UK',.nil)=='REFUSED INVALID_RECORD','separator injection rejected'
  call check b~handle('DELETE A',.nil)=='REFUSED UNKNOWN_INTENTION','unknown mutation refused'
  call check b~state==s,'invalid operations do not mutate'
  say 'GRID SERVICE ABI: 16/16 PASS (native, synthetic)'
  return
check: procedure
  parse arg ok,label
  if \ok then do
    say 'FAIL:' label
    exit 2
  end
  return
::requires 'LocationGridService.cls'
