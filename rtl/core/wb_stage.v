// wb_stage.v — Write Back (pipeline stage 5)
// Purely combinational: routes MEM/WB register to the register file write port.
module wb_stage (
    input  [31:0] mem_result,
    input  [4:0]  mem_rd_addr,
    input         mem_reg_write,
    output [31:0] wb_rd_data,
    output [4:0]  wb_rd_addr,
    output        wb_we
);

assign wb_rd_data = mem_result;
assign wb_rd_addr = mem_rd_addr;
assign wb_we      = mem_reg_write;

endmodule
