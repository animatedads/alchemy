numeric digits 30
base=63800000000000000
pcm='e803'x~copies(160); other='18fc'x~copies(160)
p=.RtpPlayout~new(3,8)
call check p~read(base)==.nil,'empty'
call check p~offer(65534,4294967040,pcm,base)=='ACCEPTED','anchor near wrap'
call check p~offer(0,64,other,base+10000)=='ACCEPTED','reordered across wrap'
call check p~offer(65535,4294967200,pcm,base+20000)=='ACCEPTED','missing predecessor arrives'
call check p~offer(0,64,other,base+20000)=='DUPLICATE','duplicate'
call check p~offer(1,225,pcm,base+20000)=='TIMESTAMP','timestamp consistency'
call check p~offer(20,3264,pcm,base+20000)=='WINDOW','bounded window'
call check p~read(base+59999)==.nil,'not early'
f=p~read(base+60000)
call check f[1]=='AUDIO' & f[2]==65534 & f[4]==pcm,'first frame'
f=p~read(base+80000)
call check f[2]==65535 & f[3]==4294967200,'second frame'
f=p~read(base+100000)
call check f[2]==0 & f[3]==64 & f[4]==other,'sequence and timestamp wrap'
f=p~read(base+120000)
call check f[1]=='CONCEALED' & f[4]=='00'x~copies(320),'loss silence'
call check p~offer(1,224,pcm,base+120000)=='LATE','late predecessor'
call check p~offer(3,544,pcm,base+120000)=='ACCEPTED','future audio'
f=p~read(base+160000)
call check f[2]==3 & f[4]==pcm,'late scheduler skips stale slot'
call check p~read(base+160000)==.nil,'no burst'
s=p~stats
call check s[1]==4 & s[2]==1 & s[3]==1 & s[4]==4 & s[5]==0,'counts'
f=p~read(base+2000000000)
call check f[1]=='CONCEALED' & p~stats[3]>90000,'bounded long pause'
call check p~close,'close'
call check p~offer(4,704,pcm,base+2000000000)=='CLOSED' & p~read(base+2000000000)==.nil,'closed stream'
call check backwards(base,pcm),'backward clock rejected'
say 'PASS RTP playout 21 assertions'
exit 0
check: procedure
 use strict arg ok,label
 if \ok then raise syntax 88.900 array('FAIL' label)
 say 'PASS' label
 return
backwards: procedure
 use strict arg base,pcm
 numeric digits 30
 p=.RtpPlayout~new
 status=p~offer(1,0,pcm,base)
 signal on syntax name denied
 frame=p~read(base-1)
 return .false
denied:
 return .true
::requires 'RtpPlayout.cls'
