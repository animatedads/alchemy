/* Expect Error 88 from the structural sidecar, not a native decode claim. */
numeric digits 30
parse arg test
p=.OggTestFixture
binary=p~page(2,17,0,0)||p~page(4,17,1,100)
src=.OggTestMemorySource~new(binary,'SOURCE-VERSION-1')
idx=.SpashOggPageIndex~scan(src,1)
blob=.SpashOggIndexSnapshot~encode(idx)
select
  when test='MALFORMED' then blob='garbage'||blob
  when test='STALE_SOURCE' then src=.OggTestMemorySource~new(binary,'DIFFERENT-IMMUTABLE-VERSION')
  when test='WRONG_SIZE' then src=.OggTestMemorySource~new(binary||'x','SOURCE-VERSION-1')
  when test='POINT_COUNT' then blob=changestr('POINTS|2','POINTS|3',blob)
  when test='TRAILER' then blob=blob||'EXTRA'
  when test='OFFSET' then blob=changestr('P|1|17|0|0|0|29|2','P|1|17|0|0|999999|29|2',blob)
  when test='SOURCE_CHANGE_AFTER_RESTORE' then do
    snapshot=.SpashOggIndexSnapshot~new(blob,src)
    src~mutateIdentity
    point=snapshot~pageAtOrBefore('1/17',0)
    end
  otherwise do
    say 'INVALID NEGATIVE' test
    exit 5
  end
end
s=.SpashOggIndexSnapshot~new(blob,src)
say 'FAIL: admitted' test
exit 0
::requires 'SpashOggPageIndex.cls'
::requires 'SpashOggIndexSnapshot.cls'
::requires 'OggTestFixtures.cls'
