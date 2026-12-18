`timescale 1ns/1ps
//------------------------------------------------------------------------------
// aes128_axi_wrapper : loi AES-128 + AXI4-Lite slave
//
//   Ban do thanh ghi (offset byte, 32 bit, ghi ca tu):
//   0x00 CTRL     RW  [0]=start (xung) [1]=inv [2]=irq_en [3]=irq_rst
//   0x04 STATUS   RO  [0]=done [1]=busy
//   0x10..0x1C    KEY       WO  (0x10 = bit [127:96])
//   0x20..0x2C    DATA_IN   RW  (0x20 = bit [127:96])
//   0x30..0x3C    DATA_OUT  RO  (0x30 = bit [127:96])
//------------------------------------------------------------------------------
module aes128_axi_slave #(
  parameter DATA_WIDTH = 32,
  parameter DEPTH      = 16,             // so tu 32 bit trong vung dia chi (>= 16)
  parameter ADDR_WIDTH = $clog2(DEPTH)
)
(
  (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 s_axi_aclk CLK" *)
  (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi, ASSOCIATED_RESET s_axi_aresetn" *)
  input  logic s_axi_aclk,
  (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 s_axi_aresetn RST" *)
  (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
  input  logic s_axi_aresetn,
 
  input  logic [ADDR_WIDTH+1:0]     s_axi_awaddr,
  input  logic [2:0]                s_axi_awprot,
  input  logic                      s_axi_awvalid,
  output logic                      s_axi_awready,
  input  logic [DATA_WIDTH-1:0]     s_axi_wdata,
  input  logic [(DATA_WIDTH/8)-1:0] s_axi_wstrb,
  input  logic                      s_axi_wvalid,
  output logic                      s_axi_wready,
  output logic [1:0]                s_axi_bresp,
  output logic                      s_axi_bvalid,
  input  logic                      s_axi_bready,
  input  logic [ADDR_WIDTH+1:0]     s_axi_araddr,
  input  logic [2:0]                s_axi_arprot,
  input  logic                      s_axi_arvalid,
  output logic                      s_axi_arready,
  output logic [DATA_WIDTH-1:0]     s_axi_rdata,
  output logic [1:0]                s_axi_rresp,
  output logic                      s_axi_rvalid,
  input  logic                      s_axi_rready,
 
  output wire interrupt
);
  wire clk = s_axi_aclk;
  wire rst = ~s_axi_aresetn;
 
  // Reg
  logic [31:0]  CTRL, STATUS;
  logic [127:0] KEY, DATA_IN, DATA_OUT, dout_reg;
  logic         data_out_ready, busy;
 
  assign STATUS = {30'b0, busy, data_out_ready};
 
  // Write
  wire wr_fire = s_axi_awvalid & s_axi_wvalid & ~s_axi_bvalid;
  assign s_axi_awready = wr_fire;
  assign s_axi_wready  = wr_fire;
  assign s_axi_bresp   = 2'b00;
 
  always_ff @(posedge clk) begin
    CTRL[0] <= 1'b0;
    if(busy) CTRL[3] <= 1'b0;
    if (rst) begin
      CTRL         <= '0;
      KEY          <= '0;
      DATA_IN      <= '0;
      s_axi_bvalid <= 1'b0;
    end 
    else if (wr_fire) begin
      s_axi_bvalid <= 1'b1;
      case (s_axi_awaddr[ADDR_WIDTH+1:2])
        0: begin
          CTRL[0] <= s_axi_wdata[0] & ~busy;
          if (!busy) CTRL[1] <= s_axi_wdata[1];
          CTRL[2] <= s_axi_wdata[2];
          CTRL[3] <= s_axi_wdata[3];
        end
        4:  if (!busy) KEY[127:96]     <= s_axi_wdata;
        5:  if (!busy) KEY[95:64]      <= s_axi_wdata;
        6:  if (!busy) KEY[63:32]      <= s_axi_wdata;
        7:  if (!busy) KEY[31:0]       <= s_axi_wdata;
        8:  if (!busy) DATA_IN[127:96] <= s_axi_wdata;
        9:  if (!busy) DATA_IN[95:64]  <= s_axi_wdata;
        10: if (!busy) DATA_IN[63:32]  <= s_axi_wdata;
        11: if (!busy) DATA_IN[31:0]   <= s_axi_wdata;
        default: ;
      endcase
    end 
    else if (s_axi_bready) begin
      s_axi_bvalid <= 1'b0;
    end
  end
 
  // AES
  aes128 aes128_inst (
    .clk(clk), .rst(s_axi_aresetn), .inv(CTRL[1]),
    .data_in(DATA_IN), .key(KEY), .data_out(DATA_OUT),
    .start(CTRL[0]), .data_out_ready(data_out_ready), .busy(busy));
 
 
  assign interrupt = data_out_ready & CTRL[2] & ~CTRL[3] & ~CTRL[0];
 
  // Read
  wire rd_fire = s_axi_arvalid & ~s_axi_rvalid;
  assign s_axi_arready = rd_fire;
  assign s_axi_rresp   = 2'b00;
 
  always_ff @(posedge clk) begin
    if (rst) begin
      s_axi_rvalid <= 1'b0;
      s_axi_rdata  <= '0;
    end 
    else if (rd_fire) begin
      s_axi_rvalid <= 1'b1;
      case (s_axi_araddr[ADDR_WIDTH+1:2])
        0:    s_axi_rdata <= CTRL;
        1:    s_axi_rdata <= STATUS;
        8:    s_axi_rdata <= DATA_IN[127:96];
        9:    s_axi_rdata <= DATA_IN[95:64];
        10:   s_axi_rdata <= DATA_IN[63:32];
        11:   s_axi_rdata <= DATA_IN[31:0];
        12:   s_axi_rdata <= DATA_OUT[127:96];
        13:   s_axi_rdata <= DATA_OUT[95:64];
        14:   s_axi_rdata <= DATA_OUT[63:32];
        15:   s_axi_rdata <= DATA_OUT[31:0];
        default: s_axi_rdata <= '0;
      endcase
    end 
    else if (s_axi_rready) begin
      s_axi_rvalid <= 1'b0;
    end
  end
endmodule
 