/* S370Machine.cls - the machine: processor, channels, devices, initial program load, and running it by the clock on the wall.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026. */
::options digits 20
::class S370Machine public
::attribute cpu get
::attribute channels get
::attribute connections
::attribute configuration
::constant module_version "0.4-dev20"
::constant module_lastChanged "2026-12-27"
::method init
  expose cpu channels
  use arg isaPath=(.context~package~findProgram("s370.isa"))
  cpu=.S370Cpu~new(isaPath); channels=.S370Channels~new; cpu~channels=channels; self~connections=.array~new; self~configuration=.nil
  cpu~setTodBase(.S370Machine~todOf("2026-12-27","09:00:00"))
::method todOf class                                       /* a date and a time to the clock: 2**-12 microseconds since 1900 */
  use arg day,time
  parse var time h ":" m ":" s; return ((date("B",day,"I")-date("B","1900-01-01","I"))*86400+h*3600+m*60+s)*4096000000
::method attach; expose channels; use arg number,device; device~machine=self; return channels~attach(number,device)
::method connection; use arg n; return self~channels~device(n)~connection
::method poll                                              /* let everything outside have its say */
  some=.false; do c over self~connections; if c~poll then some=.true; end; return some
::method close; do c over self~connections; c~close; end
::method load
  expose cpu channels
  use arg n
  cpu~reset; channels~reset; if cpu~coupling\==.nil then cpu~coupling~rejoin(cpu~member); csw=channels~ipl(n,cpu)
  if csw~subchar(5)~c2d//4\=0 | csw~subchar(6)\=="00"x then raise syntax 40.900 array("loading failed at" n csw~c2x)
  if cpu~peek(1,1)~c2d//16<8 then cpu~load(2,x2c(n)); else cpu~load(186,x2c(n))
  if cpu~loadPsw(cpu~peek(0,8)) then raise syntax 40.900 array("bad PSW after loading" cpu~peek(0,8)~c2x)
  return self
/* without paced the clock jumps over every wait, and the machine stops when only a person could go on.
   With paced (cpu~paced=.true) a wait lasts as long as it says, unless the clock is behind the one on the wall */
::method run
  expose cpu channels wall
  use arg count,until=.nil                                 /* until: an object with done(machine), asked at every stop to look around */
  if \var("wall") then wall=time("F")-cpu~now%10; end=cpu~ic+count; slice=50000; if cpu~paced then slice=10000            /* somebody is waiting: look outside more often */
  do while cpu~ic<end
    self~poll; if until\==.nil then if until~done(self) then return "DONE"
    why=cpu~run(min(slice,end-cpu~ic)); if why="LIMIT" then iterate
    if why\="NAP" & why\="IDLE" & why\="WAIT" then return why
    if self~poll then iterate
    if \cpu~paced then if why="NAP" then do; cpu~skip(cpu~napFor); iterate; end; else return why
    n=2500000; if why="NAP" then n=cpu~napFor
    ahead=(cpu~now+n)%10-(time("F")-wall)                   /* microseconds before the wall gets there */
    if ahead<=0 then do; cpu~skip(n); iterate; end
    t=min(ahead,250000); self~rest(t/1000000); if t=ahead then cpu~skip(n); else cpu~skip(max(0,min(n,(time("F")-wall)*10-cpu~now)))
  end
  return "LIMIT"
::method rest private                                      /* until then, or until a terminal sends something */
  use arg seconds
  s=.array~new; do c over self~connections; do x over c~sockets; s~append(x); end; end
  if s~items=0 then call SysSleep seconds; else s[1]~select(s,.array~new,.array~new,seconds)
::requires "S370Cpu.cls"
::requires "S370Channel.cls"
