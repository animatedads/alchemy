/* Structural snapshot roundtrip: no live original, no decoded PCM. */
numeric digits 30
p=.OggTestFixture
binary=p~page(2,17,0,0)||p~page(2,29,0,0)|| -
  p~page(0,17,1,480)||p~page(0,29,1,1024)|| -
  p~page(4,17,2,960)||p~page(4,29,2,2048)|| -
  p~page(2,43,0,0)||p~page(4,43,1,100)
src=.OggTestMemorySource~new(binary,'SOURCE-VERSION-1')
index=.SpashOggPageIndex~scan(src,1)
before=src~bytesFetched
blob=.SpashOggIndexSnapshot~encode(index)
restored=.SpashOggIndexSnapshot~new(blob,src)
call check restored~sourceIdentity='SOURCE-VERSION-1','identity'
call check restored~sourceSize=binary~length,'size'
call check restored~trackCount=3,'tracks'
call check restored~waypointCount=8,'points'
call check restored~indexStatus='STRUCTURAL_WAYPOINT_ONLY','structural-only status'
call check restored~trackKeys~items=3,'keys'
call check restored~pageAtOrBefore('1/17',500)~granule=480,'reopen seek granule'
call check restored~pageAtOrBefore('2/43',100)~granule=100,'chained group'
call check restored~pageAtOrBefore('1/29',2)~granule=0,'second multiplexed track'
call check src~bytesFetched=before,'restore and seek require zero source reads'
say 'PASS structural snapshot 3 tracks, 8 points, zero source reads on restore'
v=.OggTestVirtual1GiB~new
vindex=.SpashOggPageIndex~scan(v,128,20000,8388608)
vread=v~fetched
bigblob=.SpashOggIndexSnapshot~encode(vindex)
call check bigblob~length<65536,'small compact sidecar'
big=.SpashOggIndexSnapshot~new(bigblob,v)
call check big~waypointCount=130,'virtual sparse waypoints'
call check big~pageAtOrBefore('1/37',14745*1024)~byteOffset>800000000,'deep sidecar point'
call check v~fetched=vread,'virtual snapshot restore has no source reads'
say 'PASS virtual 1 GiB+ sidecar size='bigblob~length 'source_read_after_restore='v~fetched-vread
exit 0
check: procedure
  use arg valid,description
  if \valid then do
    say 'FAIL' description
    exit 9
  end
  return
::requires 'SpashOggPageIndex.cls'
::requires 'SpashOggIndexSnapshot.cls'
::requires 'OggTestFixtures.cls'
