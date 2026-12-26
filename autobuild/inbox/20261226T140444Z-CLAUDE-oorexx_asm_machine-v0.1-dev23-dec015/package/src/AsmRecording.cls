/* AsmRecording.cls - asks for a run that happens elsewhere, and reads what came back.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *   request=.AsmRecording~request(machine,mostSteps,faults)          text for asmRun, in a µMI or anywhere
 *   r=.AsmRecording~new(request,answer)
 *   r~machine      an AsmMachine with the whole tape: back, forward, goTo, tapeAt, lastChange, memory and registers.
 *                  It cannot run: step is refused (RECORDED_ONLY), so no program is ever interpreted on this side.
 *   r~outcome steps value refusal notes
 * The answer comes from a guest that ran a stranger's program: every line is checked, and nothing in it is run. */
::requires "AsmRun.cls"
::options digits 45

::class AsmRecording public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-24"
::attribute machine get
::attribute outcome get
::attribute steps get
::attribute value get
::attribute refusal get
::method request class
  use arg machine,mostSteps=20000,faults=(.array~new),mostBytes=7000000
  t="ASM_RUN 1"||"0A"x||"LIMIT" mostSteps mostBytes||"0A"x
  do f over faults; t=t||"FAULT" f[1] f[2] textFor(f[3]) f[4]||"0A"x; end
  return t||"STATE"||"0A"x||.AsmState~new~freeze(machine)~encoded
::method init
  expose machine outcome steps value refusal
  use strict arg request,answer
  p=request~pos("0A"x||"STATE"||"0A"x)
  if p=0 then call fault "BAD_REQUEST","this is not ASM_RUN 1"
  machine=.AsmState~new~thaw(request~substr(p+7))
  signal on syntax name broken
  self~read(answer)
  return
broken:
  co=condition("O"); f=faultFrom(co)
  if f~code=="INTERNAL_ERROR" then f=.AsmFault~new("BAD_RECORD","a line cannot be read:" co~message)
  raise syntax 93.900 array(f)
::method bad private
  use arg text
  call fault "BAD_RECORD",text
::method read private
  expose machine outcome steps value refusal
  use arg answer
  if answer~left(16)\=="ASM_RECORDING 1"||"0A"x | answer~right(1)\=="0A"x then self~bad("this is not a whole ASM_RECORDING 1")
  modules=.directory~new; modules["C"]=machine~cpu; modules["E"]=machine~environment; i=0
  do m over machine~memories; i=i+1; modules[i]=m; end
  i=0
  do d over machine~devices; i=i+1; modules["D"i]=d; end
  frames=.array~new; f=machine~cpu~at("FRAMES")
  do while f\==.nil; frames~insert(f,.nil); f=f~parent; end
  code=.array~new; tape=.array~new; first=machine~steps; notes=.array~new; ended=.false; at=0
  lines=answer~makearray("0A"x)
  do l over lines
    at=at+1
    if at=1 then iterate
    if ended then self~bad("something follows the end")
    parse var l tag rest
    select case tag
      when "I" then do
        parse var rest id a n line m text more
        if id\=code~items+1 | more\=="" then self~bad("an instruction is out of order")
        x=.AsmInstruction~new(x2d(a)); x~length=self~count(n); x~mnemonic=textOf(m); x~text=textOf(text); x~rep=self~count(line)
        code~append(x)
      end
      when "F" then do
        parse var rest id parent back sp line n rest
        if id\=frames~items+1 | self~count(parent)>=id then self~bad("a call is out of order")
        saved=.array~new
        do self~count(n); parse var rest r v k rest; saved~append(.array~of(textOf(r),self~count(v),self~bits(k))); end
        if line\==-1 then line=self~count(line)            /* -1: an interrupt */
        f=.nil
        if parent>0 then f=frames[parent]
        frames~append(.AsmFrame~new(f,self~count(back),self~count(sp),saved,line))
      end
      when "S" then do
        parse var rest id rest
        x=.nil; line=0
        if self~count(id)>0 then do
          x=code[id]
          if x==.nil then self~bad("a step names an instruction that was not given")
          line=x~rep
        end
        c=.array~new
        do while rest\==""
          parse var rest m key a b rest
          if b=="" then self~bad("a change is cut short")
          o=modules[m]
          if o==.nil then self~bad("there is no module" m)
          c~append(o)
          if m~datatype("W") & pos(key~left(1),"=#-")=0 then do
            c~append(x2d(key)); a=self~bytes(a); b=self~bytes(b)
            if a~length\=b~length | a=="" then self~bad("a change of memory has no fixed size")
            if x2d(key)+a~length%2>256**(machine~memories[m]~addressBits%8) then self~bad("a change is outside the memory")
          end
          else do
            c~append(textOf(key)); a=self~valueOf(a,frames); b=self~valueOf(b,frames)
            if o~isA(.AsmDevice) then if \o~accepts(textOf(key),a) & \(a==.nil & o~at(textOf(key))==.nil) | \o~accepts(textOf(key),b) then self~bad("a change does not fit the device" m)
          end
          c~append(a); c~append(b)
        end
        tape~append(.AsmStep~new(first+tape~items+1,x,line,c))
      end
      when "N" then do
        parse var rest line step c m
        f=.AsmFault~new(c,textOf(m)); f~line=self~count(line); f~step=self~count(step)
        notes~append(f)
      end
      when "END" then do
        parse var rest outcome steps v c a line m h more
        if more\=="" | h=="" then self~bad("the end is cut short")
        if wordpos(outcome,"RETURNED EXITED REFUSED STEP_LIMIT RECORD_FULL")=0 then self~bad("the outcome" outcome "is unknown")
        if steps\=first+tape~items then self~bad("the number of steps does not agree")
        value=textOf(v); refusal=.nil; ended=.true
        if outcome=="REFUSED" then do
          refusal=.AsmFault~new(c,textOf(m),textOf(h))
          refusal~address=x2d(a); refusal~line=self~count(line); refusal~step=steps+1
          refusal~source=machine~program~sourceLine(refusal~line)
        end
      end
      otherwise self~bad("the line" tag "is unknown")
    end
  end
  if \ended then self~bad("the recording has no end")
  machine~adoptTape(tape,notes,refusal)
::method count private
  use arg v
  if \v~datatype("W") then self~bad("'"v"' is not a number")
  if v<0 then self~bad(v "is negative")
  return v
::method bits private
  use arg k
  if k=="" | k~verify("01")>0 then self~bad("marks of known bytes are 0 and 1")
  return k
::method bytes private
  use arg t
  parse var t h "." k
  if h=="" | \h~datatype("X") | h~length\=2*k~length then self~bad("bytes of memory cannot be read")
  return x2c(h)self~bits(k)
::method valueOf private
  use arg t,frames
  if t~left(1)\=="@" then return textOf(t)
  f=frames[self~count(t~substr(2))]
  if f==.nil then self~bad("a call is named that was not given")
  return f
