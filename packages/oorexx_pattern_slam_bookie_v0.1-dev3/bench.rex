/* bench.rex -- encode, decode, verify and time one bookie configuration.
   Written by Claude (Opus 5.5) for the pattern-slam-bookie lane.
   usage: rexx bench.rex corpusfile tag [key=value ...]
   Prints one line: RESULT tag corpus bytes_in bytes_out bpc enc_s dec_s EXACT|MISMATCH */
parse arg corpus tag opts
if tag='' then do
  say 'usage: rexx bench.rex corpusfile tag [key=value ...]'
  exit 2
end
here=filespec('location',parse_source())
work='/tmp/bench_'tag
t0=time('E')
address system 'rexx' here'bookie.rex e' corpus work'.bk' opts '>/dev/null 2>&1'
t1=time('E')
address system 'rexx' here'bookie.rex d' work'.bk' work'.dec' opts '>/dev/null 2>&1'
t2=time('E')
a=charin(corpus,1,chars(corpus)); call stream corpus,'c','close'
b=charin(work'.dec',1,chars(work'.dec')); call stream work'.dec','c','close'
nout=chars(work'.bk'); call stream work'.bk','c','close'
if a==b then verdict='EXACT'
else verdict='MISMATCH'
bpc=format(nout*8/length(a),1,3)
say 'RESULT' tag filespec('name',corpus) length(a) nout bpc format(t1,,1) format(t2-t1,,1) verdict
exit 0

parse_source: procedure
  parse source . . me
  return me
