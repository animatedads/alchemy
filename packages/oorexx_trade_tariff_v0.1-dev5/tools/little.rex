/* little.rex -- rexx tools/little.rex FROM TO CHAPTERS : a folder of lists with some chapters only, so that a test makes its books in seconds.
 *  Codes and words are cut, all else is copied; the first line of list.txt says so. Not for use: answers from it are not the list.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg from to chapters; from = from~strip("B", '"'); to = to~strip("B", '"'); if chapters == "" then do; say "rexx tools/little.rex FROM TO CHAPTERS"; exit 1; end
address system 'mkdir -p "'to'" && cp -R "'from'/." "'to'/"'
do d over .Array~of("", "/eu", "/us", "/au")
  if \SysFileExists(to || d"/list.txt") then iterate
  do name over .Array~of("codes.tsv", "words.tsv")
    s = .Stream~new(to || d"/"name); x = s~open("read"); a = s~makeArray; s~close; s = .Stream~new(to || d"/"name); x = s~open("write replace"); s~lineOut(a[1]); a~delete(1)
    do z over a; if wordPos(z~makeArray("09"x)[2]~left(2), chapters) > 0 then s~lineOut(z); end; s~close
  end
  s = .Stream~new(to || d"/list.txt"); x = s~open("read"); a = s~makeArray; s~close; a[1] = a[1] "Chapters" chapters "only, for a test."; s = .Stream~new(to || d"/list.txt"); x = s~open("write replace"); do z over a; s~lineOut(z); end; s~close
end
exit 0
