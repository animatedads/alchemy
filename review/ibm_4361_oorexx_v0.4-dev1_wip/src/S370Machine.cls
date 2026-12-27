/* S370Machine.cls - the machine: processor, channels, devices, initial program load, configuration file.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026. */
::options digits 20
::class S370Machine public
::attribute cpu get
::attribute channels get
::constant module_version "0.4-dev1"
::constant module_lastChanged "2026-12-27"
::method init
  expose cpu channels
  use arg isaPath=(.context~package~findProgram("s370.isa"))
  cpu=.S370Cpu~new(isaPath); channels=.S370Channels~new; cpu~channels=channels
  cpu~setTodBase(.S370Machine~todOf("2026-12-27","09:00:00"))
::method todOf class                                       /* a date and a time to the clock: 2**-12 microseconds since 1900 */
  use arg day,time
  parse var time h ":" m ":" s; return ((date("B",day,"I")-date("B","1900-01-01","I"))*86400+h*3600+m*60+s)*4096000000
::method attach; expose channels; use arg number,device; return channels~attach(number,device)
::method configure                                         /* lines: number kind file; absent and operation codes */
  expose cpu
  use arg path,folder
  do line over .stream~new(path)~arrayin
    parse var line n kind file rest; if n="" | n~left(1)="#" then iterate
    if n="absent" then do; cpu~absent(kind file rest); iterate; end; n=n~right(4,0)
    select case kind
      when "disk" then self~attach(n,.S370Disk~new(.S370Volume~new(folder"/"file~word(1))))
      when "console" then self~attach(n,.S370Console~new)
      when "display" then self~attach(n,.S370Display~new)
      when "output" then self~attach(n,.S370Output~new)
      when "reader" then self~attach(n,.S370Reader~new)
      when "line" then self~attach(n,.S370Line~new)
      when "tape" then self~attach(n,.S370Tape~new)
      otherwise raise syntax 40.900 array("unknown device kind",kind)
    end
  end
::method load
  expose cpu channels
  use arg n
  cpu~reset; csw=channels~ipl(n,cpu)
  if csw~subchar(5)~c2d//4\=0 | csw~subchar(6)\=="00"x then raise syntax 40.900 array("loading failed at",n,csw~c2x)
  if cpu~peek(1,1)~c2d//16<8 then cpu~load(2,x2c(n)); else cpu~load(186,x2c(n))
  if cpu~loadPsw(cpu~peek(0,8)) then raise syntax 40.900 array("bad PSW after loading",cpu~peek(0,8)~c2x)
  return self
::method run; expose cpu; use arg count; return cpu~run(count)
::requires "S370Cpu.cls"
::requires "S370Dasd.cls"
