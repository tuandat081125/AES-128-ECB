import axi_vip_pkg::*;
import verification_design_axi_vip_0_0_pkg::*;    

module aes128_vip_sim(

  );
  bit aclk = 0;
  bit aresetn = 0;
  
  xil_axi_ulong BASE_ADDR    = 32'hC0000000;
  xil_axi_ulong CTRL_ADDR    = BASE_ADDR + 32'h00;
  xil_axi_ulong STATUS_ADDR  = BASE_ADDR + 32'h04;
  xil_axi_ulong KEY0_ADDR    = BASE_ADDR + 32'h10;
  xil_axi_ulong KEY1_ADDR    = BASE_ADDR + 32'h14;
  xil_axi_ulong KEY2_ADDR    = BASE_ADDR + 32'h18;
  xil_axi_ulong KEY3_ADDR    = BASE_ADDR + 32'h1C;
  xil_axi_ulong DIN0_ADDR    = BASE_ADDR + 32'h20;
  xil_axi_ulong DIN1_ADDR    = BASE_ADDR + 32'h24;
  xil_axi_ulong DIN2_ADDR    = BASE_ADDR + 32'h28;
  xil_axi_ulong DIN3_ADDR    = BASE_ADDR + 32'h2C;
  xil_axi_ulong DOUT0_ADDR   = BASE_ADDR + 32'h30;
  xil_axi_ulong DOUT1_ADDR   = BASE_ADDR + 32'h34;
  xil_axi_ulong DOUT2_ADDR   = BASE_ADDR + 32'h38;
  xil_axi_ulong DOUT3_ADDR   = BASE_ADDR + 32'h3C;
  xil_axi_prot_t prot = 0;
  
  xil_axi_ulong CTRL_START   = 32'h1;  // bit [0]  - start (xung)
  xil_axi_ulong CTRL_INV     = 32'h2;  // bit [1]  - inv (encrypt/decrypt)
  xil_axi_ulong CTRL_IRQ_EN  = 32'h4;  // bit [2]  - irq_en
  xil_axi_ulong CTRL_IRQ_RST = 32'h8;  // bit [3]  - irq_rst (clear)
  
  
  task write128(input bit [127:0] data,input longint base_addr);
    master_agent.AXI4LITE_WRITE_BURST(base_addr + 32'h0, prot, data[127:96], resp);
    master_agent.AXI4LITE_WRITE_BURST(base_addr + 32'h4, prot, data[95:64],  resp);
    master_agent.AXI4LITE_WRITE_BURST(base_addr + 32'h8, prot, data[63:32],  resp);
    master_agent.AXI4LITE_WRITE_BURST(base_addr + 32'hC, prot, data[31:0],   resp);
  endtask
  
  task read128(output bit [127:0] data, input longint base_addr);
    master_agent.AXI4LITE_READ_BURST(base_addr + 32'h0, prot, data[127:96], resp);
    master_agent.AXI4LITE_READ_BURST(base_addr + 32'h4, prot, data[95:64], resp);
    master_agent.AXI4LITE_READ_BURST(base_addr + 32'h8, prot, data[63:32], resp);
    master_agent.AXI4LITE_READ_BURST(base_addr + 32'hC, prot, data[31:0], resp);
  endtask
  
  
  //Test Data
  bit [127:0] key = 128'h000102030405060708090a0b0c0d0e0f;
  bit [127:0] data_in_enc = 128'h00112233445566778899aabbccddeeff;
  bit [127:0] data_in_dec = 128'h69c4e0d86a7b0430d8cdb78070b4c55a;
  bit [127:0] data_rd1, data_rd2;
  xil_axi_resp_t resp;

  always #5ns aclk = ~aclk;

  wire interrupt;
  
  verification_design_wrapper DUT (.aclk_0(aclk), .aresetn_0(aresetn), .interrupt_0(interrupt));
  verification_design_axi_vip_0_0_mst_t master_agent; 

  initial begin
    //Create an agent
    master_agent = new("master vip agent",DUT.verification_design_i.axi_vip_0.inst.IF );

    // set tag for agents for easy debug
    master_agent.set_agent_tag("Master VIP");

    // set print out verbosity level.
    master_agent.set_verbosity(400);

    //Start the agent
    master_agent.start_master();
    
    #50ns
      aresetn = 1;
      
    //Encrypt
    #20ns
      write128(key, KEY0_ADDR);
    #20ns
      write128(data_in_enc, DIN0_ADDR);
    #20ns
      master_agent.AXI4LITE_WRITE_BURST(CTRL_ADDR, prot, 32'h0 | CTRL_START | CTRL_IRQ_EN, resp);

    wait(interrupt);
    
    #20ns
      master_agent.AXI4LITE_WRITE_BURST(CTRL_ADDR, prot, 32'h0 | CTRL_IRQ_RST, resp);

    #20ns
      read128(data_rd1, DOUT0_ADDR);
    
    //Decrypt 
    #20ns
      write128(key, KEY0_ADDR);
    #20ns
      write128(data_in_dec, DIN0_ADDR);
    #20ns
      master_agent.AXI4LITE_WRITE_BURST(CTRL_ADDR, prot, 32'h0 | CTRL_START | CTRL_IRQ_EN | CTRL_INV, resp);

    wait(interrupt);

    #20ns
      read128(data_rd2, DOUT0_ADDR);
    
    
    
    #20ns
      if (data_rd1 == data_in_dec)
        $display("Data encryption match, test succeeded");
      else
        $display("Data encryption do not match, test failed");
        
      if (data_rd2 == data_in_enc)
        $display("Data decryption match, test succeeded");
      else
        $display("Data decryption do not match, test failed");

    $finish;
  end
  
   // Watchdog
  initial begin
    #100us;
    $fatal(1, "TIMEOUT: qua 100us ma test chua xong");
  end
endmodule