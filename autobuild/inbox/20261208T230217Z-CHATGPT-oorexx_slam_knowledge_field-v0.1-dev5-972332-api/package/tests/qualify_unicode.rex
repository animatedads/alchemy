/* Literal UTF-8 byte validation, XML scalar bounds and canonical fidelity. */
use strict arg folder
src=.KnowledgeSource~new('enwiki','2026-11-01',copies('a',64),'https://dumps.wikimedia.org/test','CC-BY-SA-4.0')
head='<mediawiki xmlns="http://www.mediawiki.org/xml/export-0.11/"><siteinfo><dbname>enwiki</dbname></siteinfo>'
tail='</mediawiki>'
prefix='<page><title>Unicode</title><ns>0</ns><id>1</id><revision><id>2</id><model>wikitext</model><format>text/x-wiki</format>'
suffix='</revision></page>'
composed='C3A9C3A9'x
decomposed='65CC8165CC81'x
/* RFC 3629 boundary cases, plus XML U+FFFD and legitimate tabs/LF. */
literal='097FC280DFBFE0A080ED9FBFEE8080EFBFBDF0908080F48FBFBF0A'x
tests=0
do chunk over .Array~of(1,2,3,4,7,64,65536)
  do value over .Array~of(literal,composed,decomposed)
    xml=head||prefix||'<text bytes="'value~length'">'||value||'</text>'||suffix||tail
    r=.WikiExportReader~new(writeFile(xml),src,chunk)
    a=r~next
    call check a~available & a~content == value & a~decodedBytes == value~length, 'literal UTF-8 preserved'
    call check r~next == .nil & r~complete, 'complete UTF-8'
  end
  xml=head||prefix||'<text bytes="4">&#xE9;&#233;</text>'||suffix||tail
  r=.WikiExportReader~new(writeFile(xml),src,chunk)
  a=r~next
  call check a~content == composed & a~decodedBytes == 4, 'entity decoding stays byte-exact'
  call check r~next == .nil & r~complete, 'complete entity input'
  /* Equal human-readable text is not a license to rewrite source bytes. */
  xml=head||prefix||'<text bytes="6" sha1="'copies('a',31)'">'||composed||'</text>'||suffix||tail
  call rejects xml, 'text byte count mismatch',chunk,0
  r=.WikiExportReader~new(writeFile(xml),src,chunk,8388608,16777216,64,.nil,1)
  a=r~next
  call check a~availabilityReason == 'BYTE_MISMATCH' & a~content == '' & a~decodedBytes == 4 & a~declaredBytes == '6', 'no automatic normalization'
  call check r~next == .nil & r~complete, 'complete quarantine'
  /* Invalid UTF-8 cannot be made eligible or quarantined by a byte count. */
  do bad over .Array~of('00'x,'01'x,'0B'x,'1F'x,'80'x,'BF'x,'C080'x,'C1BF'x,'C220'x,'E08080'x,'EDA080'x,'EFBFBE'x,'EFBFBF'x,'F0808080'x,'F4908080'x,'F5808080'x,'FF'x,'E282'x)
    xml=head||prefix||'<text bytes="'bad~length'">'||bad||'</text>'||suffix||tail
    call rejects xml, 'UTF-8',chunk,1, bad == 'EFBFBE'x | bad == 'EFBFBF'x
  end
  call rejects head~changeStr('enwiki','enwiki'||'00'x)||prefix||'<text>good</text>'||suffix||tail,'UTF-8',chunk,1
  call rejects head||prefix||'<text>good</text>'||suffix||tail||'F09080'x,'truncated UTF-8',chunk,1
  call rejects '<?xml version="1.0" encoding="ISO-8859-1"?>'||head||tail,'unsupported XML encoding',chunk,1
  call rejects '<?xml version="1.1" encoding="UTF-8"?>'||head||tail,'unsupported XML version',chunk,1
end
say tests 'Unicode assertions passed'
exit 0
writeFile:
  procedure expose folder
  use strict arg data
  file=folder'/unicode.xml'
  out=.Stream~new(file)
  if out~open('write replace') \== 'READY:' then exit 1
  out~charout(data)
  out~close
  return file
check:
  procedure expose tests
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  tests+=1
  return
rejects:
  procedure expose folder src tests
  use strict arg xml,expected,chunk,budget,scalar=.false
  r=.WikiExportReader~new(writeFile(xml),src,chunk,8388608,16777216,64,.nil,budget)
  signal on syntax name caught
  do while r~next \== .nil
    nop
  end
  say 'FAIL accepted' expected 'chunk' chunk
  exit 1
caught:
  info=condition('O')
  desc=info['MESSAGE']
  if desc == .nil then desc=info['ERRORTEXT']
  if scalar then expected='invalid XML scalar'
  call check desc~pos(expected) > 0, 'expected' expected 'actual' desc 'chunk' chunk
  call check r~finished & \r~complete & r~quarantined == 0, 'failure is not quarantine'
  return
::requires 'WikiExport.cls'
