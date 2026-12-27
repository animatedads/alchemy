numeric digits 30
/* Safety30 candidate5-reset: low-overhead real-Jay reset/trajectory landmark probe. */
parse arg mediaDir chunks chunkTicks
if mediaDir='' then mediaDir='/mnt/data/mvt_full_media'
if chunks='' then chunks=10
if chunkTicks='' then chunkTicks=5000
media350=.IBM370CCKDMedia~new(mediaDir||'/mvtres.350','MVTRES','095B44517A85BFDD65764D22AF8378E30C1437CD8539ED582E1EB45FEA7C5B49')
media150=.IBM370CCKDMedia~new(mediaDir||'/sysres.150','SYSRES','27A78B1408545B2A021E3C7F11A9AB309B3E73BEC2BC090F4540DF63656A68')
media151=.IBM370CCKDMedia~new(mediaDir||'/work01.151','WORK01','92C6E32081959A9ECD3F5C76181A05CAAE213B8DCF1A73BB25E0F65CB9C8E4B5')
media152=.IBM370CCKDMedia~new(mediaDir||'/herc01.152','HERC01','B94F7D797920F1460E217225EF5847F99F3CE834808A6C39DBAB1928A5677A24')
media153=.IBM370CCKDMedia~new(mediaDir||'/spool1.153','SPOOL1','D32E6589139CFA2310F2542D4EE4526AB820C8F155B8574DF1951F478D292FBF')
media351=.IBM370CCKDMedia~new(mediaDir||'/dlib01.351','DLIB01','F0154182D3EDDD80A343B323197A5CB70288728365A1D86C306320DE2BA99A65')
media352=.IBM370CCKDMedia~new(mediaDir||'/work02.352','WORK02','B10F01CEC8F09E091AB09E33721966118B3590FF1DC3CDACA9BF021EA79A173B')
m=.IBM4361Machine~new(16777216); m~powerOn
m~attachDevice(.IBM3330Device~new(x2d('0350'),media350))
m~attachDevice(.IBM3330Device~new(x2d('0150'),media150))
m~attachDevice(.IBM3330Device~new(x2d('0151'),media151))
m~attachDevice(.IBM3330Device~new(x2d('0152'),media152))
m~attachDevice(.IBM3330Device~new(x2d('0153'),media153))
m~attachDevice(.IBM3330Device~new(x2d('0351'),media351))
m~attachDevice(.IBM3330Device~new(x2d('0352'),media352))
m~attachDevice(.IBM1403Device~new(x2d('000E')))
m~attachDevice(.IBM1403Device~new(x2d('001E')))
c3215=.IBM3215Device~new(x2d('001F')); m~attachDevice(c3215)
do d=x2d('00C0') to x2d('00C7'); m~attachDevice(.IBM3270Device~new(d,1)); end
m~initialProgramLoad(x2d('0350'))
call snap 'IPL',m
last3270=0
last3215=0
do n=1 to chunks
  st=m~runTicks(chunkTicks)
  call snap 'CHUNK'||n||':'||st,m
  if c3215~outputRecordCount>last3215 then do
    say '3215_OUT delta='||(c3215~outputRecordCount-last3215); last3215=c3215~outputRecordCount
  end
  out=0
  do d=x2d('00C0') to x2d('00C7'); out=out+m~channels~device(d)~outputRecordCount; end
  if out>last3270 then do; say '3270_OUT delta='||(out-last3270); last3270=out; end
  if st<>'LIMIT' then leave
end
exit 0
snap: procedure
  use arg label,m
  say label 'IC='||m~cpu~instructionCount 'IA='||d2x(m~cpu~psw~instructionAddress,6) 'PSW='||m~cpu~psw~rawHex,
    'CR0='||d2x(m~cpu~cr(0),8) 'CR2='||d2x(m~cpu~cr(2),8) 'CR14='||d2x(m~cpu~cr(14),8) 'CR15='||d2x(m~cpu~cr(15),8),
    'IT='||m~storage~fetchHex(80,4) 'CT='||m~clock~cpuTimer 'activeIO='||m~channels~activeProgramNumbers~items 'completedIO='||m~channels~completedStatusCount
return
::requires 'IBM4361.cls'
::requires 'IBM370DASD.cls'
