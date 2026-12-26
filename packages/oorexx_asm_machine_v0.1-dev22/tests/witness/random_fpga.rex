/* random_fpga.rex DESIGNS SEED FOLDER - random netlists of every primitive that is published here, on the interpreter and
 * on Icarus Verilog with the simulation models that come with Yosys; every net is compared after every edge.
 * Then the same designs with some inputs unknown: what is claimed to be known must hold for any value of the unknown.
 * Without iverilog and the models only the second half runs.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg designs seed folder .
if designs="" then designs=6
if seed="" then seed=1
if folder="" then folder="/tmp"
call random 0,1,seed
nl="0A"x; clocks=40; models="/usr/share/yosys"
if var("IVERILOG") then nop
address system "sh -c 'command -v iverilog && ls "models"/ice40/cells_sim.v "models"/gowin/cells_sim.v' >/dev/null 2>&1"
simulator=(rc=0)
cells=.AsmMachines~fpgaPrimitives; types=.directory~new; used=.directory~new
do n over cells~names; c=cells~at(n)
  if c[1]="REFUSE" | c[3]~left(1)="-" then iterate
  if types[c[4]]==.nil then types[c[4]]=.array~new
  types[c[4]]~append(n)
end
compared=0; wrong=0; claims=0; false_=0
do design=1 to designs
  family=.array~of("ice40","gowin")[design//2+1]
  call make
  if simulator then call against
  call unknowns
end
if simulator then say compared "values of" designs "random designs compared with Icarus Verilog," wrong "differ;" used~items "kinds of primitives used"
else say "iverilog or its models are not here: only the interpreter was compared with itself"
say claims "values claimed to be known while inputs were not," false_ "of them false"
exit (wrong+false_)>0

make:                                      /* the same random design as BLIF and as Verilog */
  nets=.array~new; body=.array~new; vlog=.array~new; regs=.array~new; count=0; width=12
  do i=0 to width-1; nets~append("in["i"]"); end
  stable=.array~new; do i=0 to 3; stable~append("in["i"]"); end      /* asynchronous controls: no glitches */
  kinds=types[family]; total=random(25,60); ff=.array~new
  do i=1 to total                                                    /* flip-flop outputs exist before the logic */
    t=kinds[random(1,kinds~items)]
    if cells~at(t)[1]="FF" then do; ff~append(.array~of(t,"q["ff~items"]")); nets~append(ff[ff~items][2]); if random(1)=1 then stable~append(ff[ff~items][2]); end
    if cells~at(t)[1]="RAM4K" & regs~items<3 then do; regs~append(.array~of(t,regs~items)); do j=0 to 15; nets~append("r"regs~items-1"["j"]"); end; end
  end
  do i=1 to total
    t=kinds[random(1,kinds~items)]; c=cells~at(t)
    if wordpos(c[1],"LUT TABLE WIRE")=0 then iterate
    used[t]=1; w=c[3]~makearray(" "); o="w["count"]"; count=count+1; p=w[1]"="o; v="."w[1]"("o")"
    last=w~items; if c[1]\="WIRE" then last=last-1
    do j=2 to last; x=pick(); p=p w[j]"="||x; v=v", ."w[j]"("||x")"; end
    if c[1]="LUT" then do
      b=""; do 2**(last-1); b=b||random(1); end
      body~append(".gate" t p||nl||".param" w[w~items] b); vlog~append(t "#(."w[w~items]"("||b~length"'b"||b")) c"i" ("v");")
    end
    else do; body~append(".gate" t p); vlog~append(t "c"i" ("v");"); end
    nets~append(o)
  end
  i=1000
  do f over ff
    i=i+1; t=f[1]; used[t]=1; parse value cells~at(t)[3] with q . ck d . options
    p=q"="f[2] ck"=clk" d"="pick(); v="."q"("f[2]"), ."ck"(clk), ."d"("p~word(3)~substr(d~length+2)")"
    do o over options~makearray(" ")
      parse var o k "=" port
      if port="" then iterate
      if k~left(5)="async" then x=stable[random(1,stable~items)]
      else x=pick()
      p=p port"="||x; v=v", ."port"("||x")"
    end
    body~append(".gate" t p); vlog~append(t "c"i" ("v");")
  end
  do r over regs
    i=i+1; t=r[1]; used[t]=1; parse value cells~at(t)[3] with . rc . wc
    rm=random(3); wm=random(3)
    p="" ; v="."rc"(clk), ."wc"(clk)"; p=rc"=clk" wc"=clk"
    do j=0 to 15; p=p "RDATA["j"]=r"r[2]"["j"]"; end
    v=v", .RDATA(r"r[2]")"
    do b over .array~of("RE 1","WE 1","RCLKE 1","WCLKE 1","MASK 16","WDATA 16","RADDR 11","WADDR 11")
      parse var b n k; list=""
      do j=0 to k-1
        if wordpos(n,"RCLKE WCLKE")>0 & random(1)=1 then x="$true"
        else if n~right(4)="ADDR" & j>1 & j<8 then x="$false"          /* few addresses, so that they meet */
        else x=pick()
        if k=1 then p=p n"="||x
        else p=p n"["j"]="||x
        y=x; if x="$true" then y="1'b1"; if x="$false" then y="1'b0"
        if list="" then list=y; else list=y","list
      end
      v=v", ."n"({"list"})"
    end
    pb=nl||".param READ_MODE" d2b(rm)||nl||".param WRITE_MODE" d2b(wm); vb=".READ_MODE("rm"), .WRITE_MODE("wm")"
    do j=0 to 15; b=""; do 64; b=b||d2x(random(15)); end; pb=pb||nl||".param INIT_"d2x(j) x2b(b); vb=vb", .INIT_"d2x(j)"(256'h"||b")"; end
    body~append(".gate" t p||pb); vlog~append(t "#("vb") c"i" ("v");"); r[3]=i
  end
  text=".model random"||nl||".inputs clk"
  do i=0 to width-1; text=text "in["i"]"; end
  text=text||nl||".outputs"
  do n over nets; if n~left(2)\="in" then text=text n; end
  text=text||nl||".names $false"||nl||".names $true"||nl||"1"||nl||body~makestring("L",nl)||nl||".end"||nl
  plan=.array~new                                                    /* inputs for each clock */
  do clocks; b=""; do width; b=b||(random(99)<40); end; plan~append(b); end
  return
