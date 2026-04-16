// mem_stage.v — Memory Access (pipeline stage 4)
// AXI4-Lite master. Issues read/write transactions and stalls the pipeline
// while a transaction is in flight.
//
// State machine:
//   IDLE   → non-memory ops pass ALU result through immediately (no stall)
//   WAIT_R → load in flight; stall until RVALID, then latch RDATA into MEM/WB
//   WAIT_B → store in flight; stall until BVALID (write acknowledged)
module mem_stage (
    input         clk,
    input         reset,

    // EX/MEM pipeline register inputs
    input  [31:0] ex_alu_result,
    input  [31:0] ex_rs2_data,
    input  [4:0]  ex_rd_addr,
    input         ex_mem_read,
    input         ex_mem_write,
    input         ex_reg_write,
    input  [2:0]  ex_funct3,

    // MEM/WB pipeline register outputs
    output reg [31:0] mem_result,
    output reg [4:0]  mem_rd_addr,
    output reg        mem_reg_write,

    // Stall signal to freeze IF/ID/EX while AXI transaction is in flight
    output wire       mem_stall,

    // AXI4-Lite master port
    output reg  [31:0] ARADDR,
    output reg         ARVALID,
    input  wire        ARREADY,
    input  wire [31:0] RDATA,
    input  wire [1:0]  RRESP,
    input  wire        RVALID,
    output wire        RREADY,

    output reg  [31:0] AWADDR,
    output reg         AWVALID,
    input  wire        AWREADY,
    output reg  [31:0] WDATA,
    output reg  [3:0]  WSTRB,
    output reg         WVALID,
    input  wire        WREADY,
    input  wire [1:0]  BRESP,
    input  wire        BVALID,
    output wire        BREADY
);

localparam IDLE   = 2'b00;
localparam WAIT_R = 2'b01;
localparam WAIT_B = 2'b10;

reg [1:0] state;

assign mem_stall = (state != IDLE);
assign RREADY    = 1'b1;
assign BREADY    = 1'b1;

always @(posedge clk) begin
    if (reset) begin
        state         <= IDLE;
        ARVALID       <= 1'b0;
        ARADDR        <= 32'b0;
        AWVALID       <= 1'b0;
        AWADDR        <= 32'b0;
        WVALID        <= 1'b0;
        WDATA         <= 32'b0;
        WSTRB         <= 4'b0;
        mem_result    <= 32'b0;
        mem_rd_addr   <= 5'b0;
        mem_reg_write <= 1'b0;
    end
    else begin
        case (state)
            IDLE: begin
                if (ex_mem_read) begin
                    ARADDR        <= ex_alu_result;
                    ARVALID       <= 1'b1;
                    mem_rd_addr   <= ex_rd_addr;
                    mem_reg_write <= 1'b0;  // held low until RDATA arrives
                    state         <= WAIT_R;
                end
                else if (ex_mem_write) begin
                    AWADDR        <= ex_alu_result;
                    AWVALID       <= 1'b1;
                    WDATA         <= ex_rs2_data;
                    WSTRB         <= 4'b1111;
                    WVALID        <= 1'b1;
                    mem_rd_addr   <= ex_rd_addr;
                    mem_reg_write <= 1'b0;
                    state         <= WAIT_B;
                end
                else begin
                    mem_result    <= ex_alu_result;
                    mem_rd_addr   <= ex_rd_addr;
                    mem_reg_write <= ex_reg_write;
                end
            end

            WAIT_R: begin
                ARVALID <= 1'b0;
                if (RVALID) begin
                    mem_result    <= RDATA;
                    mem_reg_write <= 1'b1;
                    state         <= IDLE;
                end
            end

            WAIT_B: begin
                AWVALID <= 1'b0;
                WVALID  <= 1'b0;
                if (BVALID) begin
                    mem_result <= 32'b0;
                    state      <= IDLE;
                end
            end

            default: state <= IDLE;
        endcase
    end
end

endmodule
