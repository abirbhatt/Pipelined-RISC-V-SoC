// soc_top.v — SoC top level
// Connects cpu_top → axi_interconnect → bram_axi (data memory)
//                                     → uart_axi (serial output)
module soc_top #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 115_200
) (
    input  wire clk,
    input  wire reset,
    output wire uart_tx
);

// CPU ↔ Interconnect
wire [31:0] cpu_ARADDR;  wire cpu_ARVALID; wire cpu_ARREADY;
wire [31:0] cpu_RDATA;   wire [1:0] cpu_RRESP; wire cpu_RVALID; wire cpu_RREADY;
wire [31:0] cpu_AWADDR;  wire cpu_AWVALID; wire cpu_AWREADY;
wire [31:0] cpu_WDATA;   wire [3:0] cpu_WSTRB; wire cpu_WVALID; wire cpu_WREADY;
wire [1:0]  cpu_BRESP;   wire cpu_BVALID;  wire cpu_BREADY;

// Interconnect ↔ BRAM
wire [31:0] bram_ARADDR;  wire bram_ARVALID; wire bram_ARREADY;
wire [31:0] bram_RDATA;   wire [1:0] bram_RRESP; wire bram_RVALID; wire bram_RREADY;
wire [31:0] bram_AWADDR;  wire bram_AWVALID; wire bram_AWREADY;
wire [31:0] bram_WDATA;   wire [3:0] bram_WSTRB; wire bram_WVALID; wire bram_WREADY;
wire [1:0]  bram_BRESP;   wire bram_BVALID;  wire bram_BREADY;

// Interconnect ↔ UART
wire [31:0] uart_ARADDR;  wire uart_ARVALID; wire uart_ARREADY;
wire [31:0] uart_RDATA;   wire [1:0] uart_RRESP; wire uart_RVALID; wire uart_RREADY;
wire [31:0] uart_AWADDR;  wire uart_AWVALID; wire uart_AWREADY;
wire [31:0] uart_WDATA;   wire [3:0] uart_WSTRB; wire uart_WVALID; wire uart_WREADY;
wire [1:0]  uart_BRESP;   wire uart_BVALID;  wire uart_BREADY;

cpu_top cpu_inst (
    .clk          (clk),
    .reset        (reset),
    .imem_ARADDR  (),  .imem_ARVALID (), .imem_ARREADY (1'b1),
    .imem_RDATA   (32'b0), .imem_RRESP (2'b0), .imem_RVALID (1'b0), .imem_RREADY (),
    .dmem_ARADDR  (cpu_ARADDR),  .dmem_ARVALID (cpu_ARVALID),  .dmem_ARREADY (cpu_ARREADY),
    .dmem_RDATA   (cpu_RDATA),   .dmem_RRESP   (cpu_RRESP),   .dmem_RVALID  (cpu_RVALID),  .dmem_RREADY (cpu_RREADY),
    .dmem_AWADDR  (cpu_AWADDR),  .dmem_AWVALID (cpu_AWVALID),  .dmem_AWREADY (cpu_AWREADY),
    .dmem_WDATA   (cpu_WDATA),   .dmem_WSTRB   (cpu_WSTRB),   .dmem_WVALID  (cpu_WVALID),  .dmem_WREADY (cpu_WREADY),
    .dmem_BRESP   (cpu_BRESP),   .dmem_BVALID  (cpu_BVALID),  .dmem_BREADY  (cpu_BREADY)
);

axi_interconnect interconnect_inst (
    .clk      (clk), .reset (reset),
    .m_ARADDR (cpu_ARADDR),  .m_ARVALID (cpu_ARVALID), .m_ARREADY (cpu_ARREADY),
    .m_RDATA  (cpu_RDATA),   .m_RRESP   (cpu_RRESP),   .m_RVALID  (cpu_RVALID),  .m_RREADY (cpu_RREADY),
    .m_AWADDR (cpu_AWADDR),  .m_AWVALID (cpu_AWVALID), .m_AWREADY (cpu_AWREADY),
    .m_WDATA  (cpu_WDATA),   .m_WSTRB   (cpu_WSTRB),   .m_WVALID  (cpu_WVALID),  .m_WREADY (cpu_WREADY),
    .m_BRESP  (cpu_BRESP),   .m_BVALID  (cpu_BVALID),  .m_BREADY  (cpu_BREADY),
    .s0_ARADDR (bram_ARADDR), .s0_ARVALID(bram_ARVALID),.s0_ARREADY(bram_ARREADY),
    .s0_RDATA  (bram_RDATA),  .s0_RRESP  (bram_RRESP),  .s0_RVALID (bram_RVALID), .s0_RREADY(bram_RREADY),
    .s0_AWADDR (bram_AWADDR), .s0_AWVALID(bram_AWVALID),.s0_AWREADY(bram_AWREADY),
    .s0_WDATA  (bram_WDATA),  .s0_WSTRB  (bram_WSTRB),  .s0_WVALID (bram_WVALID), .s0_WREADY(bram_WREADY),
    .s0_BRESP  (bram_BRESP),  .s0_BVALID (bram_BVALID), .s0_BREADY (bram_BREADY),
    .s1_ARADDR (uart_ARADDR), .s1_ARVALID(uart_ARVALID),.s1_ARREADY(uart_ARREADY),
    .s1_RDATA  (uart_RDATA),  .s1_RRESP  (uart_RRESP),  .s1_RVALID (uart_RVALID), .s1_RREADY(uart_RREADY),
    .s1_AWADDR (uart_AWADDR), .s1_AWVALID(uart_AWVALID),.s1_AWREADY(uart_AWREADY),
    .s1_WDATA  (uart_WDATA),  .s1_WSTRB  (uart_WSTRB),  .s1_WVALID (uart_WVALID), .s1_WREADY(uart_WREADY),
    .s1_BRESP  (uart_BRESP),  .s1_BVALID (uart_BVALID), .s1_BREADY (uart_BREADY)
);

bram_axi bram_inst (
    .clk    (clk), .reset (reset),
    .ARADDR (bram_ARADDR), .ARVALID (bram_ARVALID), .ARREADY (bram_ARREADY),
    .RDATA  (bram_RDATA),  .RRESP   (bram_RRESP),   .RVALID  (bram_RVALID),  .RREADY  (bram_RREADY),
    .AWADDR (bram_AWADDR), .AWVALID (bram_AWVALID), .AWREADY (bram_AWREADY),
    .WDATA  (bram_WDATA),  .WSTRB   (bram_WSTRB),   .WVALID  (bram_WVALID),  .WREADY  (bram_WREADY),
    .BRESP  (bram_BRESP),  .BVALID  (bram_BVALID),  .BREADY  (bram_BREADY)
);

uart_axi #(.CLK_FREQ(CLK_FREQ), .BAUD_RATE(BAUD_RATE)) uart_inst (
    .clk    (clk), .reset (reset), .uart_tx (uart_tx),
    .ARADDR (uart_ARADDR), .ARVALID (uart_ARVALID), .ARREADY (uart_ARREADY),
    .RDATA  (uart_RDATA),  .RRESP   (uart_RRESP),   .RVALID  (uart_RVALID),  .RREADY  (uart_RREADY),
    .AWADDR (uart_AWADDR), .AWVALID (uart_AWVALID), .AWREADY (uart_AWREADY),
    .WDATA  (uart_WDATA),  .WSTRB   (uart_WSTRB),   .WVALID  (uart_WVALID),  .WREADY  (uart_WREADY),
    .BRESP  (uart_BRESP),  .BVALID  (uart_BVALID),  .BREADY  (uart_BREADY)
);

endmodule
