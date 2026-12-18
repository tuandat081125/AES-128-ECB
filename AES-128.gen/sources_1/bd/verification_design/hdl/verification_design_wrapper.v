//Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
//Copyright 2022-2025 Advanced Micro Devices, Inc. All Rights Reserved.
//--------------------------------------------------------------------------------
//Tool Version: Vivado v.2025.2 (win64) Build 6299465 Fri Nov 14 19:35:11 GMT 2025
//Date        : Thu Dec 17 15:37:27 2026
//Host        : LAPTOP-3O671DBN running 64-bit major release  (build 9200)
//Command     : generate_target verification_design_wrapper.bd
//Design      : verification_design_wrapper
//Purpose     : IP block netlist
//--------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

module verification_design_wrapper
   (aclk_0,
    aresetn_0,
    interrupt_0);
  input aclk_0;
  input aresetn_0;
  output interrupt_0;

  wire aclk_0;
  wire aresetn_0;
  wire interrupt_0;

  verification_design verification_design_i
       (.aclk_0(aclk_0),
        .aresetn_0(aresetn_0),
        .interrupt_0(interrupt_0));
endmodule
