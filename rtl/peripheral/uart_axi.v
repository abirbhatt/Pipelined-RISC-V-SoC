// uart_axi.v — AXI4-Lite UART transmitter (8N1)
//
// Register map (relative to peripheral base address):
//   0x00 — TX data (write a byte to transmit)
//   0x04 — Status  (bit 0 = tx_busy; poll before writing)
module uart_axi #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 115_200
) (
    input  wire        clk,
    input  wire        reset,
    output reg         uart_tx,

    input  wire [31:0] ARADDR,  input  wire ARVALID, output wire ARREADY,
    output wire [31:0] RDATA,   output wire [1:0] RRESP, output wire RVALID, input wire RREADY,
    input  wire [31:0] AWADDR,  input  wire AWVALID, output wire AWREADY,
    input  wire [31:0] WDATA,   input  wire [3:0] WSTRB, input wire WVALID, output wire WREADY,
    output wire [1:0]  BRESP,   output wire BVALID, input wire BREADY
);

// Baud rate generator
localparam integer BAUD_DIV = CLK_FREQ / BAUD_RATE;

reg [$clog2(BAUD_DIV)-1:0] baud_cnt;
reg baud_tick;

always @(posedge clk) begin
    if (reset) begin
        baud_cnt  <= 0;
        baud_tick <= 1'b0;
    end
    else if (baud_cnt == BAUD_DIV - 1) begin
        baud_cnt  <= 0;
        baud_tick <= 1'b1;
    end
    else begin
        baud_cnt  <= baud_cnt + 1;
        baud_tick <= 1'b0;
    end
end

// TX shift register: 10-bit 8N1 frame {stop, D7..D0, start}
reg [9:0]  tx_shift;
reg [3:0]  tx_bit_cnt;
reg        tx_busy;

always @(posedge clk) begin
    if (reset) begin
        tx_shift   <= 10'h3FF;
        tx_bit_cnt <= 0;
        tx_busy    <= 1'b0;
        uart_tx    <= 1'b1;
    end
    else if (tx_load) begin
        tx_shift   <= {1'b1, tx_data_reg, 1'b0};
        tx_busy    <= 1;
        tx_bit_cnt <= 0;
    end
    else if (tx_busy && baud_tick) begin
        uart_tx    <= tx_shift[0];
        tx_shift   <= {1'b1, tx_shift[9:1]};
        tx_bit_cnt <= tx_bit_cnt + 1;
        if (tx_bit_cnt == 9) tx_busy <= 0;
    end
end

// AXI write path
assign AWREADY = 1'b1;
assign WREADY  = 1'b1;
assign BRESP   = 2'b00;

reg bvalid_r;
reg tx_load;
reg [7:0] tx_data_reg;

always @(posedge clk) begin
    if (reset) begin
        bvalid_r    <= 1'b0;
        tx_load     <= 1'b0;
        tx_data_reg <= 8'b0;
    end
    else begin
        tx_load <= 1'b0;
        if (AWVALID && WVALID) begin
            if (AWADDR[3:0] == 4'h0) begin
                tx_data_reg <= WDATA[7:0];
                tx_load     <= 1'b1;
                $write("%c", WDATA[7:0]);  // simulation output shortcut
            end
            bvalid_r <= 1'b1;
        end
        if (bvalid_r && BREADY)
            bvalid_r <= 1'b0;
    end
end

assign BVALID = bvalid_r;

// AXI read path
assign ARREADY = 1'b1;
assign RRESP   = 2'b00;

reg rvalid_r;
reg [31:0] rdata_r;

always @(posedge clk) begin
    if (reset) begin
        rvalid_r <= 1'b0;
        rdata_r  <= 32'b0;
    end
    else begin
        if (ARVALID) begin
            rvalid_r <= 1'b1;
            rdata_r  <= (ARADDR[3:0] == 4'h4) ? {31'b0, tx_busy} : 32'b0;
        end
        if (rvalid_r && RREADY)
            rvalid_r <= 1'b0;
    end
end

assign RVALID = rvalid_r;
assign RDATA  = rdata_r;

endmodule
