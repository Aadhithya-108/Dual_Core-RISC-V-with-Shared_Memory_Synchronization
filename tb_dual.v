`timescale 1ns/1ps
`include "dual.v"

module tb_dual;

reg clk, clrn;

wire [31:0] pc0, pc1, inst0, inst1, dataout, alu0, alu1;
wire tx0, tx1;

// ------------------------------------------------
// DUT
// ------------------------------------------------

dual uut (
    .clk(clk),
    .clrn(clrn),
    .pc0(pc0),
    .pc1(pc1),
    .inst0(inst0),
    .inst1(inst1),
    .dataout(dataout),
    .alu0(alu0),
    .alu1(alu1),
    .tx0(tx0),
    .tx1(tx1)
);

// ------------------------------------------------
// CLOCK: 100 MHz
// ------------------------------------------------

initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

// ------------------------------------------------
// RESET
// ------------------------------------------------

initial begin
    clrn = 0;
    #20;
    clrn = 1;
end

// ------------------------------------------------
// UART CONFIGURATION
// 9600 baud, 8 data bits, no parity, 1 stop bit
// ------------------------------------------------

localparam integer BIT_NS = 104160;

// Each core has its own receive buffer.

reg [7:0] rx0_byte, rx1_byte;

reg [8*64-1:0] str0, str1;

integer n0, n1;

// ------------------------------------------------
// EXPECTED UART OUTPUT
// ------------------------------------------------

// Core 0: 15 primes + newline + 25 + newline

localparam [8*45-1:0] EXPECTED0 =
{
    "2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 ",
    8'd10,
    "25",
    8'd10
};

// Core 1: 10 primes + newline

localparam [8*31-1:0] EXPECTED1 =
{
    "53 59 61 67 71 73 79 83 89 97 ",
    8'd10
};

// ------------------------------------------------
// UART RECEIVER - CORE 0
// ------------------------------------------------

task automatic uart_rx0;

integer k;

begin

    @(negedge tx0);

    // Middle of first data bit

    #(BIT_NS + BIT_NS/2);

    for(k = 0; k < 8; k = k + 1) begin

        rx0_byte[k] = tx0;

        #(BIT_NS);

    end

end

endtask

// ------------------------------------------------
// UART RECEIVER - CORE 1
// ------------------------------------------------

task automatic uart_rx1;

integer k;

begin

    @(negedge tx1);

    #(BIT_NS + BIT_NS/2);

    for(k = 0; k < 8; k = k + 1) begin

        rx1_byte[k] = tx1;

        #(BIT_NS);

    end

end

endtask

// ------------------------------------------------
// CORE 0 UART MONITOR
// ------------------------------------------------

initial begin

    n0 = 0;
    str0 = 0;

    wait(clrn == 1);

    forever begin

        uart_rx0;

        if(rx0_byte == 8'd10)
            $display("[%0t] CORE0: NEWLINE", $time);

        else
            $display("[%0t] CORE0: %c (0x%02h)",
                     $time, rx0_byte, rx0_byte);

        str0 = {str0[8*63-1:0], rx0_byte};

        n0 = n0 + 1;

    end

end

// ------------------------------------------------
// CORE 1 UART MONITOR
// ------------------------------------------------

initial begin

    n1 = 0;
    str1 = 0;

    wait(clrn == 1);

    forever begin

        uart_rx1;

        if(rx1_byte == 8'd10)
            $display("[%0t] CORE1: NEWLINE", $time);

        else
            $display("[%0t] CORE1: %c (0x%02h)",
                     $time, rx1_byte, rx1_byte);

        str1 = {str1[8*63-1:0], rx1_byte};

        n1 = n1 + 1;

    end

end

// ------------------------------------------------
// FINAL VERIFICATION
// ------------------------------------------------

initial begin

    // Allow sufficient time for UART transmission
    #70_000_000;

    $display("\n");
    $display("==============================================");
    $display("       DUAL CORE PRIME NUMBER TEST");
    $display("==============================================");

    // --------------------------------------------
    // CORE 0 OUTPUT CHECK
    // --------------------------------------------

    $display("\nCORE 0 RESULTS:");

    $display("Bytes received = %0d", n0);

    if(n0 == 45 &&
       str0[8*45-1:0] == EXPECTED0) begin

        $display("CORE 0 UART OUTPUT: PASSED");

    end

    else begin

        $display("CORE 0 UART OUTPUT: FAILED");

    end

    // --------------------------------------------
    // CORE 1 OUTPUT CHECK
    // --------------------------------------------

    $display("\nCORE 1 RESULTS:");

    $display("Bytes received = %0d", n1);

    if(n1 == 31 &&
       str1[8*31-1:0] == EXPECTED1) begin

        $display("CORE 1 UART OUTPUT: PASSED");

    end

    else begin

        $display("CORE 1 UART OUTPUT: FAILED");

    end

    // --------------------------------------------
    // SHARED MEMORY CHECK
    // --------------------------------------------

    $display("\nSHARED MEMORY RESULTS:");

    $display("Total prime count = %0d",
             uut.mem1.ram[0]);

    if(uut.mem1.ram[0] == 25)

        $display("ATOMIC PRIME COUNT: PASSED");

    else

        $display("ATOMIC PRIME COUNT: FAILED");

    // --------------------------------------------
    // CORE 1 COMPLETION FLAG
    // --------------------------------------------

    $display("Core 1 done flag = %0d",
             uut.mem1.ram[1]);

    if(uut.mem1.ram[1] == 1)

        $display("CORE 1 COMPLETION: PASSED");

    else

        $display("CORE 1 COMPLETION: FAILED");

    // --------------------------------------------
    // OVERALL RESULT
    // --------------------------------------------

    $display("\n==============================================");

    if(n0 == 45 &&
       str0[8*45-1:0] == EXPECTED0 &&
       n1 == 31 &&
       str1[8*31-1:0] == EXPECTED1 &&
       uut.mem1.ram[0] == 25 &&
       uut.mem1.ram[1] == 1) begin

        $display("       OVERALL TEST: PASSED");

    end

    else begin

        $display("       OVERALL TEST: FAILED");

    end

    $display("==============================================");

    $finish;

end

// ------------------------------------------------
// WAVEFORM
// ------------------------------------------------

initial begin

    $dumpfile("dual_prime.vcd");

    $dumpvars(0, tb_dual);

end

endmodule