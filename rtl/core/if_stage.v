// if_stage.v — Instruction Fetch (pipeline stage 1)
// Maintains PC and drives the IF/ID pipeline register.
// Instruction memory is a local array loaded by the testbench.
module if_stage (
    input         clk,
    input         reset,
    input         stall,
    input         flush,
    input         branch_taken,
    input  [31:0] branch_target,
    output reg [31:0] if_pc,
    output reg [31:0] if_instr
);

localparam NOP = 32'h00000013;

reg [31:0] pc;
reg [31:0] imem [0:1023];

wire [31:0] fetched_instr = imem[pc[31:2]];

always @(posedge clk) begin
    if (reset)
        pc <= 32'b0;
    else if (stall)
        pc <= pc;
    else if (branch_taken)
        pc <= branch_target;
    else
        pc <= pc + 32'd4;
end

always @(posedge clk) begin
    if (reset) begin
        if_pc    <= 32'b0;
        if_instr <= NOP;
    end
    else if (flush)
        if_instr <= NOP;
    else if (!stall) begin
        if_pc    <= pc;
        if_instr <= fetched_instr;
    end
end

endmodule
