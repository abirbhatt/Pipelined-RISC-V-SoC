// regfile.v — 32×32 register file with write-through forwarding
// x0 is hardwired to zero. Read ports are combinational; writes are clocked.
// Write-through: if WB writes the same register being read, the new value
// is returned immediately (prevents a stale read in the same cycle).
module regfile (
    input         clk,
    input         reset,
    input  [4:0]  rs1_addr,
    output [31:0] rs1_data,
    input  [4:0]  rs2_addr,
    output [31:0] rs2_data,
    input         we,
    input  [4:0]  rd_addr,
    input  [31:0] rd_data
);

reg [31:0] registers [0:31];

integer j;
initial begin
    for (j = 0; j < 32; j = j + 1)
        registers[j] = 32'b0;
end

// Write-through: return new value if WB is writing the same register this cycle
assign rs1_data = (rs1_addr == 5'b0)         ? 32'b0   :
                  (we && rd_addr == rs1_addr) ? rd_data :
                  registers[rs1_addr];

assign rs2_data = (rs2_addr == 5'b0)         ? 32'b0   :
                  (we && rd_addr == rs2_addr) ? rd_data :
                  registers[rs2_addr];

integer i;
always @(posedge clk) begin
    if (reset) begin
        for (i = 0; i < 32; i = i + 1)
            registers[i] <= 32'b0;
    end
    else if (we && rd_addr != 5'b0)
        registers[rd_addr] <= rd_data;
end

endmodule
