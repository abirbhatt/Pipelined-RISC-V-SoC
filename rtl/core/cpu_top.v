// cpu_top.v — RV32I 5-stage pipelined CPU top level
// Wires together IF, ID, EX, MEM, WB stages, the register file, and hazard unit.
// Exposes two AXI4-Lite master ports: one for instruction fetch (imem) and
// one for data memory (dmem, connected to the AXI interconnect).
module cpu_top (
    input         clk,
    input         reset,

    // AXI4-Lite — instruction fetch (if_stage still uses internal imem[])
    output [31:0] imem_ARADDR,
    output        imem_ARVALID,
    input         imem_ARREADY,
    input  [31:0] imem_RDATA,
    input  [1:0]  imem_RRESP,
    input         imem_RVALID,
    output        imem_RREADY,

    // AXI4-Lite — data memory (MEM stage → interconnect → BRAM/UART)
    output [31:0] dmem_ARADDR,
    output        dmem_ARVALID,
    input         dmem_ARREADY,
    input  [31:0] dmem_RDATA,
    input  [1:0]  dmem_RRESP,
    input         dmem_RVALID,
    output        dmem_RREADY,
    output [31:0] dmem_AWADDR,
    output        dmem_AWVALID,
    input         dmem_AWREADY,
    output [31:0] dmem_WDATA,
    output [3:0]  dmem_WSTRB,
    output        dmem_WVALID,
    input         dmem_WREADY,
    input  [1:0]  dmem_BRESP,
    input         dmem_BVALID,
    output        dmem_BREADY
);

// Inter-stage wires
wire [31:0] if_pc, if_instr;

wire [31:0] id_pc, id_rs1_data, id_rs2_data, id_imm;
wire [4:0]  id_rs1_addr, id_rs2_addr, id_rd_addr;
wire [3:0]  id_alu_op;
wire        id_alu_src, id_mem_read, id_mem_write, id_reg_write, id_branch, id_jump;
wire [2:0]  id_funct3;

wire [31:0] ex_alu_result, ex_rs2_data;
wire [4:0]  ex_rd_addr, ex_rs1_addr, ex_rs2_addr;
wire        ex_mem_read, ex_mem_write, ex_reg_write;
wire [2:0]  ex_funct3;
wire        branch_taken;
wire [31:0] branch_target, ex_pc;

wire [31:0] mem_result;
wire [4:0]  mem_rd_addr;
wire        mem_reg_write;

wire [31:0] wb_rd_data;
wire [4:0]  wb_rd_addr;
wire        wb_we;

wire        stall, flush_ex;
wire [1:0]  forward_a, forward_b;

// Forwarding data buses
wire [31:0] mem_forward_data = ex_alu_result;
wire [31:0] wb_forward_data  = mem_result;

wire mem_stall;
wire stall_all = stall | mem_stall;

// IF stage
if_stage if_stage_inst (
    .clk           (clk),
    .reset         (reset),
    .stall         (stall_all),
    .flush         (branch_taken),
    .branch_taken  (branch_taken),
    .branch_target (branch_target),
    .if_pc         (if_pc),
    .if_instr      (if_instr)
);

// Register file
wire [31:0] rs1_data_rf, rs2_data_rf;

regfile regfile_inst (
    .clk      (clk),
    .reset    (reset),
    .rs1_addr (id_rs1_addr),
    .rs1_data (rs1_data_rf),
    .rs2_addr (id_rs2_addr),
    .rs2_data (rs2_data_rf),
    .we       (wb_we),
    .rd_addr  (wb_rd_addr),
    .rd_data  (wb_rd_data)
);

// ID stage
id_stage id_stage_inst (
    .clk            (clk),
    .reset          (reset),
    .if_pc          (if_pc),
    .if_instr       (if_instr),
    .rs1_addr       (id_rs1_addr),
    .rs2_addr       (id_rs2_addr),
    .rs1_data       (rs1_data_rf),
    .rs2_data       (rs2_data_rf),
    .wb_we          (wb_we),
    .wb_rd_addr     (wb_rd_addr),
    .wb_rd_data     (wb_rd_data),
    .id_pc          (id_pc),
    .id_rs1_data    (id_rs1_data),
    .id_rs2_data    (id_rs2_data),
    .id_imm         (id_imm),
    .id_rs1_addr    (id_rs1_addr),
    .id_rs2_addr    (id_rs2_addr),
    .id_rd_addr     (id_rd_addr),
    .id_alu_op      (id_alu_op),
    .id_alu_src     (id_alu_src),
    .id_mem_read    (id_mem_read),
    .id_mem_write   (id_mem_write),
    .id_reg_write   (id_reg_write),
    .id_branch      (id_branch),
    .id_jump        (id_jump),
    .id_funct3      (id_funct3),
    .flush          (flush_ex),
    .stall          (stall_all)
);

