/* Cross-check both manifests, including restoration between requests. */
a=.ApiReview~new
b=.ApiReview~new
f=.stream~new('evidence/website.txt')
seen=.set~new
do while f~lines>0
  parse value f~linein with path git review candidate more
  if seen~hasIndex(path) | more \== '' then exit 1
  seen~put(path)
  if git <> "-" | review <> "-" then do
    if a~handle("PAIR" git review,.nil) \== "SAME" then exit 2
  end
  resultCode=b~handle('PAIR' git candidate,.nil)
  if resultCode \== 'SAME' then say resultCode path
  prior=b~state
  b=.ApiReview~new
  b~state=prior
end
say a~state ';' b~state
if a~state \== '82 0 0 0 0' then exit 3
if b~state \== '73 6 3 3 0' then exit 4
c=.ApiReview~new
x=copies('1',64)
if c~handle('PAIR' x left(x,63)'2',.nil) \== 'CHANGED' then exit 5
if c~handle('PAIR' copies('a',64) copies('A',64),.nil) \== 'SAME' then exit 6
do bad over .array~of('PAIR - -','PAIR - z','PAIR - 'copies('G',64),'PAIR - '||x' extra','ACTIVATE','PAIR '||x)
  if c~handle(bad,.nil) \== 'INVALID' then exit 7
end
if c~handle('SUMMARY',.nil) \== 'TOTAL 1 1 0 0 6' then exit 8
say 'PASS native review'
::requires 'ApiReview.cls'
