use strict arg folder
src=.KnowledgeSource~new('enwiki','2026-11-01',copies('a',64),'https://dumps.wikimedia.org/test','CC-BY-SA-4.0')
head='<mediawiki xmlns="http://www.mediawiki.org/xml/export-0.11/"><siteinfo><dbname>enwiki</dbname></siteinfo>'
tail='</mediawiki>'
page='<page><title>x</title><ns>0</ns><id>1</id><revision><id>2</id><model>wikitext</model><format>text/x-wiki</format><text>good</text></revision></page>'
tests=0
call rejects '<!DOCTYPE mediawiki SYSTEM "file:///etc/passwd">'head||page||tail,'DTD'
call rejects head||page||'</wrong>','mismatched close'
call rejects head||page,'incomplete XML'
call rejects head||page||tail||'garbage','text outside'
call rejects head~changeStr('enwiki','dewiki')||page||tail,'wrong wiki'
call rejects head~changeStr('http://www.mediawiki.org/xml/export-0.11/','urn:other')||page||tail,'unsupported export namespace'
call rejects head||page~changeStr('<text>good</text>','<text>&bogus;</text>')||tail,'unknown XML entity'
call rejects head||page~changeStr('<text>good</text>','<text>&#xD800;</text>')||tail,'invalid XML scalar'
call rejects head||page~changeStr('<text>good</text>','<text>bad & broken</text>')||tail,'invalid entity'
call rejects head||page~changeStr('<text>good</text>','<text><not-wikitext/></text>')||tail,'nested element'
call rejects head||page~changeStr('<text>good</text>','<text bytes="7">good</text>')||tail,'text byte count mismatch'
call rejects head||page~changeStr('<text>good</text>','<text bytes="7"/>')||tail,'text byte count mismatch'
call rejects head||page~changeStr('<text>good</text>','<text bytes="7" sha1="invalid"/>')||tail,'text byte count mismatch'
call rejects head||page~changeStr('<text>good</text>','<text bytes="7" sha1="'copies('a',31)'">good</text>')||tail,'text byte count mismatch'
call rejects head||page~changeStr('<text>good</text>','<text bytes="7" sha1="'copies('a',31)'"> </text>')||tail,'text byte count mismatch'
call rejects head||page~changeStr('<text>good</text>','<text bytes="999999999999999999999999"/>')||tail,'invalid text byte count'
call rejects head||page~changeStr('<text>good</text>','<text bytes="4" bytes="4">good</text>')||tail,'duplicate attribute'
call rejects head||page~changeStr('<text>good</text>','<text deleted="deleted">good</text>')||tail,'unavailable text has content'
call rejects head||page~changeStr('<text>good</text>','<text location="https://example.invalid/">good</text>')||tail,'unavailable text has content'
call rejects head||page~changeStr('<id>2</id>','<id>2</id><id>3</id>')||tail,'duplicate revision'
call rejects head||page~changeStr('</revision>','</revision><revision/>')||tail,'duplicate rev'
call rejects head||page~changeStr('<text>good</text>','')||tail,'missing revision text'
call rejects head||page~changeStr('<title>x</title>','<title/>')||tail,'missing title'
call rejects head||page~changeStr('<id>1</id>','<id>0</id>')||tail,'Zero identity'
call rejects head||page~changeStr('<text>good</text>','<text xmlns="urn:evil">good</text>')||tail,'namespace redeclaration'
call rejects head||page~changeStr('good',copies('x',400))||tail,'text node limit',64,256,2048
call rejects head||page~changeStr('good',copies('x',240))||tail,'page limit',64,256,256
call rejects head||page~changeStr('<model>','<unknown>')||tail,'unexpected revision field'
call rejects head||page~changeStr('<text>good</text>','<text>'||copies('x',20000)||'</text>')||tail,'text node limit',128,512,32768
call rejects head||page~changeStr('<contributor>','')||tail||tail,'unexpected close'
call rejects head||page||tail||head||tail,'expected one mediawiki root'
call rejects head||page~changeStr('<text>good</text>','<text')||tail,'invalid element name'
say tests 'rejection assertions passed'
exit 0
rejects:
  procedure expose folder src tests
  use strict arg xml, expected, chunk=64, limit=8388608, maxPage=16777216
  file=folder'/reject-'tests'.xml'
  out=.Stream~new(file)
  if out~open('write replace') \== 'READY:' then exit 1
  out~charout(xml)
  out~close
  r=.WikiExportReader~new(file,src,chunk,limit,maxPage)
  signal on syntax name caught
  do while r~next \== .nil
    nop
  end
  say 'FAIL accepted' expected
  exit 1
caught:
  info=condition('O')
  desc=info['MESSAGE']
  if desc == .nil then desc=info['ERRORTEXT']
  if desc~pos(expected) = 0 then do
    say 'FAIL expected' expected 'actual' desc
    exit 1
  end
  if \r~finished | r~complete then do
    say 'FAIL error state'
    exit 1
  end
  tests+=1
  return
::requires 'WikiExport.cls'
