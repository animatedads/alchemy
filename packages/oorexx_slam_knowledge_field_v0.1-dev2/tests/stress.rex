parse arg folder n
numeric digits 20
src=.KnowledgeSource~new('enwiki','2026-11-01',copies('a',64),'https://dumps.wikimedia.org/test','CC-BY-SA-4.0')
file=folder'/stress-'n'.xml'
s=.Stream~new(file)
if s~open('write replace') \== 'READY:' then exit 1
s~lineout('<mediawiki xmlns="http://www.mediawiki.org/xml/export-0.11/"><siteinfo><dbname>enwiki</dbname></siteinfo>')
payload=copies('Test naval &amp; transport. ',32)
do i=1 to n
  s~lineout('<page><title>Fixture 'i'</title><ns>0</ns><id>'i'</id><revision><id>'||(i+100000)||'</id><model>wikitext</model><format>text/x-wiki</format><text>'payload'</text></revision></page>')
end
s~lineout('</mediawiki>')
s~close
r=.WikiExportReader~new(file,src,4096,8192,16384)
count=0
call time 'R'
do forever
  a=r~next
  if a==.nil then leave
  count+=1
  if a~reference~pageId \== count | \a~eligible then do
    say 'FAIL sequence' count
    exit 1
  end
end
if count \= n | \r~complete | r~peakBuffer > 12288 then do
  say 'FAIL bounded stream'
  exit 1
end
say 'pages='count 'bytes='r~bytesRead 'peakBuffer='r~peakBuffer 'seconds='time('E')
exit 0
::requires 'WikiExport.cls'
