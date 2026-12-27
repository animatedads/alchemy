// multiply.v - an 8 by 8 bit multiplier for a processor that has none.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
//   write 0 and 1: the factors; writing 1 starts it     read 2: 1 while it works     read 3 and 4: the product, low byte first
module multiply(input clk_i, input rst_i, input cyc_i, input stb_i, input we_i, input [2:0] adr_i, input [7:0] dat_i,
                output reg [7:0] dat_o, output reg ack_o, output busy);
  reg [7:0] a, b; reg [15:0] product; reg [3:0] left;
  assign busy = left != 0;
  always @(posedge clk_i) begin
    ack_o <= cyc_i & stb_i & ~ack_o;
    if (busy) begin                      // one bit of b for each clock, the highest first
      product <= {product[14:0], 1'b0} + (b[7] ? {8'b0, a} : 16'b0);
      b <= {b[6:0], 1'b0}; left <= left - 1'b1;
    end
    if (cyc_i & stb_i & ~ack_o) begin
      if (we_i) case (adr_i)
        0: a <= dat_i;
        1: begin b <= dat_i; product <= 0; left <= 8; end
      endcase
      case (adr_i)
        0: dat_o <= a;
        2: dat_o <= {7'b0, busy};
        3: dat_o <= product[7:0];
        4: dat_o <= product[15:8];
        default: dat_o <= 0;
      endcase
    end
    if (rst_i) begin ack_o <= 0; left <= 0; product <= 0; end
  end
endmodule
