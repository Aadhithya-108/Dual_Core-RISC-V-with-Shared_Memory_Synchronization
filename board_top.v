`timescale 1ns/1ps

// ZedBoard wrapper for the dual-core design (module `dual`).
// Only the pins that make sense on a board are exposed:
//   clk      - 100 MHz GCLK
//   btn_rst  - BTNC (active high: press = reset)
//   tx0/tx1  - UART TX of core0 / core1 on Pmod JA1 / JA2
//   led      - LD0..LD3 (tx0, tx1, running, grant activity)
module board_top(
    input        clk,
    input        btn_rst,
    output       tx0,
    output       tx1,
    output [3:0] led
);

// ---- reset: synchronise the button + short power-on reset ----
reg [1:0] rst_sync = 2'b11;
reg [3:0] por_cnt  = 4'd0;
wire      por_done = &por_cnt;

always @(posedge clk) begin
    rst_sync <= {rst_sync[0], btn_rst};
    if (rst_sync[1])
        por_cnt <= 4'd0;
    else if (!por_done)
        por_cnt <= por_cnt + 1'b1;
end

wire clrn = por_done & ~rst_sync[1];   // active-low reset for the CPU

// ---- design under wrap (wide debug outputs left unconnected) ----
wire [31:0] pc0, pc1, inst0, inst1, dataout, alu0, alu1;

dual core (
    .clk(clk), .clrn(clrn),
    .pc0(pc0), .pc1(pc1),
    .inst0(inst0), .inst1(inst1),
    .dataout(dataout),
    .alu0(alu0), .alu1(alu1),
    .tx0(tx0), .tx1(tx1)
);

// ---- LEDs ----
assign led[0] = tx0;        // idles high, blinks while sending
assign led[1] = tx1;
assign led[2] = clrn;       // on = running
assign led[3] = pc0[4] ^ pc1[4];

endmodule