// EX stage
ex_stage ex_stage_inst (
    .clk            (clk),
    .reset          (reset),
    .id_pc          (id_pc),
    .id_rs1_data    (id_rs1_data),
    .id_rs2_data    (id_rs2_data),
    .id_imm         (id_imm),
    .id_rs1_addr    (id_rs1_addr),
    .id_rs2_addr    (id_rs2_addr),
    .id_rd_addr     (id_rd_addr),
    .id_alu_op      (id_alu_op),
    .id_alu_src     (id_alu_src),
    .id_mem_read    (id_mem_read),
    .id_mem_write   (id_mem_write),
    .id_reg_write   (id_reg_write),
    .id_branch      (id_branch),
    .id_jump        (id_jump),
    .id_funct3      (id_funct3),
    .forward_a      (forward_a),
    .forward_b      (forward_b),
    .mem_result     (mem_forward_data),
    .wb_result      (wb_forward_data),
    .stall          (mem_stall),
    .ex_pc          (ex_pc),
    .ex_alu_result  (ex_alu_result),
    .ex_rs2_data    (ex_rs2_data),
    .ex_rd_addr     (ex_rd_addr),
    .ex_rs1_addr    (ex_rs1_addr),
    .ex_rs2_addr    (ex_rs2_addr),
    .ex_mem_read    (ex_mem_read),
    .ex_mem_write   (ex_mem_write),
    .ex_reg_write   (ex_reg_write),
    .ex_funct3      (ex_funct3),
    .branch_taken   (branch_taken),
    .branch_target  (branch_target)
);

// MEM stage
mem_stage mem_stage_inst (
    .clk            (clk),
    .reset          (reset),
    .ex_alu_result  (ex_alu_result),
    .ex_rs2_data    (ex_rs2_data),
    .ex_rd_addr     (ex_rd_addr),
    .ex_mem_read    (ex_mem_read),
    .ex_mem_write   (ex_mem_write),
    .ex_reg_write   (ex_reg_write),
    .ex_funct3      (ex_funct3),
    .mem_result     (mem_result),
    .mem_rd_addr    (mem_rd_addr),
    .mem_reg_write  (mem_reg_write),
    .mem_stall      (mem_stall),
    .ARADDR         (dmem_ARADDR),
    .ARVALID        (dmem_ARVALID),
    .ARREADY        (dmem_ARREADY),
    .RDATA          (dmem_RDATA),
    .RRESP          (dmem_RRESP),
    .RVALID         (dmem_RVALID),
    .RREADY         (dmem_RREADY),
    .AWADDR         (dmem_AWADDR),
    .AWVALID        (dmem_AWVALID),
    .AWREADY        (dmem_AWREADY),
    .WDATA          (dmem_WDATA),
    .WSTRB          (dmem_WSTRB),
    .WVALID         (dmem_WVALID),
    .WREADY         (dmem_WREADY),
    .BRESP          (dmem_BRESP),
    .BVALID         (dmem_BVALID),
    .BREADY         (dmem_BREADY)
);

// WB stage
wb_stage wb_stage_inst (
    .mem_result    (mem_result),
    .mem_rd_addr   (mem_rd_addr),
    .mem_reg_write (mem_reg_write),
    .wb_rd_data    (wb_rd_data),
    .wb_rd_addr    (wb_rd_addr),
    .wb_we         (wb_we)
);

// Hazard unit
hazard_unit hazard_unit_inst (
    .ex_rs1_addr  (ex_rs1_addr),
    .ex_rs2_addr  (ex_rs2_addr),
    .ex_rd_addr   (ex_rd_addr),
    .ex_reg_write (ex_reg_write),
    .mem_rd_addr  (mem_rd_addr),
    .mem_reg_write(mem_reg_write),
    .id_rs1_addr  (id_rs1_addr),
    .id_rs2_addr  (id_rs2_addr),
    .id_mem_read  (id_mem_read),
    .id_rd_addr   (id_rd_addr),
    .forward_a    (forward_a),
    .forward_b    (forward_b),
    .stall        (stall),
    .flush_ex     (flush_ex)
);

endmodule
