numeric digits 18
n=0
/* 16000 Hz S16LE, two radically distinct square-wave spectra. */
pcmA=copies(copies('1027'x,2)||copies('F0D8'x,2),800)
pcmB=copies(copies('1027'x,16)||copies('F0D8'x,16),100)
pcm=pcmA||pcmB
labels=.array~of(.array~of('AA',0,200),.array~of('B',200,400))
a=SpearTemporalObserve(pcm,labels)
call check a~items=2 & a[1][2]=40 & a[2][2]=40,'5 ms center ticks'
call check a[1][3][1][1]+a[1][3][2][1]+a[1][3][3][1]=40,'phase counts reconcile'
short=SpearTemporalObserve(pcm,.array~of(.array~of('T',0,5),.array~of('D',5,15)))
call check short[1][2]=1 & short[1][3][2][1]=1 & short[2][2]=2 & short[2][3][1][1]=1 & short[2][3][3][1]=1,'brief events include body or onset/release'
params=.array~new
do row over a
  m=SpearTemporalFit(.array~of(row),4)
  call check m~items=1 & m[1][5]=40,'sparse cluster reduces to one prototype'
  g=.array~new
  do j=1 to 3
    q=m[1][6][j]; g~append(.array~of(q[2],q[3]))
  end
  params~append(.array~of(row[1]||'.01',row[1],m[1][3],m[1][4],1,g))
end
s=SpearTemporalDecode(pcm,params,3,1)
last=0; seen=.directory~new
do seg over s
  if seg[3]\=last | seg[4]<=seg[3] then exit 1
  last=seg[4]; seen[seg[2]]=1
end
call check last=80 & seen~items=2,'temporal decoder covers waveform and distinguishes both labels'
call check s[1][2]=='AA' & s[s~items][2]=='B','acoustic order preserved'
call check s~toString('L',' ')\=='','nonempty result'
pieces=.array~new
do i=1 to 60; pieces~append(a[1]); end
do i=1 to 60; pieces~append(a[2]); end
cl=SpearTemporalFit(pieces,4); cl2=SpearTemporalFit(pieces,4)
call check cl~items=2 & cl[1][2]=60 & cl[2][2]=60 & cl[1][5]+cl[2][5]=4800,'two distinct acoustic prototypes retain all support'
call check cl[1][6][4][2]~toString('L',' ')==cl2[1][6][4][2]~toString('L',' '),'deterministic fit'
say n 'temporal checks passed' 
exit 0
check:
 use arg ok,label
 if \ok then do; say 'FAIL' label; exit 1; end
 say 'PASS' label; n+=1
 return
::requires 'speartemporal' LIBRARY
