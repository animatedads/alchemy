/* Run a case image on this machine.  rexx runcases.rex IN OUT.  Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg in out .
s=charin(in,1,chars(in)); cpu=.S370Cpu~new(.context~package~findProgram("s370.isa")); cpu~channels=.S370Channels~new; cpu~load(0,s); cpu~loadPsw(cpu~peek(0,8))
t=time("E"); why=cpu~run(100000000); say why cpu~reason cpu~ic "instructions" format(time("E"),,1) "s"; call SysFileDelete out; o=.stream~new(out); o~open("write replace"); o~charout(cpu~peek(0,s~length)); o~close
::requires "S370Cpu.cls"
::requires "S370Channel.cls"
