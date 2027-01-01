/* Run exactly one negative test and expect Error 88, with no silent PASS. */
numeric digits 30
parse arg test
p=.OggTestFixture
good=p~page(2,17,0,0)||p~page(4,17,1,100)
select
  when test='MAGIC' then source=.OggTestMemorySource~new('Bad!'||substr(good,5))
  when test='TRUNCATED' then source=.OggTestMemorySource~new(substr(good,1,good~length-1))
  when test='NO_BOS' then source=.OggTestMemorySource~new(p~page(0,17,0,0)||p~page(4,17,1,10))
  when test='DUPLICATE_BOS' then source=.OggTestMemorySource~new(p~page(2,17,0,0)||p~page(2,17,0,0))
  when test='SEQ_GAP' then source=.OggTestMemorySource~new(p~page(2,17,0,0)||p~page(4,17,2,10))
  when test='REVERSE_GRANULE' then source=.OggTestMemorySource~new(p~page(2,17,0,100)||p~page(4,17,1,99))
  when test='UNCLOSED' then source=.OggTestMemorySource~new(p~page(2,17,0,0)||p~page(0,17,1,10))
  when test='NO_SOURCE_ID' then source=.OggTestMemorySource~new(good,'')
  when test='CHANGING_SOURCE' then source=.OggTestMemorySource~new(good,'MUTABLE_TEST',27)
  when test='BAD_STRIDE' then do
    source=.OggTestMemorySource~new(good)
    candidate=.SpashOggPageIndex~scan(source,0)
    end
  when test='META_BUDGET' then do
    source=.OggTestVirtual1GiB~new
    candidate=.SpashOggPageIndex~scan(source,1,20000,1024)
    end
  otherwise do
    say 'INVALID NEGATIVE' test
    exit 5
  end
end
candidate=.SpashOggPageIndex~scan(source)
say 'FAIL: scanner accepted' test
exit 0
::requires 'SpashOggPageIndex.cls'
::requires 'OggTestFixtures.cls'
