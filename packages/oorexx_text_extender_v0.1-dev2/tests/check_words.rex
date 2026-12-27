/* check_words.rex - base forms, normalising, scanning, likeness, sounds, masks.  Tom Dyer; Claude (Opus 5.6). */
tx = .TextExtender~new
l = tx~language
bad = 0
n = 0
do line over .Array~of('mice mouse', 'swum swim', 'animals animal', 'bought buy', 'drove drive drove', 'driven drive driven', 'utilities utility', ,
                       'leaves leaf leave', 'found find found', 'running running run', 'happier happy', 'biggest big', 'homer homer', 'corner corner', ,
                       'xyzzy xyzzy', "dog's dog", 'news news', 'boxes box', 'stopped stop stopped')
  parse var line w want
  call same w, order(l~baseForms(w)), order(want)
end
call same 'Kaefer', l~normalise('K' || 'C3A4'x || 'fer'), 'kaefer'
call same 'ecole', l~normalise('C389'x || 'cole'), 'ecole'
call same 'masse', l~normalise('Ma' || 'C39F'x || 'e'), 'masse'
call same 'CLOB', l~normalise('CLOB'), 'clob'
/* words, with sentence and paragraph */
t = 'Dr. Tom paid $14,225.23 on 10/22/90 (100%). The mother-in-law ran!! It is mission/responsibility.' || '0A0A'x || 'New, e.g. ' || 'E2809C'x || 'this' || 'E2809D'x || ' one; a@b.com and file_name.'
got = ''
do w over .TextScanner~new(l)~scan(t)
  if w~part then iterate
  if t~substr(w~first, w~last - w~first + 1) \== w~surface then call same 'place of' w~surface, t~substr(w~first, w~last - w~first + 1), w~surface
  got = got w~surface || '/' || w~sentence || '/' || w~paragraph
end
call same 'scan', got~strip, 'Dr/1/1 Tom/1/1 paid/1/1 $14,225.23/1/1 on/1/1 10/22/90/1/1 100%/1/1 The/2/1 mother-in-law/2/1 ran/2/1 It/3/1 is/3/1 mission/3/1 responsibility/3/1 New/4/2 e.g/4/2 this/4/2 one/4/2 a@b.com/4/2 and/4/2 file_name/4/2'
call same 'no words', .TextScanner~new(l)~scan(' ... -- !! ')~items, 0
call same 'empty', .TextScanner~new(l)~scan('')~items, 0
/* likeness: letters changed, added, dropped, or two that changed places */
call same 'conpress', .TextAtom~likeness('compress', 'conpress', 0), 87.5
call same 'recieve', format(.TextAtom~likeness('receive', 'recieve', 0), , 0), 86
call same 'other letter', .TextAtom~likeness('bat', 'cat', 0), 0
call same 'same', .TextAtom~likeness('cat', 'cat', 90), 100
do line over .Array~of('Meyer M600', 'Mayer M600', 'Maier M600', 'Robert R163', 'Rupert R163', 'Ashcraft A261', 'Tymczak T522', 'Pfister P236', 'Honeyman H555')
  parse var line w want
  call same w, .TextAtom~soundex(w~lower), want
end
do line over .Array~of('username %name 1', 'name %name 1', 'names %name 0', 'compress comp% 1', 'compress c%p%s 1', 'compress c%x%s 0', 'aa a%a 1', 'a a%a 0', ,
                       'clob _lob 1', 'lob _lob 0', 'clobs _lob% 1', 'abcabd a%_d 1', 'x % 1')
  parse var line w m want
  call same w m, .TextAtom~fits(w, m~changeStr('%', '1C'x)~changeStr('_', '1D'x)), want
end
/* an index: same text twice is one, taking out takes everything out */
ix = .TextIndex~new(l)
call same 'twice', ix~add('one dog') ix~add('one dog') ix~items, '1 1 1'
x = ix~add('two dogs')
call same 'dog', ix~places('L|dog')~items, 2
call same 'gone', ix~remove('one dog') ix~remove('one dog') ix~items ix~places('L|dog')~items ix~hasTerm('N|one'), '1 0 1 1 0'
call same 'back', ix~add('one dog') ix~places('L|dog')~items, '3 2'
/* a precise index means the word as it is written */
p = .TextIndex~new(l, .true)
x = p~add('Mice and a mouse')
call same 'precise', p~contains('Mice and a mouse', tx~argument('"mice"')) p~contains('Mice and a mouse', tx~argument('"Mice"')) p~contains('Mice and a mouse', tx~argument('STEMMED FORM OF "mice"')), '0 1 1'
/* a rare word weighs more, a short text more than a long one, and the rank stays in 0 to 1 */
r = .TextIndex~new(l)
do t over .Array~of('dog cat', 'dog bird fish horse cow sheep goat hen duck', 'dog', 'zebra dog')
  x = r~add(t)
end
a = tx~argument('"dog"')
call same 'short first', (r~rank('dog', a) > r~rank('dog cat', a)) (r~rank('dog cat', a) > r~rank('dog bird fish horse cow sheep goat hen duck', a)) (r~rank('dog', a) < 1), '1 1 1'
/* classes say what they are */
do c over .Array~of(.TextIndex, .TextLanguage, .TextExtender, .TextArgument, .TextAtom, .TextThesaurus)
  call same c~id 'version', c~module_version, '0.1-dev2'
end
say word('PASS FAIL', 1 + (bad > 0)) 'words:' n 'checks,' bad 'wrong'
exit bad > 0
same:
  use arg sw, sg, sx
  n = n + 1
  if sg~string == sx~string then return
  bad = bad + 1
  say 'WRONG' sw '-- gave' sg 'and should give' sx
  return
::routine order
  use arg list
  return list~subWords~sort~makeString('L', ' ')
::requires 'TextExtender.cls'
