/* Generate and validate a 125 second purely synthetic recording/model
   used by the integration shell test, not private profile audio. */
parse arg out
if out=='' then exit 2
numeric digits 18
a=copies(copies('1027'x,2)||copies('F0D8'x,2),800)
b=copies(copies('1027'x,16)||copies('F0D8'x,16),100)
pcm=a||b
rows=SpearRollingObserve(pcm,.array~of(.array~of('AA',0,200),.array~of('B',200,400)))
f=.stream~new(out||'/synthetic-model.tsv'); f~open('WRITE REPLACE'); f~lineout(.SpearTemporalModel~header)
do row over rows
  m=SpearTemporalFit(.array~of(row),1)
  q=m[1]
  v=.array~of(row[1]||'.01',row[1],q[2],q[7],q[3],q[4],q[5])
  do g over q[6]; v~append(g[1]); v~append(g[2]~toString('L',' ')); v~append(g[3]~toString('L',' ')); end
  f~lineout(v~toString('L','09'x))
end
f~close
long=copies(pcm,312)||a||b||a /* 125400 ms */
f=.stream~new(out||'/synthetic.s16le'); f~open('WRITE REPLACE'); f~charout(long); f~close
if length(.SpearRollingAudio~slice(out||'/synthetic.s16le',0,120000))\=3840000 then exit 3
if .SpearRollingAudio~slice(out||'/synthetic.s16le',0,120000)\==left(long,3840000) then exit 3
say 'PASS exact 120-second two-slice assembly'
::requires 'lib/rolling.cls'
