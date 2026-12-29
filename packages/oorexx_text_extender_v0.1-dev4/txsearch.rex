/* txsearch.rex - search a folder of text files, a paragraph at a time, best first.                           */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 Dec 2026.                                             */
/* usage: rexx txsearch.rex <folder> [ending, *.md if none] <search argument>                                 */
/*   rexx txsearch.rex /home/me/notes '"kill" IN SAME SENTENCE AS "restart"'                                  */
/*   rexx txsearch.rex /home/me/notes *.txt 'IS ABOUT "how to install a printer"'                             */
parse arg folder rest
rest = rest~strip
if rest~left(1) == '*' then parse var rest ending rest
else ending = '*.md'
if folder == '' | rest~strip == '' then do
  say 'usage: rexx txsearch.rex <folder> [ending, *.md if none] <search argument>'
  say '  e.g. rexx txsearch.rex notes ''"disk" & NOT "cat"'''
  exit 2
end
tx = .TextExtender~new
signal on syntax name wrong
argument = tx~argument(rest~strip)
signal off syntax
ix = .TextIndex~new(tx~language)
where = .StringTable~new
call SysFileTree folder~strip('T', '/')'/'ending, 'file.', 'FOS'
do i = 1 to file.0
  s = .Stream~new(file.i)
  if s~open('read') \== 'READY:' then iterate
  if s~chars > 0 then text = s~charIn(1, s~chars)~changeStr('0D'x, '')
  else text = ''
  s~close
  do p over text~makeArray('0A0A'x)
    p = p~strip
    if p == '' then iterate
    d = ix~add(p)
    if \where~hasIndex(d) then where[d] = file.i
  end
end
order = .Array~new
do d over ix~search(argument)~allIndexes
  order~append(format(1 - ix~rank(ix~documents[d]~text, argument), 1, 4) d~right(9, '0'))
end
shown = 0
do o over order~sort
  if shown = 10 then leave
  shown = shown + 1
  d = o~word(2)~strip('L', '0')
  say format(1 - o~word(1), 1, 2) where[d]
  h = ix~highlight(ix~documents[d]~text, argument)
  a = max(1, h~pos('<<') - 120)
  say '    'h~substr(a, 300)~translate(' ', '0A09'x)~space
end
say order~items 'of' ix~items 'paragraphs in' file.0 'files'
exit order~items = 0
wrong:
  say condition('O')~message
  exit 2
::requires 'TextExtender.cls'
