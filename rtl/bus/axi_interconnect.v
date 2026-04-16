// axi_interconnect.v — AXI4-Lite 1-master 2-slave address decoder
//
// Address map:
//   0x0000_0000 – 0x0000_0FFF  →  slave 0 (BRAM)
//   0x1000_0000 – 0x1FFF_FFFF  →  slave 1 (UART)
module axi_interconnect (
    input  wire         clk,
    input  wire         reset,

    // Master (CPU)
    input  wire [31:0]  m_ARADDR,  input  wire m_ARVALID, output wire m_ARREADY,
    output wire [31:0]  m_RDATA,   output wire [1:0] m_RRESP, output wire m_RVALID, input wire m_RREADY,
    input  wire [31:0]  m_AWADDR,  input  wire m_AWVALID, output wire m_AWREADY,
    input  wire [31:0]  m_WDATA,   input  wire [3:0] m_WSTRB, input wire m_WVALID, output wire m_WREADY,
    output wire [1:0]   m_BRESP,   output wire m_BVALID,  input  wire m_BREADY,

    // Slave 0 (BRAM)
    output wire [31:0]  s0_ARADDR, output wire s0_ARVALID, input wire s0_ARREADY,
    input  wire [31:0]  s0_RDATA,  input  wire [1:0] s0_RRESP, input wire s0_RVALID, output wire s0_RREADY,
    output wire [31:0]  s0_AWADDR, output wire s0_AWVALID, input wire s0_AWREADY,
    output wire [31:0]  s0_WDATA,  output wire [3:0] s0_WSTRB, output wire s0_WVALID, input wire s0_WREADY,
    input  wire [1:0]   s0_BRESP,  input  wire s0_BVALID,  output wire s0_BREADY,

    // Slave 1 (UART)
    output wire [31:0]  s1_ARADDR, output wire s1_ARVALID, input wire s1_ARREADY,
    input  wire [31:0]  s1_RDATA,  input  wire [1:0] s1_RRESP, input wire s1_RVALID, output wire s1_RREADY,
    output wire [31:0]  s1_AWADDR, output wire s1_AWVALID, input wire s1_AWREADY,
    output wire [31:0]  s1_WDATA,  output wire [3:0] s1_WSTRB, output wire s1_WVALID, input wire s1_WREADY,
    input  wire [1:0]   s1_BRESP,  input  wire s1_BVALID,  output wire s1_BREADY
);

// Address decode
wire ar_sel_bram = (m_ARADDR[31:12] == 20'h0);
wire ar_sel_uart = (m_ARADDR[31:28] == 4'h1);
wire aw_sel_bram = (m_AWADDR[31:12] == 20'h0);
wire aw_sel_uart = (m_AWADDR[31:28] == 4'h1);

// Forward to slaves (VALID gated by selection)
assign s0_ARADDR  = m_ARADDR;  assign s0_ARVALID = m_ARVALID & ar_sel_bram;
assign s1_ARADDR  = m_ARADDR;  assign s1_ARVALID = m_ARVALID & ar_sel_uart;
assign s0_AWADDR  = m_AWADDR;  assign s0_AWVALID = m_AWVALID & aw_sel_bram;
assign s1_AWADDR  = m_AWADDR;  assign s1_AWVALID = m_AWVALID & aw_sel_uart;
assign s0_WDATA   = m_WDATA;   assign s0_WSTRB   = m_WSTRB;  assign s0_WVALID = m_WVALID & aw_sel_bram;
assign s1_WDATA   = m_WDATA;   assign s1_WSTRB   = m_WSTRB;  assign s1_WVALID = m_WVALID & aw_sel_uart;
assign s0_BREADY  = m_BREADY & aw_sel_bram;
assign s1_BREADY  = m_BREADY & aw_sel_uart;
assign s0_RREADY  = m_RREADY & ar_sel_bram;
assign s1_RREADY  = m_RREADY & ar_sel_uart;

// Mux responses back to master
assign m_ARREADY = ar_sel_bram ? s0_ARREADY : ar_sel_uart ? s1_ARREADY : 1'b0;
assign m_RDATA   = ar_sel_bram ? s0_RDATA   : s1_RDATA;
assign m_RRESP   = ar_sel_bram ? s0_RRESP   : s1_RRESP;
assign m_RVALID  = ar_sel_bram ? s0_RVALID  : s1_RVALID;
assign m_AWREADY = aw_sel_bram ? s0_AWREADY : aw_sel_uart ? s1_AWREADY : 1'b0;
assign m_WREADY  = aw_sel_bram ? s0_WREADY  : aw_sel_uart ? s1_WREADY  : 1'b0;
assign m_BRESP   = aw_sel_bram ? s0_BRESP   : s1_BRESP;
assign m_BVALID  = aw_sel_bram ? s0_BVALID  : s1_BVALID;

endmodule
