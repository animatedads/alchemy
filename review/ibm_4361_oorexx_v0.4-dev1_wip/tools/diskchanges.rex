/* What a job wrote on one disk, as a file to lay over the image at every load.  rexx diskchanges.rex CONF FOLDER BEFORE AFTER UNIT OUT
   BEFORE and AFTER are states of the same machine, before and after the job. The configuration then says   disk UNIT volume=... changes=OUT
   Only for libraries and the like: a job that also wrote on other disks needs those as well, and page and spool volumes are not meant for it.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir before after unit out .; if out="" then do; say "rexx diskchanges.rex CONF FOLDER BEFORE AFTER UNIT OUT"; exit 2; end
a=open(before); b=open(after); unit=unit~right(4,0); old=a~channels~device(unit)~volume; new=b~channels~device(unit)~volume; n=new~keepTracks(out,old~changed)
say n "tracks of" new~serial "in" out; do u over b~channels~numbers; d=b~channels~device(u); if d~isA(.S370Disk) & u\==unit then do; k=0; e=a~channels~device(u)~volume~changed; do t over d~volume~changed~allIndexes; x=e[t]; if x==.nil then k=k+1; else if .S370Volume~packTrack(x)\==.S370Volume~packTrack(d~volume~changed[t]) then k=k+1; end; if k>0 then say "  also written:" u d~volume~serial k "tracks, not in it"; end; end
exit 0
open: procedure expose conf dir; m=.S370Configuration~read(conf)~in(dir)~offline("tn3270 vnet cards services")~build; .S370State~load(m,arg(1),"changed"); return m
::options digits 20
::requires "S370State.cls"
::requires "S370Configuration.cls"
