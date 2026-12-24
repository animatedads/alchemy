/* fpga_bus.rex FOLDER [CHIP.v] - every probe program is run here; what its bus did is then done again by a Wishbone master
 * written in Verilog, to the design as it was written (probe.v, not the netlist), on Icarus Verilog.  Compared: every
 * value read, the clocks of every transfer, and the pins at the end.
 * With CHIP.v, a Verilog text that IceStorm made from a placed and routed bitstream, the 8-bit programs meet that instead.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg folder placed .
nl="0A"x; here=.context~package~name; here=here~left(here~lastPos("/")); bad=0; transfers=0; clocks=0; runs=0
design=here"../fpga/probe.v"
do one over .Probe~all
  parse value one[3] with w
  if placed\=="" & w\=8 then iterate
  m=.Probe~machine(one); how=m~run(200); d=m~devices[1]; n=w%8; runs=runs+1
  little=m~cpu~instructionSet~byteOrder~word(1)="little"
  v="`timescale 1ns/1ps"||nl||"module t;"||nl
  v=v||"localparam W="w", LOW="lg(n)";"||nl||.resources~master~makestring("L",nl)||nl
  v=v||"initial begin start;"||nl
  do s=1 to m~steps
    c=m~tapeAt(s)~changes; total=0
    do i=1 to c~items by 4
      if c[i]\==d then iterate
      if c[i+1]=="CLOCKS" then do; more=c[i+3]-c[i+2]; clocks=clocks+more; pending=more; if \busNext(c,i,d) then v=v||"idle("more");"||nl; end
      if c[i+1]=="BUS" then do
        parse value c[i+3] with verb data "at 0x" a "in" took .
        data=data~strip; a=x2d(a~strip); k=data~length%2; sel=copies("0",n); bits=copies("x",w)
        do j=0 to k-1
          lane=(a+j)//n; if \little then lane=n-1-lane
          sel=sel~overlay("1",n-lane)
          b=data~substr(2*j+1,2)
          if b\=="??" then bits=bits~overlay(x2b(b),w-8*lane-7)
        end
        v=v||"xfer("||(verb="write")||","||a-a//n",'b"sel",'b"||bits","took");"||nl; transfers=transfers+1
      end
    end
  end
  v=v||"finish_(4'd"d~named("leds")");"||nl||"end"||nl||"endmodule"||nl
  s=.stream~new(folder"/bus.v"); s~open("write replace"); s~charout(v); s~close
  out=.array~new; err=.array~new
  if placed=="" then use_="-DRTL" design
  else use_="-DNO_ICE40_DEFAULT_ASSIGNMENTS" placed "/usr/share/yosys/ice40/cells_sim.v"
  address system "iverilog -g2012 -s t -o" folder"/bus.vvp" folder"/bus.v" use_ "&& vvp -n" folder"/bus.vvp" with output using (out) error using (err)
  t=out~toString("L","; ")
  say one[1]~left(9) w~right(2)"-bit port:" how "after" m~steps "steps;" t
  if t\=="same" then do; bad=bad+1; say err~toString~left(600); end
end
say runs "programs," transfers "transfers," clocks "clocks;" bad "runs differ"
exit bad>0
lg: procedure; arg n; do i=0 to 3; if 2**i=n then return i; end; return 0
busNext: procedure                         /* the clocks of a transfer are written just before the transfer */
  use arg c,i,d
  do j=i+4 to c~items by 4
    if c[j]==d then if c[j+1]=="BUS" then return .true
    if c[j]==d then if c[j+1]=="CLOCKS" then return .false
  end
  return .false
::requires "../fpga/Probe.cls"
::options digits 45
::resource master
reg clk=0, rst=0, cyc=0, stb=0, we=0; reg [LOW+3:0] adr=0; reg [W-1:0] dato=0; reg [W/8-1:0] sel=0;
wire [W-1:0] dati; wire ack, err; wire [3:0] leds; integer wrong=0;
`ifdef RTL
probe #(.W(W),.LOW(LOW)) p(.clk_i(clk),.rst_i(rst),.cyc_i(cyc),.stb_i(stb),.we_i(we),.adr_i(adr[LOW+3:LOW]),.dat_i(dato),
  .sel_i(sel),.dat_o(dati),.ack_o(ack),.err_o(err),.switches(4'd9),.leds(leds));
`else
chip p(.clk_i(clk),.rst_i(rst),.cyc_i(cyc),.stb_i(stb),.we_i(we),.\adr_i[0] (adr[0]),.\adr_i[1] (adr[1]),.\adr_i[2] (adr[2]),.\adr_i[3] (adr[3]),
  .\dat_i[0] (dato[0]),.\dat_i[1] (dato[1]),.\dat_i[2] (dato[2]),.\dat_i[3] (dato[3]),.\dat_i[4] (dato[4]),.\dat_i[5] (dato[5]),.\dat_i[6] (dato[6]),.\dat_i[7] (dato[7]),
  .\dat_o[0] (dati[0]),.\dat_o[1] (dati[1]),.\dat_o[2] (dati[2]),.\dat_o[3] (dati[3]),.\dat_o[4] (dati[4]),.\dat_o[5] (dati[5]),.\dat_o[6] (dati[6]),.\dat_o[7] (dati[7]),
  .sel_i(sel),.ack_o(ack),.err_o(err),.\switches[0] (1'b1),.\switches[1] (1'b0),.\switches[2] (1'b0),.\switches[3] (1'b1),
  .\leds[0] (leds[0]),.\leds[1] (leds[1]),.\leds[2] (leds[2]),.\leds[3] (leds[3]));
`endif
always #5 clk=~clk;
task start; begin rst=1; repeat (2) @(posedge clk); #1 rst=0; end endtask
task idle(input integer n); begin repeat (n) @(posedge clk); #1; end endtask
task xfer(input w, input [31:0] a, input [W/8-1:0] s, input [W-1:0] d, input integer clocks);
  integer c; reg over; reg [W-1:0] seen; integer i;
  begin
    cyc=1; stb=1; we=w; adr=a[LOW+3:0]; sel=s; dato=w ? d : 0; c=0; over=0;
    while (!over && c<1000) begin
      #3 over=ack; seen=dati;
      @(posedge clk); #1 c=c+1;
    end
    cyc=0; stb=0; we=0; adr=0; sel=0; dato=0;
    if (c!=clocks) begin wrong=wrong+1; $display("a transfer at %h took %0d clocks, not %0d",a,c,clocks); end
    if (!w) for (i=0;i<W;i=i+1) if (s[i/8]) if (d[i]!==1'bx && seen[i]!==d[i]) begin
      wrong=wrong+1; $display("read at %h bit %0d is %b, not %b",a,i,seen[i],d[i]); end
  end
endtask
task finish_(input [3:0] l); begin
  if (leds!==l) begin wrong=wrong+1; $display("leds %b, not %b",leds,l); end
  if (wrong==0) $display("same"); $finish(0); end endtask
::END
