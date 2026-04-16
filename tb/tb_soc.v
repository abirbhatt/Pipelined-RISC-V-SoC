// tb_soc.v — Full SoC integration testbench
//
// Run: iverilog -o soc_test tb/tb_soc.v rtl/core/*.v rtl/memory/*.v \
//               rtl/bus/*.v rtl/peripheral/*.v rtl/soc_top.v && vvp soc_test
//
// Loads hello.hex into instruction memory, resets the SoC, and runs until
// the UART peripheral has printed "Hello, World!\n" via $write().
`timescale 1ns/1ps

module tb_soc;

reg clk, reset;
wire uart_tx;

soc_top #(.CLK_FREQ(50_000_000), .BAUD_RATE(115_200)) dut (
    .clk     (clk),
    .reset   (reset),
    .uart_tx (uart_tx)
);

always #10 clk = ~clk;

initial begin
    // if_stage still uses its internal imem[]; AXI imem port is a future upgrade
    $readmemh("programs/hello.hex", dut.cpu_inst.if_stage_inst.imem);
end

initial begin
    clk   = 0;
    reset = 1;
    @(posedge clk); @(posedge clk);
    reset = 0;
    repeat(200_000) @(posedge clk);
    $display("\n=== SoC simulation complete ===");
    $finish;
end

initial begin
    $dumpfile("soc_test.vcd");
    $dumpvars(0, tb_soc);
end

endmodule
