/* test_x86_flags.rex - x86-64 PUSHFQ, POPFQ, LAHF, SAHF (dev83). The expected numbers are what a real x86-64 processor gave.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6). */
.local~passed=0; .local~failed=0
call gives "native row 1","mov rax,15565244645733832488 / mov rbx,8484026496071295839 / add rax,rbx / lahf / movzx eax,ah / ret",23
call gives "native row 2","mov rax,634557681325065302 / mov rbx,17564215452364035611 / sub rax,rbx / pushfq / pop rax / ret",531
call gives "native row 3","mov rax,3206740364894305091 / mov rbx,1525877937429526970 / add rbx,rax / mov eax,53504 / sahf / pushfq / pop rax / ret",723
call gives "native row 4","mov rax,3205 / push rax / popfq / pushfq / pop rax / cld / ret",3719
call gives "native row 5","mov rax,3729459817593695558 / mov rbx,14500457918651337255 / add rax,rbx / lahf / movzx eax,ah / ret",130
call gives "native row 6","mov rax,17122367375436566387 / mov rbx,15150471062880664900 / sub rax,rbx / pushfq / pop rax / ret",530
call gives "native row 7","mov rax,818455350963391602 / mov rbx,562098294828159918 / add rbx,rax / mov eax,1280 / sahf / pushfq / pop rax / ret",519
call gives "native row 8","mov rax,2065 / push rax / popfq / pushfq / pop rax / cld / ret",2579
call gives "native row 9","mov rax,10152116238188884676 / mov rbx,16109997481722888934 / add rax,rbx / lahf / movzx eax,ah / ret",7
call gives "native row 10","mov rax,14692856076712629156 / mov rbx,16064585516925610343 / sub rax,rbx / pushfq / pop rax / ret",659
call gives "native row 11","mov rax,8129223536121885383 / mov rbx,2508609008951688496 / add rbx,rax / mov eax,59648 / sahf / pushfq / pop rax / ret",2755
call gives "native row 12","mov rax,3221 / push rax / popfq / pushfq / pop rax / cld / ret",3735
call gives "native row 13","mov rax,10498688864837158588 / mov rbx,234032635362725367 / add rax,rbx / lahf / movzx eax,ah / ret",146
call gives "native row 14","mov rax,3479631087637511502 / mov rbx,8245606864837397535 / sub rax,rbx / pushfq / pop rax / ret",659
call gives "native row 15","mov rax,2267597994712498057 / mov rbx,10906525359469239317 / add rbx,rax / mov eax,36608 / sahf / pushfq / pop rax / ret",647
call gives "native row 16","mov rax,2113 / push rax / popfq / pushfq / pop rax / cld / ret",2627
call gives "native row 17","mov rax,1803089557577820595 / mov rbx,1394524355639452667 / add rax,rbx / lahf / movzx eax,ah / ret",2
call gives "native row 18","mov rax,7620065077228079510 / mov rbx,11073506756314764989 / sub rax,rbx / pushfq / pop rax / ret",2707
call gives "native row 19","mov rax,14851261384613543895 / mov rbx,8605948338407959553 / add rbx,rax / mov eax,17664 / sahf / pushfq / pop rax / ret",583
call gives "native row 20","mov rax,129 / push rax / popfq / pushfq / pop rax / cld / ret",643
call gives "native row 21","mov rax,6283337906097584970 / mov rbx,10716998181488696051 / add rax,rbx / lahf / movzx eax,ah / ret",130
call gives "native row 22","mov rax,11848045146841311048 / mov rbx,11058889632780304052 / sub rax,rbx / pushfq / pop rax / ret",514
call gives "native row 23","mov rax,9305029930864015084 / mov rbx,8263653513303535082 / add rbx,rax / mov eax,41216 / sahf / pushfq / pop rax / ret",643
call gives "native row 24","mov rax,3077 / push rax / popfq / pushfq / pop rax / cld / ret",3591
call gives "native row 25","mov rax,2054613262872022905 / mov rbx,13111490642651881262 / add rax,rbx / lahf / movzx eax,ah / ret",146
call gives "native row 26","mov rax,8847801521012927913 / mov rbx,8781711909481000904 / sub rax,rbx / pushfq / pop rax / ret",518
call gives "native row 27","mov rax,7293871746739484227 / mov rbx,12416060100928094924 / add rbx,rax / mov eax,3328 / sahf / pushfq / pop rax / ret",519
call gives "native row 28","mov rax,1 / push rax / popfq / pushfq / pop rax / cld / ret",515
call gives "native row 29","mov rax,5371497284196170514 / mov rbx,14993008220891111560 / add rax,rbx / lahf / movzx eax,ah / ret",7
call gives "native row 30","mov rax,4166658185284337784 / mov rbx,16327309061117393293 / sub rax,rbx / pushfq / pop rax / ret",535
call gives "native row 31","mov rax,11600118956216965842 / mov rbx,2002553480862685962 / add rbx,rax / mov eax,62208 / sahf / pushfq / pop rax / ret",723
call gives "native row 32","mov rax,1220 / push rax / popfq / pushfq / pop rax / cld / ret",1734
call gives "native row 33","mov rax,16452242896121349858 / mov rbx,881277326882302434 / add rax,rbx / lahf / movzx eax,ah / ret",130
call gives "native row 34","mov rax,13574491512441788827 / mov rbx,1123441501430923961 / sub rax,rbx / pushfq / pop rax / ret",646
call gives "native row 35","mov rax,17025905306211720539 / mov rbx,7762461569678165452 / add rbx,rax / mov eax,55040 / sahf / pushfq / pop rax / ret",727
call gives "native row 36","mov rax,128 / push rax / popfq / pushfq / pop rax / cld / ret",642
call gives "native row 37","mov rax,5203236977477602478 / mov rbx,10120321998577858204 / add rax,rbx / lahf / movzx eax,ah / ret",146
call gives "native row 38","mov rax,8648761106712757862 / mov rbx,9303443911939454424 / sub rax,rbx / pushfq / pop rax / ret",2711
call gives "native row 39","mov rax,8113365569365085323 / mov rbx,7906159876210510771 / add rbx,rax / mov eax,35072 / sahf / pushfq / pop rax / ret",2691
call gives "native row 40","mov rax,2256 / push rax / popfq / pushfq / pop rax / cld / ret",2770
call gives "native row 41","mov rax,15617766863881976168 / mov rbx,8212308477440989185 / add rax,rbx / lahf / movzx eax,ah / ret",7
call gives "native row 42","mov rax,13314591968107380077 / mov rbx,16137503798472792638 / sub rax,rbx / pushfq / pop rax / ret",659
call gives "native row 43","mov rax,2917830492813071538 / mov rbx,10667325814802411394 / add rbx,rax / mov eax,64000 / sahf / pushfq / pop rax / ret",722
call gives "native row 44","mov rax,65 / push rax / popfq / pushfq / pop rax / cld / ret",579
call gives "native row 45","mov rax,8952996560060129506 / mov rbx,8900547766886309071 / add rax,rbx / lahf / movzx eax,ah / ret",150
call gives "native row 46","mov rax,2392239853823122919 / mov rbx,11119599116032378860 / sub rax,rbx / pushfq / pop rax / ret",2707
call gives "native row 47","mov rax,9958772470414904260 / mov rbx,15079209115790349349 / add rbx,rax / mov eax,60928 / sahf / pushfq / pop rax / ret",2758
call gives "native row 48","mov rax,2069 / push rax / popfq / pushfq / pop rax / cld / ret",2583
call gives "native row 49","mov rax,7632709330468055916 / mov rbx,1023094630891984481 / add rax,rbx / lahf / movzx eax,ah / ret",2
call gives "native row 50","mov rax,16327025352127868911 / mov rbx,1256931520268933160 / sub rax,rbx / pushfq / pop rax / ret",642
call gives "native row 51","mov rax,5065999392551183131 / mov rbx,14905945685913251899 / add rbx,rax / mov eax,64512 / sahf / pushfq / pop rax / ret",726
call gives "native row 52","mov rax,2256 / push rax / popfq / pushfq / pop rax / cld / ret",2770
call gives "native row 53","mov rax,3115886821467589865 / mov rbx,1256803239863353956 / add rax,rbx / lahf / movzx eax,ah / ret",6
call gives "native row 54","mov rax,18308353142641388363 / mov rbx,5434545947247396454 / sub rax,rbx / pushfq / pop rax / ret",642
call gives "native row 55","mov rax,9923924158981121155 / mov rbx,525570079758147311 / add rbx,rax / mov eax,64768 / sahf / pushfq / pop rax / ret",727
call gives "native row 56","mov rax,3204 / push rax / popfq / pushfq / pop rax / cld / ret",3718
call gives "native row 57","mov rax,8418641306367151646 / mov rbx,5776750671868819287 / add rax,rbx / lahf / movzx eax,ah / ret",146
call gives "native row 58","mov rax,436114230835366537 / mov rbx,2921099087293502164 / sub rax,rbx / pushfq / pop rax / ret",643
call gives "native row 59","mov rax,6445188104458464388 / mov rbx,17559134398734906408 / add rbx,rax / mov eax,41728 / sahf / pushfq / pop rax / ret",643
call gives "native row 60","mov rax,3268 / push rax / popfq / pushfq / pop rax / cld / ret",3782
call gives "bytes: LAHF after STC","stc / mov eax,0 / cmp eax,eax / stc / lahf / movzx eax,ah / ret",71
call fails "ID cannot be set","mov rax,0x200000 / push rax / popfq / ret","NOT_MODELLED"
call fails "an unwritten stack word is not flags","sub rsp,8 / popfq / ret","UNINITIALISED"
call gives "an unknown OF goes through PUSHFQ and POPFQ","mov eax,1 / shl eax,3 / pushfq / popfq / mov eax,7 / ret",7
say .passed "passed," .failed "failed"
exit .failed>0
::requires "AsmMachines.cls"
::routine gives
  use arg what,t,want
  m=built(t); how=m~run; if how="RETURNED" then v=m~cpu~resultValue; else v=how
  if how\=="RETURNED" then if m~fault\==.nil then v=m~fault~code m~fault~message
  if v==want then .local~passed=.passed+1; else do; .local~failed=.failed+1; say "FAILED" what": got" v", want" want; end
::routine fails
  use arg what,t,code
  m=built(t); how=m~run; got="no fault"; if m~fault\==.nil then got=m~fault~code
  if got~pos(code)>0 then .local~passed=.passed+1; else do; .local~failed=.failed+1; say "FAILED" what": got" got", want" code; end
::routine built
  use arg t
  a=.array~new
  do while t\==""
    parse var t l " / " t
    a~append(l)
  end
  return .AsmMachines~build("x86-64",a~makeString("L","0A"x))
