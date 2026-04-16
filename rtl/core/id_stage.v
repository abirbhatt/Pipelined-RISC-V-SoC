// id_stage.v — Instruction Decode (pipeline stage 2)
// Extracts fields from the raw instruction, reads the register file,
// sign-extends immediates, and drives the ID/EX pipeline register.
module id_stage (
    input         clk,
    input         reset,

    // IF/ID pipeline register inputs
    input  [31:0] if_pc,
    input  [31:0] if_instr,

    // Register file interface (combinational reads)
    output [4:0]  rs1_addr,
    output [4:0]  rs2_addr,
    output [4:0]  id_rs1_addr,
    output [4:0]  id_rs2_addr,
    input  [31:0] rs1_data,
    input  [31:0] rs2_data,

    // WB write-back (for register file write port)
    input         wb_we,
    input  [4:0]  wb_rd_addr,
    input  [31:0] wb_rd_data,

    // ID/EX pipeline register outputs
    output reg [31:0] id_pc,
    output reg [31:0] id_rs1_data,
    output reg [31:0] id_rs2_data,
    output reg [31:0] id_imm,
    output reg [4:0]  id_rs1_addr_ex,
    output reg [4:0]  id_rs2_addr_ex,
    output reg [4:0]  id_rd_addr,
    output reg [3:0]  id_alu_op,
    output reg        id_alu_src,
    output reg        id_mem_read,
    output reg        id_mem_write,
    output reg        id_reg_write,
    output reg        id_branch,
    output reg        id_jump,
    output reg [2:0]  id_funct3,

    // Hazard control
    input             flush,
    input             stall
);

// Opcode constants
localparam OP_R      = 7'b0110011;
localparam OP_I      = 7'b0010011;
localparam OP_LOAD   = 7'b0000011;
localparam OP_STORE  = 7'b0100011;
localparam OP_BRANCH = 7'b1100011;
localparam OP_JAL    = 7'b1101111;
localparam OP_JALR   = 7'b1100111;
localparam OP_LUI    = 7'b0110111;
localparam OP_AUIPC  = 7'b0010111;

// ALU operation codes (must match alu.v)
localparam ALU_ADD  = 4'b0000;
localparam ALU_SUB  = 4'b0001;
localparam ALU_AND  = 4'b0010;
localparam ALU_OR   = 4'b0011;
localparam ALU_XOR  = 4'b0100;
localparam ALU_SLT  = 4'b0101;
localparam ALU_SLTU = 4'b0110;
localparam ALU_SLL  = 4'b0111;
localparam ALU_SRL  = 4'b1000;
localparam ALU_SRA  = 4'b1001;
localparam ALU_PASS = 4'b1010;

// Instruction field extraction
wire [6:0] opcode = if_instr[6:0];
wire [2:0] funct3 = if_instr[14:12];
wire [6:0] funct7 = if_instr[31:25];
wire [4:0] rs1    = if_instr[19:15];
wire [4:0] rs2    = if_instr[24:20];
wire [4:0] rd     = if_instr[11:7];

assign rs1_addr    = rs1;
assign rs2_addr    = rs2;
assign id_rs1_addr = rs1;
assign id_rs2_addr = rs2;

