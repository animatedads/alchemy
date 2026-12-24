// probe.v - a Wishbone slave that shows what really happened on its bus.
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
//   word 0  a register with byte selects      word 1  number of read transfers so far, itself included
//   word 2  number of write transfers         word 3  a counter that runs on every clock
//   word 4  {out, in} pins                    word 5  a register that was never given a value until written
//   word 6  answers with err_o                word 7  never answers
//   words 8 to 15  block RAM
module probe #(parameter W=32, parameter LOW=2) (
  input clk_i, input rst_i, input cyc_i, input stb_i, input we_i,
  input [LOW+3:LOW] adr_i, input [W-1:0] dat_i, input [W/8-1:0] sel_i,
  output reg [W-1:0] dat_o, output reg ack_o, output err_o,
  input [3:0] switches, output reg [3:0] leds);
  reg [W-1:0] value; reg [7:0] reads; reg [7:0] writes; reg [7:0] clocks; reg [1:0] state;
  reg [W-1:0] ram [0:255]; reg [W-1:0] fromram; reg [7:0] extra;
  wire go=cyc_i & stb_i;
  assign err_o=go & (adr_i==4'd6);
  integer i;
  always @(posedge clk_i) begin
    clocks<=clocks+1'b1;
    fromram<=ram[{5'b0,adr_i[LOW+2:LOW]}];
    if (go & we_i & adr_i[LOW+3] & state==1)
      for (i=0;i<W/8;i=i+1) if (sel_i[i]) ram[{5'b0,adr_i[LOW+2:LOW]}][8*i +: 8]<=dat_i[8*i +: 8];
    ack_o<=1'b0;
    if (rst_i) begin value<=0; reads<=0; writes<=0; clocks<=0; state<=0; leds<=0; end
    else case (state)
      0: if (go & ~ack_o & adr_i!=4'd7) state<=1;
      1: state<=2;
      2: begin
        state<=0; ack_o<=1'b1;
        if (we_i) begin
          writes<=writes+1'b1;
          if (adr_i==0) for (i=0;i<W/8;i=i+1) if (sel_i[i]) value[8*i +: 8]<=dat_i[8*i +: 8];
          if (adr_i==4) leds<=dat_i[7:4];
          if (adr_i==5) extra<=dat_i[7:0];
        end else begin
          reads<=reads+1'b1;
          case (adr_i)
            0: dat_o<=value;
            1: dat_o<=reads+1'b1;
            2: dat_o<=writes;
            3: dat_o<=clocks;
            4: dat_o<={leds,switches};
            5: dat_o<=extra;
            default: dat_o<=fromram;
          endcase
        end
      end
      default: state<=0;
    endcase
  end
endmodule
