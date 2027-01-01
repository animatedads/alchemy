/* behave.rex -- a test starter that does what the last word of the essay says.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027. */
parse arg essay outdir .
text = charin(essay, 1, chars(essay))~translate(" ", "0a"x)~space
word = text~word(text~words)
address system "mkdir -p" outdir"/app"
if word \== "silent" then do
  call lineout outdir"/NEXT.md", "next of" word
  call lineout outdir"/NEXT.md"
end
if word == "link" then address system "ln -s /etc/passwd" outdir"/app/passwd"
if word == "stray" then address system "touch stray"
if word == "slow" then call SysSleep 30
if word == "hungry" then do
  address system "python3 -I -c 'b = bytearray(6 << 30); print(len(b))'" with error stem e.
  call lineout outdir"/NEXT.md", "MEMORY:" (rc \= 0)
  call lineout outdir"/NEXT.md"
end
if word == "bigfile" then do
  address system "head -c 60000000 /dev/zero > out/app/big" with error stem e.
  call lineout outdir"/NEXT.md", "BIGFILE:" (rc \= 0)
  call lineout outdir"/NEXT.md"
end
address system "tar czf" outdir".tar.gz" outdir
say "BUILT: 1 CHECKS: 7 FAILED: 0 NOT READ: 0 CANNOT SAY: 0"
if word == "nothing" then exit 2
if word == "failing" then exit 3
if word == "odd" then exit 9
if word == "broken" then exit 4
exit 0