pick: return nets[random(1,nets~items)]
d2b: procedure; parse arg n; return x2b(d2x(n,1))

run: procedure expose cells nets clocks width     /* -> array of texts, two for each clock: after rise and after fall */
  use arg text,plan
  f=.FpgaFabric~new(text,cells)
  do i=0 to width-1; f~drive(f~netOf("in["i"]"),plan[1]~subchar(i+1)~translate("0","2")); end
  f~restoreState(f~state~translate("0","2"))         /* RAM outputs start as 0 here and there: Verilog takes "if (unknown)" for no */
  f~settle
  out=.array~new; number=.array~new; in=.array~new
  do n over nets; number~append(f~netOf(n)); end
  do i=0 to width-1; in~append(f~netOf("in["i"]")); end
  do c=1 to clocks
    do i=1 to width; f~drive(in[i],plan[c]~subchar(i)); end
    f~settle; out~append(shown(f,number)); f~tick; out~append(shown(f,number))
  end
  return out
shown: procedure; use arg f,number; t=.mutablebuffer~new; do i over number; t~append(f~value(i)); end; return t~string

against:
  mine=run(text,plan)
  v="`timescale 1ns/1ps"||nl||"module t; reg clk=0; reg ["width-1":0] in; wire ["max(0,count-1)":0] w; wire ["max(0,ff~items-1)":0] q;"||nl
  do r over regs; v=v||"wire [15:0] r"r[2]";"||nl; end
  v=v||vlog~makestring("L",nl)||nl
  list=""; do n over nets; if list\="" then list=list","; list=list||n; end
  if family="gowin" then v=v||"GSR GSR(.GSRI(1'b1));"||nl
  if family="gowin" then v="module BUFG(output O, input I); assign O=I; endmodule"||nl||v      /* not in every Yosys */
  v=v||"initial begin"||nl
  do r over regs; v=v||"c"r[3]||copies(".RAM",r[1]\=="SB_RAM40_4K")".RDATA_I=0;"||nl; end
  do b over plan; v=v||"in="width"'b"||b~reverse"; #10; $display(""%b"",{"list"}); clk=1; #10; clk=0; #10; $display(""%b"",{"list"});"||nl; end
  v=v||"end endmodule"||nl
  s=.stream~new(folder"/fpga.v"); s~open("write replace"); s~charout(v); s~close
  out=.array~new; err=.array~new
  address system "iverilog -g2012 -o" folder"/fpga.vvp" folder"/fpga.v" models"/"family"/cells_sim.v && vvp -n" folder"/fpga.vvp" with output using (out) error using (err)
  if out~items\=2*clocks then do; say "Icarus gave" out~items "lines for design" design":" err~toString~left(400); wrong=wrong+1; return; end
  do i=1 to out~items
    a=out[i]~translate("22","xz")
    do j=1 to a~length
      compared=compared+1
      if a~subchar(j)\==mine[i]~subchar(j) then do
        wrong=wrong+1
        if wrong<=12 then say "design" design family "line" i nets[j]": here" mine[i]~subchar(j)", Icarus" a~subchar(j)
      end
    end
  end
  return

unknowns:                                  /* some inputs are 2 at some clocks; then the same with random values there */
  dim=.array~new
  do b over plan; t=""; do i=1 to width; if random(99)<12 then t=t"2"; else t=t||b~subchar(i); end; dim~append(t); end
  a=run(text,dim)
  do 3
    full=.array~new
    do b over dim; t=""; do i=1 to width; c=b~subchar(i); if c="2" then c=random(1); t=t||c; end; full~append(t); end
    b=run(text,full)
    do i=1 to a~items
      do j=1 to a[i]~length
        c=a[i]~subchar(j)
        if c=="2" then iterate
        claims=claims+1
        if c\==b[i]~subchar(j), b[i]~subchar(j)\=="2" then do; false_=false_+1; if false_<9 then say "design" design "line" i nets[j] "claimed" c "found" b[i]~subchar(j); end
      end
    end
  end
  return
::requires "AsmMachines.cls"
