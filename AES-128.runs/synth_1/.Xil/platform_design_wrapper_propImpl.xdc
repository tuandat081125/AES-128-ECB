set_property SRC_FILE_INFO {cfile:F:/Project/AES-128-IP/AES-128.srcs/constrs_1/new/clock_freq.xdc rfile:../../../AES-128.srcs/constrs_1/new/clock_freq.xdc id:1} [current_design]
set_property src_info {type:XDC file:1 line:1 export:INPUT save:INPUT read:READ} [current_design]
create_clock -period 10.000 -name clk [get_ports s00_axi_aclk]
