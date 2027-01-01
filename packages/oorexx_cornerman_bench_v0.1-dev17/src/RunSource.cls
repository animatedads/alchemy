/* RunSource.cls - the half of a source engine that runs where the program runs, in a µMI.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 * It is joined to the interpreter's own text; it has no files and no ::requires.
 *
 * Request                                Recording
 *   BENCH_RUN 1                            BENCH_RECORDING 1
 *   LIMIT most                             P kind line output-length      what step k finds, k = 1 2 3 ...; C++: kind/depth
 *   INPUT hex                              V text                         the variables from this P on, when changed
 *                                          D before after text             the same text with its middle replaced: before and
 *                                                                         after are what is kept of it at either side
 *   FILE hex hex  (C: name, bytes)
 *   PLATFORM word, LIBRARIES words         C step line library function number provider abi status bytes-in in bytes-out out
 *   FAULT step kind name value             E step action line by where old new
 *   SOURCE hex                             A name number step line        a call that could fail
 *                                          L block size                   still held at the end
 *                                          O output
 *                                          END outcome steps value code line message
 *                                        or, in place of all this:  BENCH_BAD code line message
 * A text is =word when it is printable without a blank, else # and hexadecimal.                    */
::routine benchText
  use arg t
  if t==.nil then return "#"
  t=t~string
  if t\=="" then if t~verify(xrange("21"x,"7e"x))=0 then return "="t
  return "#"c2x(t)
/* The state after last: whole the first time, then only its middle that differs.  The same two texts always give the same line. */
::routine benchState
  use arg out,last,new
  if last==.nil then do; out~append("V" benchText(new)||"0a"x); return; end
  most=min(last~length,new~length)
  p=last~compare(new,"00"x)
  if p=0 then do; if last~length=new~length then return; p=most+1; end
  p=p-1
  e=last~reverse~compare(new~reverse,"00"x)-1
  if e<0 then e=most
  e=min(e,most-p)
  out~append("D" p e benchText(new~substr(p+1,new~length-p-e))||"0a"x)
::routine benchRequest
  use arg text
  q=.directory~new; q["faults"]=.array~new; q["input"]=""; q["files"]=.array~new; q["source"]=""; q["most"]=0; q["platform"]="linux"; q["libraries"]=""
  do l over text~makearray("0a"x)
    parse var l tag rest
    select case tag
      when "BENCH_RUN" then nop
      when "LIMIT" then q["most"]=rest
      when "INPUT" then q["input"]=x2c(rest)
      when "FILE" then do; parse var rest name body; q["files"]~append(.array~of(x2c(name),x2c(body))); end
      when "PLATFORM" then q["platform"]=rest
      when "LIBRARIES" then q["libraries"]=rest
      when "SOURCE" then q["source"]=x2c(rest)
      when "FAULT" then do; parse var rest at kind name value; q["faults"]~append(.array~of(at,kind,x2c(name),value)); end
      otherwise nop
    end
  end
  return q
::routine benchBad
  use arg code,line,message
  return "BENCH_BAD" code line benchText(message)||"0a"x
