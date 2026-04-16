// tb_cpu.v — CPU pipeline integration testbench
//
// Run: iverilog -o cpu_test tb/tb_cpu.v rtl/core/*.v rtl/memory/bram_axi.v && vvp cpu_test
//
// Three programs exercising forwarding and hazard detection:
//   Program 1: Basic ALU ops (no hazards, separated by NOPs)
//   Program 2: Back-to-back ALU ops (EX→EX and MEM→EX forwarding)
//   Program 3: Store + load-use hazard (AXI memory, one-cycle stall)
`timescale 1ns/1ps

module tb_cpu;

reg clk, reset;

wire [31:0] dmem_ARADDR;  wire dmem_ARVALID; wire dmem_ARREADY;
wire [31:0] dmem_RDATA;   wire [1:0] dmem_RRESP; wire dmem_RVALID; wire dmem_RREADY;
wire [31:0] dmem_AWADDR;  wire dmem_AWVALID; wire dmem_AWREADY;
wire [31:0] dmem_WDATA;   wire [3:0] dmem_WSTRB;  wire dmem_WVALID; wire dmem_WREADY;
wire [1:0]  dmem_BRESP;   wire dmem_BVALID;  wire dmem_BREADY;

cpu_top dut (
    .clk          (clk),
    .reset        (reset),
    .imem_ARADDR  (), .imem_ARVALID (), .imem_ARREADY (1'b1),
    .imem_RDATA   (32'b0), .imem_RRESP (2'b0), .imem_RVALID (1'b0), .imem_RREADY (),
    .dmem_ARADDR  (dmem_ARADDR),  .dmem_ARVALID (dmem_ARVALID),  .dmem_ARREADY (dmem_ARREADY),
    .dmem_RDATA   (dmem_RDATA),   .dmem_RRESP   (dmem_RRESP),   .dmem_RVALID  (dmem_RVALID),  .dmem_RREADY (dmem_RREADY),
    .dmem_AWADDR  (dmem_AWADDR),  .dmem_AWVALID (dmem_AWVALID),  .dmem_AWREADY (dmem_AWREADY),
    .dmem_WDATA   (dmem_WDATA),   .dmem_WSTRB   (dmem_WSTRB),   .dmem_WVALID  (dmem_WVALID),  .dmem_WREADY (dmem_WREADY),
    .dmem_BRESP   (dmem_BRESP),   .dmem_BVALID  (dmem_BVALID),  .dmem_BREADY  (dmem_BREADY)
);

bram_axi dmem_inst (
    .clk    (clk), .reset (reset),
    .ARADDR (dmem_ARADDR), .ARVALID (dmem_ARVALID), .ARREADY (dmem_ARREADY),
    .RDATA  (dmem_RDATA),  .RRESP   (dmem_RRESP),   .RVALID  (dmem_RVALID),  .RREADY  (dmem_RREADY),
    .AWADDR (dmem_AWADDR), .AWVALID (dmem_AWVALID), .AWREADY (dmem_AWREADY),
    .WDATA  (dmem_WDATA),  .WSTRB   (dmem_WSTRB),   .WVALID  (dmem_WVALID),  .WREADY  (dmem_WREADY),
    .BRESP  (dmem_BRESP),  .BVALID  (dmem_BVALID),  .BREADY  (dmem_BREADY)
);

always #5 clk = ~clk;

task check_reg;
    input [4:0]   reg_num;
    input [31:0]  expected;
    input [255:0] test_name;
    reg [31:0] actual;
    begin
        actual = dut.regfile_inst.registers[reg_num];
        if (actual === expected)
            $display("  PASS: x%0d = 0x%08h (%s)", reg_num, actual, test_name);
        else
            $display("  FAIL: x%0d expected 0x%08h, got 0x%08h (%s)",
                     reg_num, expected, actual, test_name);
    end
endtask

integer i;

initial begin
    clk = 0; reset = 1;

    // Program 1: Basic ALU (NOPs between dependent instructions)
    //   addi x1, x0, 10 / addi x2, x0, 5 / nop / nop
    //   add x3, x1, x2 / sub x4, x1, x2 / and x5, x1, x2 / or x6, x1, x2
    dut.if_stage_inst.imem[0] = 32'h00A00093; // addi x1, x0, 10
    dut.if_stage_inst.imem[1] = 32'h00500113; // addi x2, x0, 5
    dut.if_stage_inst.imem[2] = 32'h00000013; // nop
    dut.if_stage_inst.imem[3] = 32'h00000013; // nop
    dut.if_stage_inst.imem[4] = 32'h002081B3; // add  x3, x1, x2
    dut.if_stage_inst.imem[5] = 32'h40208233; // sub  x4, x1, x2
    dut.if_stage_inst.imem[6] = 32'h0020F2B3; // and  x5, x1, x2
    dut.if_stage_inst.imem[7] = 32'h0020E333; // or   x6, x1, x2
    for (i = 8; i < 1024; i = i + 1) dut.if_stage_inst.imem[i] = 32'h00000013;

    @(posedge clk); @(posedge clk); reset = 0;
    repeat(30) @(posedge clk);

    $display("\n=== Program 1: Basic ALU ===");
    check_reg(1, 32'd10, "addi x1=10");
    check_reg(2, 32'd5,  "addi x2=5");
    check_reg(3, 32'd15, "add  x3=15");
    check_reg(4, 32'd5,  "sub  x4=5");
    check_reg(5, 32'd0,  "and  x5=0");
    check_reg(6, 32'd15, "or   x6=15");

    // Program 2: Data hazards (forwarding)
    //   addi x1, x0, 7 / addi x2, x1, 3 / add x3, x1, x2
    reset = 1; @(posedge clk); @(posedge clk);
    dut.if_stage_inst.imem[0] = 32'h00700093; // addi x1, x0, 7
    dut.if_stage_inst.imem[1] = 32'h00308113; // addi x2, x1, 3
    dut.if_stage_inst.imem[2] = 32'h002081B3; // add  x3, x1, x2
    for (i = 3; i < 1024; i = i + 1) dut.if_stage_inst.imem[i] = 32'h00000013;
    reset = 0;
    repeat(30) @(posedge clk);

    $display("\n=== Program 2: Forwarding ===");
    check_reg(1, 32'd7,  "x1 = 7");
    check_reg(2, 32'd10, "x2 = 10");
    check_reg(3, 32'd17, "x3 = 17");

    // Program 3: Load-use hazard (store then load, stall required)
    //   addi x1, x0, 100 / addi x2, x0, 42 / nop×3
    //   sw x2, 0(x1) / nop×3 / lw x3, 0(x1) / addi x4, x3, 1
    reset = 1; @(posedge clk); @(posedge clk);
    dut.if_stage_inst.imem[0]  = 32'h06400093; // addi x1, x0, 100
    dut.if_stage_inst.imem[1]  = 32'h02A00113; // addi x2, x0, 42
    dut.if_stage_inst.imem[2]  = 32'h00000013; // nop
    dut.if_stage_inst.imem[3]  = 32'h00000013; // nop
    dut.if_stage_inst.imem[4]  = 32'h00000013; // nop
    dut.if_stage_inst.imem[5]  = 32'h0020A023; // sw x2, 0(x1)
    dut.if_stage_inst.imem[6]  = 32'h00000013; // nop
    dut.if_stage_inst.imem[7]  = 32'h00000013; // nop
    dut.if_stage_inst.imem[8]  = 32'h00000013; // nop
    dut.if_stage_inst.imem[9]  = 32'h0000A183; // lw x3, 0(x1)
    dut.if_stage_inst.imem[10] = 32'h00118213; // addi x4, x3, 1
    for (i = 11; i < 1024; i = i + 1) dut.if_stage_inst.imem[i] = 32'h00000013;
    reset = 0;
    repeat(60) @(posedge clk);

    $display("\n=== Program 3: Load-Use Hazard ===");
    check_reg(3, 32'd42, "x3 = 42 (load)");
    check_reg(4, 32'd43, "x4 = 43 (stall)");

    $display("\n=== Done ===");
    $finish;
end

initial begin
    $dumpfile("cpu_test.vcd");
    $dumpvars(0, tb_cpu);
end

endmodule
