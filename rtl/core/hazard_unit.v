// hazard_unit.v — Forwarding control and load-use stall detection
// Purely combinational. Checks pipeline register addresses each cycle and
// outputs forwarding selects (forward_a/b) and stall/flush signals.
//
// Forwarding priority: MEM stage (more recent) before WB stage.
// Load-use stall: when a load is in EX and the next instruction in ID
// consumes the result, stall ID/IF for one cycle and flush EX.
module hazard_unit (
    // Instruction currently in EX (reads from these registers)
    input [4:0]  ex_rs1_addr,
    input [4:0]  ex_rs2_addr,

    // EX/MEM register — instruction currently in MEM
    input [4:0]  ex_rd_addr,
    input        ex_reg_write,

    // MEM/WB register — instruction currently in WB
    input [4:0]  mem_rd_addr,
    input        mem_reg_write,

    // IF/ID register — instruction currently in ID (for load-use detection)
    input [4:0]  id_rs1_addr,
    input [4:0]  id_rs2_addr,
    input        id_mem_read,   // load currently in EX
    input [4:0]  id_rd_addr,    // load destination register

    // Outputs
    output reg [1:0] forward_a,
    output reg [1:0] forward_b,
    output reg       stall,
    output reg       flush_ex
);

// Forwarding: 2'b00=no forward, 2'b01=from MEM, 2'b10=from WB
always @(*) begin
    forward_a = 2'b00;
    forward_b = 2'b00;

    if (ex_reg_write && (ex_rd_addr != 5'b0) && (ex_rd_addr == ex_rs1_addr))
        forward_a = 2'b01;
    else if (mem_reg_write && (mem_rd_addr != 5'b0) && (mem_rd_addr == ex_rs1_addr))
        forward_a = 2'b10;

    if (ex_reg_write && (ex_rd_addr != 5'b0) && (ex_rd_addr == ex_rs2_addr))
        forward_b = 2'b01;
    else if (mem_reg_write && (mem_rd_addr != 5'b0) && (mem_rd_addr == ex_rs2_addr))
        forward_b = 2'b10;
end

// Load-use stall
always @(*) begin
    if (id_mem_read && (id_rd_addr != 5'b0) &&
        ((id_rd_addr == id_rs1_addr) || (id_rd_addr == id_rs2_addr))) begin
        stall    = 1;
        flush_ex = 1;
    end
    else begin
        stall    = 0;
        flush_ex = 0;
    end
end

endmodule
