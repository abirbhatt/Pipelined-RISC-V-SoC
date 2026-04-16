// bram_axi.v — 4KB block RAM with AXI4-Lite slave interface
// ARREADY/AWREADY/WREADY tied high (always ready). One-cycle read latency.
module bram_axi #(
    parameter ADDR_WIDTH = 12,
    parameter DATA_WIDTH = 32,
    parameter MEM_DEPTH  = 1024
) (
    input  wire                   clk,
    input  wire                   reset,

    input  wire [DATA_WIDTH-1:0]  ARADDR,
    input  wire                   ARVALID,
    output wire                   ARREADY,
    output wire [DATA_WIDTH-1:0]  RDATA,
    output wire [1:0]             RRESP,
    output wire                   RVALID,
    input  wire                   RREADY,

    input  wire [DATA_WIDTH-1:0]  AWADDR,
    input  wire                   AWVALID,
    output wire                   AWREADY,
    input  wire [DATA_WIDTH-1:0]  WDATA,
    input  wire [3:0]             WSTRB,
    input  wire                   WVALID,
    output wire                   WREADY,
    output wire [1:0]             BRESP,
    output wire                   BVALID,
    input  wire                   BREADY
);

reg [DATA_WIDTH-1:0] mem [0:MEM_DEPTH-1];

wire [ADDR_WIDTH-3:0] ar_index = ARADDR[ADDR_WIDTH-1:2];
wire [ADDR_WIDTH-3:0] aw_index = AWADDR[ADDR_WIDTH-1:2];

// Read path
assign ARREADY = 1'b1;
assign RRESP   = 2'b00;

reg                  rvalid_r;
reg [DATA_WIDTH-1:0] rdata_r;

always @(posedge clk) begin
    if (reset) begin
        rvalid_r <= 1'b0;
        rdata_r  <= 32'b0;
    end
    else if (ARVALID && ARREADY) begin
        rvalid_r <= 1'b1;
        rdata_r  <= mem[ar_index];
    end
    else if (RVALID && RREADY)
        rvalid_r <= 1'b0;
end

assign RVALID = rvalid_r;
assign RDATA  = rdata_r;

// Write path
assign AWREADY = 1'b1;
assign WREADY  = 1'b1;
assign BRESP   = 2'b00;

reg bvalid_r;

always @(posedge clk) begin
    if (reset)
        bvalid_r <= 1'b0;
    else if (AWVALID && WVALID)
        bvalid_r <= 1'b1;
    else if (bvalid_r && BREADY)
        bvalid_r <= 1'b0;
end

always @(posedge clk) begin
    if (AWVALID && WVALID)
        mem[aw_index] <= WDATA;
end

assign BVALID = bvalid_r;

endmodule
