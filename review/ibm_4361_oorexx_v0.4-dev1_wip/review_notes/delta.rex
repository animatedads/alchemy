/* how many 2048-byte blocks change between states of a running MVS */
numeric digits 20
parse arg conf state
m=.S370Configuration~read(conf)~in("/home/claude/s370/plain")~offline~build; .S370State~load(m,state,"changed"); a=m~cpu~memory~string
do n over .array~of(10000,100000,1000000,3000000); m~run(n); b=m~cpu~memory~string; c=0; do i=1 to b~length by 2048; if a~substr(i,2048)\==b~substr(i,2048) then c=c+1; end; say "after" n "more:" c "blocks of 8192 changed"; a=b; end
::requires "S370State.cls"
::requires "S370Configuration.cls"