// Immediate sign-extension for each instruction format
wire [31:0] imm_i = {{20{if_instr[31]}}, if_instr[31:20]};
wire [31:0] imm_s = {{20{if_instr[31]}}, if_instr[31:25], if_instr[11:7]};
wire [31:0] imm_b = {{19{if_instr[31]}}, if_instr[31], if_instr[7],
                      if_instr[30:25], if_instr[11:8], 1'b0};
wire [31:0] imm_u = {if_instr[31:12], 12'b0};
wire [31:0] imm_j = {{11{if_instr[31]}}, if_instr[31], if_instr[19:12],
                      if_instr[20], if_instr[30:21], 1'b0};

always @(posedge clk) begin
    if (reset || flush) begin
        id_pc          <= 32'b0;
        id_rs1_data    <= 32'b0;
        id_rs2_data    <= 32'b0;
        id_imm         <= 32'b0;
        id_rs1_addr_ex <= 5'b0;
        id_rs2_addr_ex <= 5'b0;
        id_rd_addr     <= 5'b0;
        id_alu_op      <= ALU_ADD;
        id_alu_src     <= 1'b0;
        id_mem_read    <= 1'b0;
        id_mem_write   <= 1'b0;
        id_reg_write   <= 1'b0;
        id_branch      <= 1'b0;
        id_jump        <= 1'b0;
        id_funct3      <= 3'b0;
    end
    else if (!stall) begin
        id_pc          <= if_pc;
        id_rs1_data    <= rs1_data;
        id_rs2_data    <= rs2_data;
        id_rs1_addr_ex <= rs1;
        id_rs2_addr_ex <= rs2;
        id_rd_addr     <= rd;
        id_funct3      <= funct3;

        // Default: no memory, no branch, no write
        id_mem_read  <= 1'b0;
        id_mem_write <= 1'b0;
        id_branch    <= 1'b0;
        id_jump      <= 1'b0;
        id_alu_src   <= 1'b0;
        id_reg_write <= 1'b0;
        id_imm       <= 32'b0;
        id_alu_op    <= ALU_ADD;

        case (opcode)
            OP_R: begin
                id_reg_write <= 1'b1;
                id_alu_src   <= 1'b0;
                case ({funct7, funct3})
                    10'b0000000_000: id_alu_op <= ALU_ADD;
                    10'b0100000_000: id_alu_op <= ALU_SUB;
                    10'b0000000_111: id_alu_op <= ALU_AND;
                    10'b0000000_110: id_alu_op <= ALU_OR;
                    10'b0000000_100: id_alu_op <= ALU_XOR;
                    10'b0000000_010: id_alu_op <= ALU_SLT;
                    10'b0000000_011: id_alu_op <= ALU_SLTU;
                    10'b0000000_001: id_alu_op <= ALU_SLL;
                    10'b0000000_101: id_alu_op <= ALU_SRL;
                    10'b0100000_101: id_alu_op <= ALU_SRA;
                    default:         id_alu_op <= ALU_ADD;
                endcase
            end

            OP_I: begin
                id_reg_write <= 1'b1;
                id_alu_src   <= 1'b1;
                id_imm       <= imm_i;
                case (funct3)
                    3'b000: id_alu_op <= ALU_ADD;
                    3'b111: id_alu_op <= ALU_AND;
                    3'b110: id_alu_op <= ALU_OR;
                    3'b100: id_alu_op <= ALU_XOR;
                    3'b010: id_alu_op <= ALU_SLT;
                    3'b011: id_alu_op <= ALU_SLTU;
                    3'b001: id_alu_op <= ALU_SLL;
                    3'b101: id_alu_op <= (funct7[5]) ? ALU_SRA : ALU_SRL;
                    default: id_alu_op <= ALU_ADD;
                endcase
            end

            OP_LOAD: begin
                id_reg_write <= 1'b1;
                id_mem_read  <= 1'b1;
                id_alu_src   <= 1'b1;
                id_alu_op    <= ALU_ADD;
                id_imm       <= imm_i;
            end

            OP_STORE: begin
                id_reg_write <= 1'b0;
                id_mem_write <= 1'b1;
                id_alu_src   <= 1'b1;
                id_alu_op    <= ALU_ADD;
                id_imm       <= imm_s;
            end

            OP_BRANCH: begin
                id_branch    <= 1'b1;
                id_reg_write <= 1'b0;
                id_alu_src   <= 1'b0;
                id_alu_op    <= ALU_SUB;
                id_imm       <= imm_b;
            end

            OP_JAL: begin
                id_jump      <= 1'b1;
                id_reg_write <= 1'b1;
                id_alu_src   <= 1'b1;
                id_imm       <= imm_j;
                id_alu_op    <= ALU_ADD;
            end

            OP_JALR: begin
                id_jump      <= 1'b1;
                id_reg_write <= 1'b1;
                id_alu_src   <= 1'b1;
                id_imm       <= imm_i;
                id_alu_op    <= ALU_ADD;
            end

            OP_LUI: begin
                id_reg_write <= 1'b1;
                id_alu_src   <= 1'b1;
                id_imm       <= imm_u;
                id_alu_op    <= ALU_PASS;
            end

            OP_AUIPC: begin
                id_reg_write <= 1'b1;
                id_alu_src   <= 1'b1;
                id_imm       <= imm_u;
                id_alu_op    <= ALU_ADD;
            end

            default:
                id_reg_write <= 1'b0;
        endcase
    end
end

endmodule
