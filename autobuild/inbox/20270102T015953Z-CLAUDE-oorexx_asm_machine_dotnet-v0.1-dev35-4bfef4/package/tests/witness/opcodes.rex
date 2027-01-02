/* opcodes.rex - holds isa/cil.isa against an independent table: opcode.def of the .NET runtime
 * (github.com/dotnet/runtime, src/coreclr/inc/opcode.def, MIT licence).  The file is not shipped: give its path.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *   rexx tests/witness/opcodes.rex /path/to/opcode.def
 * Compared for every instruction: the name, the opcode bytes, the kind of operand, and how many values leave and reach the stack. */
use arg path
if path="" then do; say "SKIPPED: give the path of opcode.def"; exit 0; end
s=.stream~new(path)
if s~open("read")\="READY:" then do; say "SKIPPED: cannot read" path; exit 0; end
lines=s~arrayin; s~close
theirs=.directory~new
do l over lines
  if l~left(6)\=="OPDEF(" then iterate
  parse var l "OPDEF(" . "," '"' name '"' "," pops "," pushes "," operand "," kind "," . "," b1 "," b2 "," .
  name=name~strip; kind=kind~strip
  if name="unused" | kind="IInternal" then iterate
  if name~left(6)=="prefix" then iterate              /* the byte FE and its reserved neighbours: not instructions */
  b1=b1~strip; b2=b2~strip
  if b1="0xFF" then code=b2~substr(3)~upper
  else code=b1~substr(3)~upper b2~substr(3)~upper
  theirs[name]=.array~of(code,operand~strip,count(pops),count(pushes))
end
set=.instructionSet~new(.context~package~name~left(.context~package~name~lastPos("/")-1)"/../../isa/cil.isa")
/* Differences that are known and explained.  ECMA-335 publishes both; the witness is the table of one runtime.
 *   no.         III.2.2: FE 19 with an unsigned int8.  The .NET runtime does not have it and calls FE 19 unused.
 *   unaligned.  III.2.5: the alignment is an unsigned int8 (1, 2 or 4).  The witness has no kind for an unsigned int8 that is
 *               not the number of a variable, and names it as its signed kind; the byte is the same. */
explained=0
bad=0; n=0; seen=.directory~new
do p over set~instructions
  n=n+1; m=p~mnemonic; seen[m]=1
  t=theirs[m]
  if t==.nil then do
    if m=="no." then do; say "explained:" m "is in ECMA-335 and not in the witness, where FE 19 is unused"; explained=explained+1; iterate; end
    say "DIFFERENT:" m "is not in the witness"; bad=bad+1; iterate
  end
  f=p~forms[1]
  parse value f~encoding with code ":" before "->" after
  code=code~space(1)
  if code\==t[1] then do; say "DIFFERENT:" m "opcode" code "witness" t[1]; bad=bad+1; end
  if kindOf(f~operandText)\==t[2] then do
    if m=="unaligned." & t[2]=="ShortInlineI" then do; say "explained:" m "has an unsigned int8; the witness names its signed kind"; explained=explained+1; end
    else do; say "DIFFERENT:" m "operand" f~operandText "witness" t[2]; bad=bad+1; end
  end
  if number(before)\==t[3] then do; say "DIFFERENT:" m "takes" number(before) "witness" t[3]; bad=bad+1; end
  if number(after)\==t[4] then do; say "DIFFERENT:" m "leaves" number(after) "witness" t[4]; bad=bad+1; end
end
do m over theirs~allIndexes
  if seen[m]==.nil then do; say "DIFFERENT: the witness has" m", the published set has not"; bad=bad+1; end
end
say n "instructions compared with the witness," explained "explained difference(s)," bad "unexplained"
exit bad>0

::requires "InstructionSet.cls"
::routine count                              /* Pop1+PopI -> 2; VarPop -> "many" */
  use arg t
  t=t~strip
  if t~left(3)=="Var" then return "many"
  if t="Pop0" | t="Push0" then return 0
  return t~countstr("+")+1
::routine number                             /* names on one side of the arrow */
  use arg t
  if t~pos("...")>0 | t~pos("?")>0 then return "many"
  return t~words
::routine kindOf
  use arg o
  select
    when o=="" then return "InlineNone"
    when o=="num:uint8" then return "ShortInlineVar"
    when o=="num:uint16" then return "InlineVar"
    when o=="num:int8" then return "ShortInlineI"
    when o=="num:int32" then return "InlineI"
    when o=="num:int64" then return "InlineI8"
    when o=="num:float32" then return "ShortInlineR"
    when o=="num:float64" then return "InlineR"
    when o=="target:int8" then return "ShortInlineBrTarget"
    when o=="target:int32" then return "InlineBrTarget"
    when o=="method" then return "InlineMethod"
    when o=="field" then return "InlineField"
    when o=="type" then return "InlineType"
    when o=="string" then return "InlineString"
    when o=="callsitedescr" then return "InlineSig"
    when o=="token" then return "InlineTok"
    when o=="switch" then return "InlineSwitch"
    otherwise return "?"
  end
