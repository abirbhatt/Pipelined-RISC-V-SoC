// ex_stage.v — Execute (pipeline stage 3)
// Runs the ALU, resolves forwarding, evaluates branches, and drives EX/MEM register.
module ex_stage (
    input         clk,
    input         reset,
    input         stall,    // freeze EX/MEM register while mem_stall is active

    // ID/EX pipeline register inputs
    input  [31:0] id_pc,
    input  [31:0] id_rs1_data,
    input  [31:0] id_rs2_data,
    input  [31:0] id_imm,
    input  [4:0]  id_rs1_addr,
    input  [4:0]  id_rs2_addr,
    input  [4:0]  id_rd_addr,
    input  [3:0]  id_alu_op,
    input         id_alu_src,
    input         id_mem_read,
    input         id_mem_write,
    input         id_reg_write,
    input         id_branch,
    input         id_jump,
    input  [2:0]  id_funct3,

    // Forwarding: 00=regfile, 01=MEM stage, 10=WB stage
    input  [1:0]  forward_a,
    input  [1:0]  forward_b,
    input  [31:0] mem_result,
    input  [31:0] wb_result,

    // EX/MEM pipeline register outputs
    output reg [31:0] ex_pc,
    output reg [31:0] ex_alu_result,
    output reg [31:0] ex_rs2_data,
    output reg [4:0]  ex_rd_addr,
    output reg [4:0]  ex_rs1_addr,
    output reg [4:0]  ex_rs2_addr,
    output reg        ex_mem_read,
    output reg        ex_mem_write,
    output reg        ex_reg_write,
    output reg [2:0]  ex_funct3,

    // Branch feedback to IF stage
    output reg        branch_taken,
    output reg [31:0] branch_target
);

// Forwarding muxes
reg [31:0] operand_a;
reg [31:0] operand_b_rs2;
reg [31:0] operand_b;

always @(*) begin
    case (forward_a)
        2'b01:   operand_a = mem_result;
        2'b10:   operand_a = wb_result;
        default: operand_a = id_rs1_data;
    endcase
end

always @(*) begin
    case (forward_b)
        2'b01:   operand_b_rs2 = mem_result;
        2'b10:   operand_b_rs2 = wb_result;
        default: operand_b_rs2 = id_rs2_data;
    endcase
end

always @(*) begin
    operand_b = id_alu_src ? id_imm : operand_b_rs2;
end

// ALU
wire [31:0] alu_result;
wire        alu_zero;

alu alu_inst (
    .operand_a (operand_a),
    .operand_b (operand_b),
    .alu_op    (id_alu_op),
    .result    (alu_result),
    .zero      (alu_zero)
);

// Branch condition evaluation
wire branch_condition;
reg  branch_condition_r;
assign branch_condition = branch_condition_r;

always @(*) begin
    case (id_funct3)
        3'b000: branch_condition_r = alu_zero;         // beq
        3'b001: branch_condition_r = !alu_zero;        // bne
        3'b100: branch_condition_r = alu_result[31];   // blt (sign of a-b)
        3'b101: branch_condition_r = !alu_result[31];  // bge
        default: branch_condition_r = 1'b0;
    endcase
end

// EX/MEM pipeline register
always @(posedge clk) begin
    if (reset) begin
        ex_pc         <= 32'b0;
        ex_alu_result <= 32'b0;
        ex_rs2_data   <= 32'b0;
        ex_rd_addr    <= 5'b0;
        ex_rs1_addr   <= 5'b0;
        ex_rs2_addr   <= 5'b0;
        ex_mem_read   <= 1'b0;
        ex_mem_write  <= 1'b0;
        ex_reg_write  <= 1'b0;
        ex_funct3     <= 3'b0;
        branch_taken  <= 1'b0;
        branch_target <= 32'b0;
    end
    else if (!stall) begin
        ex_pc         <= id_pc;
        ex_alu_result <= alu_result;
        ex_rs2_data   <= operand_b_rs2;
        ex_rd_addr    <= id_rd_addr;
        ex_rs1_addr   <= id_rs1_addr;
        ex_rs2_addr   <= id_rs2_addr;
        ex_mem_read   <= id_mem_read;
        ex_mem_write  <= id_mem_write;
        ex_reg_write  <= id_reg_write;
        ex_funct3     <= id_funct3;
        branch_taken  <= (id_branch && branch_condition) || id_jump;
        branch_target <= id_pc + id_imm;
    end
end

endmodule
