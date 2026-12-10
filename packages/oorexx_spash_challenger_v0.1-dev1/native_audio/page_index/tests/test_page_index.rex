/* Source-only SPASH Ogg page index test: ooRexx 5.3, no audio codec.
 * Architecture: Tom Dyer. Coding/testing: ChatGPT GPT-6.
 */
numeric digits 30
p=.OggTestFixture
mix=p~page(2,17,0,0)||p~page(2,29,0,0)|| -
    p~page(0,17,1,480)||p~page(0,29,1,1024)|| -
    p~page(4,17,2,960)||p~page(4,29,2,2048)|| -
    p~page(2,43,0,0)||p~page(4,43,1,100)
src=.OggTestMemorySource~new(mix)
idx=.SpashOggPageIndex~scan(src,1)
call check idx~sourceIdentity=src~sourceIdentity,'source identity'
call check idx~sourceSize=mix~length,'source size'
call check idx~scannedPages=8,'page count'
call check idx~trackCount=3,'logical stream count'
call check idx~groupCount=2,'chained link group count'
call check idx~waypointCount=8,'waypoints'
call check idx~headerBytesRead=8*28,'header/lace budget'
call check idx~trackKeys~items=3,'track key catalogue'
a=idx~pageAtOrBefore('1/17',500)
call check a<>.nil,'serial17 index'
call check a~granule=480,'serial17 granule 480'
call check a~sequence=1,'serial17 sequence'
call check idx~pageAtOrBefore('1/29',500)~granule=0,'interleaved serial 29'
call check idx~pageAtOrBefore('2/43',150)~granule=100,'second link group'
call check idx~pageAtOrBefore('1/17',999)~granule=960,'last point'
call check idx~pageAtOrBefore('1/17',0)~granule=0,'first point'
call check idx~pageWaypoints('1/17')~items=3,'serial17 page entries'
call check idx~pageAtOrBefore('1/17',1)~byteOffset=0,'first offset'
call check src~bytesFetched=8*28,'payload never fetched'
say 'PASS multiplexed Ogg page/group/serial index: 8 pages 3 logical tracks 2 link groups'
v=.OggTestVirtual1GiB~new
i2=.SpashOggPageIndex~scan(v,128,20000,8388608)
call check i2~sourceSize>1073741824,'logical source exceeds 1GiB'
call check i2~scannedPages=16384,'virtual 1GiB page count'
call check i2~groupCount=1 & i2~trackCount=1,'virtual logical stream'
call check i2~headerBytesRead=16384*282,'virtual metadata bytes'
call check v~fetched=i2~headerBytesRead,'virtual metadata-only reads'
call check i2~waypointCount=129,'bounded sparse waypoints (BOS + 127 interval + EOS)'
deep=i2~pageAtOrBefore('1/37',14745*1024)
call check deep<>.nil,'deep page waypoint'
call check deep~byteOffset>800000000,'deep index jumps to high byte offset'
call check deep~byteOffset<1000000000,'deep index bounded offset'
say 'PASS 1GiB virtual sparse Ogg: pages='i2~scannedPages 'read='v~fetched 'waypoints='i2~waypointCount 'deep_offset='deep~byteOffset
exit 0
check: procedure
  use arg valid,message
  if \valid then do
    say 'FAIL:' message
    exit 9
  end
  return
::requires 'SpashOggPageIndex.cls'
::requires 'OggTestFixtures.cls'
