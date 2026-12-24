/* InstructionSet.cls - reads a published instruction set (the .isa files in isa).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *
 * The file is the single authority: the assembler encodes from it, the CPU decodes from it,
 * the checker takes its flag effects and its refusals from it, and "asm.rex isa" prints it. */
::requires "AsmMachineCore.cls"
::options digits 45

::class PublishedInstruction public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-24"
::attribute mnemonic get
::attribute summary get
::attribute effects get                    /* one letter per flag */
::attribute forms get
::method init
  expose mnemonic summary effects forms
  use arg mnemonic,summary,effects
  forms=.array~new

::class InstructionForm public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-24"
::attribute instruction get
::attribute operands get                   /* array of operand words */
::attribute encoding get
::attribute sizes get                      /* array, chips that write sizes on the mnemonic */
::attribute asmOnly get
::attribute chip                           /* what the CPU class derives from the encoding */
::method init
  expose instruction operands encoding sizes asmOnly chip
  use arg instruction,sizes,operandText,encoding
  chip=.nil
  asmOnly=(operandText~left(1)="~")
  operandText=operandText~strip("L","~")
  operands=.array~new
  do while operandText\=""
    parse var operandText one "," operandText
    operands~append(one~strip)
  end
::method operandText
  expose operands
  return operands~toString("L",", ")

::class InstructionSet public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-24"
::attribute chip get
::attribute title get
::attribute source get
::attribute byteOrder get
::attribute flags get
::method init
  expose chip title source byteOrder flags table order refused aliases generic path
  use arg path
  table=.directory~new; order=.array~new; refused=.directory~new; aliases=.directory~new; generic=.directory~new
  if path~isA(.array) then do; lines=path; path="(built in)"; end      /* an engine that travels has no files */
  else do
    s=.stream~new(path)
    if s~open("read")\="READY:" then call fault "NO_INSTRUCTION_SET","cannot read the instruction set file" path
    lines=s~arrayin; s~close
  end
  now=.nil; n=0
  do l over lines
    n=n+1
    if l="" | l~left(1)="#" then iterate
    parse var l w rest
    select
      when w="chip:" then chip=rest~strip
      when w="title:" then title=rest~strip
      when w="source:" then source=rest~strip
      when w="byteorder:" then byteOrder=rest~strip
      when w="flags:" then flags=rest~makearray(" ")
      when w="alias:" then do i=1 to rest~words
        parse value rest~word(i) with a "=" b
        aliases[a]=b
      end
      when w="generic:" then do i=1 to rest~words
        parse value rest~word(i) with a "=" b
        generic[a]=b~makearray(",")
      end
      when w="!" then do
        parse var rest names "|" why
        do i=1 to names~words
          refused[names~word(i)]=why~strip
        end
      end
      when w="=" then do
        parse var rest m "|" d "|" f
        m=m~strip; f=f~strip
        if f~length\=flags~items then call fault "BAD_INSTRUCTION_SET",path "line" n":" m "does not state one effect for each flag"
        if table[m]\==.nil then call fault "BAD_INSTRUCTION_SET",path "line" n":" m "is published twice"
        now=.PublishedInstruction~new(m,d~strip,f)
        table[m]=now; order~append(m)
      end
      otherwise
        bars=l                                 /* imm[2|6] has a bar of its own */
        do while bars~pos("[")>0
          parse var bars h "[" . "]" bars
          bars=h||bars
        end
        if bars~countstr("|")=2 then parse var l z "|" o "|" e
        else do
          z=""; parse var l o "|" e
        end
        if now==.nil | e="" then call fault "BAD_INSTRUCTION_SET",path "line" n "is not understood:" l
        now~forms~append(.InstructionForm~new(now,z~space(1)~makearray(" "),o~strip,e~strip))
    end
  end
::method instructions
  expose table order
  a=.array~new
  do m over order
    a~append(table[m])
  end
  return a
::method published
  expose table
  use arg m
  return table[m]
::method publish                           /* a CPU class adds the condition-code variants */
  expose table order
  use arg p
  table[p~mnemonic]=p
::method realName
  expose aliases
  use arg m
  if aliases[m]\==.nil then return aliases[m]
  return m
::method addAlias
  expose aliases
  use arg a,b
  aliases[a]=b
::method candidates                        /* the instructions an assembler may choose for a mnemonic */
  expose table generic
  use arg m
  m=self~realName(m)
  if generic[m]\==.nil then return generic[m]
  if table[m]==.nil then return .array~new
  return .array~of(m)
::method isKnown
  expose table refused
  use arg m
  m=self~realName(m)
  return table[m]\==.nil | refused[m]\==.nil
::method refusal
  expose refused
  use arg m
  return refused[m]
::method suggest                           /* published names one slip away from a wrong one */
  expose table aliases
  use arg m
  hits=.array~new
  do t over table~allIndexes
    if self~oneSlip(m,t) then hits~append(t)
  end
  do t over aliases~allIndexes
    if self~oneSlip(m,t) then hits~append(t)
  end
  if hits~items=0 then return ""
  return "Did you mean" hits~sort~section(1,4)~toString("L"," or ")"?"
::method oneSlip private
  use arg a,b
  la=a~length; lb=b~length
  if abs(la-lb)>1 then return .false
  if min(la,lb)<2 then return .false
  p=compare(a,b)
  if p=0 then return .true
  if la=lb then do
    if a~substr(p+1)==b~substr(p+1) then return .true
    return a~substr(p,2)==b~substr(p,2)~reverse & a~substr(p+2)==b~substr(p+2)
  end
  if la>lb then return a~substr(p+1)==b~substr(p)
  return a~substr(p)==b~substr(p+1)
::method describe                          /* the published entry as text */
  expose chip title source flags
  use arg m
  out=.array~new
  c=self~candidates(m)
  if c~items=0 then do
    if self~refusal(m)\==.nil then out~append(m self~refusal(m)".")
    else out~append(m "is not in the published instruction set of" title"." self~suggest(m))
    return out
  end
  do x over c
    p=self~published(x)
    out~append(p~mnemonic "-" p~summary)
    do f over p~forms
      out~append("  "||(f~sizes~toString("L"," ") f~operandText)~strip~left(30) f~encoding)
    end
    e="  flags:"
    do i=1 to flags~items
      e=e flags[i]"="p~effects~subchar(i)
    end
    out~append(e)
  end
  out~append("  source:" source)
  return out
