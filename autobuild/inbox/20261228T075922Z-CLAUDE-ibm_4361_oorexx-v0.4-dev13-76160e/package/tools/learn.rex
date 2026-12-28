/* Learn the paths of a stretch of work and keep the best of them.   rexx learn.rex CONF FOLDER STATE INSTRUCTIONS FILE [HOW-MANY [HOT]]
   Then say in the configuration:  processor paths=FILE
   300 paths are kept unless another number is given; more make the interpreter's collections of garbage slower. HOT (40): so often must a place be
   come to by a branch. The file has instructions of the guest in it, so its owner's terms hold for it too.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir start n file keep hot .; if keep="" then keep=300
c=.S370Configuration~read(conf)~in(dir)~offline("tn3270 vnet"); c~processor~remove("paths"); m=c~build
if start~length>4 then .S370State~load(m,start,"changed"); else m~load(start~right(4,0))
p=.S370Paths~new; if hot\="" then p~hot=hot; p~learn(m~cpu); t=time("F"); why=m~run(n); m~cpu~trace=.nil; t=(time("F")-t)/1000000
say "learned" p~items "paths in" format(t,,1) "s," why; p~keep(keep); p~save(file); say "kept" p~items "paths," p~lines~items "lines, in" file
::requires "S370State.cls"
::requires "S370Configuration.cls"
::requires "S370Paths.cls"
