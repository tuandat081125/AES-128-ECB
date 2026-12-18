transcript off
onbreak {quit -force}
onerror {quit -force}
transcript on

vlib work
vlib activehdl/xilinx_vip
vlib activehdl/xil_defaultlib
vlib activehdl/axi_infrastructure_v1_1_0
vlib activehdl/axi_vip_v1_1_22

vmap xilinx_vip activehdl/xilinx_vip
vmap xil_defaultlib activehdl/xil_defaultlib
vmap axi_infrastructure_v1_1_0 activehdl/axi_infrastructure_v1_1_0
vmap axi_vip_v1_1_22 activehdl/axi_vip_v1_1_22

vlog -work xilinx_vip  -sv2k12 "+incdir+F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l xil_defaultlib -l axi_infrastructure_v1_1_0 -l axi_vip_v1_1_22 \
"F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/hdl/axi4stream_vip_axi4streampc.sv" \
"F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/hdl/axi_vip_axi4pc.sv" \
"F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/hdl/xil_common_vip_pkg.sv" \
"F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/hdl/axi4stream_vip_pkg.sv" \
"F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/hdl/axi_vip_pkg.sv" \
"F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/hdl/axi4stream_vip_if.sv" \
"F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/hdl/axi_vip_if.sv" \
"F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/hdl/clk_vip_if.sv" \
"F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/hdl/rst_vip_if.sv" \

vlog -work xil_defaultlib  -sv2k12 "+incdir+../../../../../Program/Vivado/2025.2/Vivado/data/rsb/busdef" "+incdir+../../../AES-128.gen/sources_1/bd/verification_design/ipshared/ec67/hdl" "+incdir+F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l xil_defaultlib -l axi_infrastructure_v1_1_0 -l axi_vip_v1_1_22 \
"../../../AES-128.srcs/sources_1/new/add_rcon.sv" \
"../../../AES-128.srcs/sources_1/new/add_round_key.sv" \
"../../../AES-128.srcs/sources_1/new/aes128.sv" \
"../../../AES-128.srcs/sources_1/new/aes128_axi_slave.sv" \
"../../../AES-128.srcs/sources_1/new/inv_mix_columns.sv" \
"../../../AES-128.srcs/sources_1/new/inv_sbox.sv" \
"../../../AES-128.srcs/sources_1/new/inv_shift_rows.sv" \
"../../../AES-128.srcs/sources_1/new/inv_sub_bytes.sv" \
"../../../AES-128.srcs/sources_1/new/mix_columns.sv" \
"../../../AES-128.srcs/sources_1/new/rot_word.sv" \
"../../../AES-128.srcs/sources_1/new/sbox.sv" \
"../../../AES-128.srcs/sources_1/new/shift_rows.sv" \
"../../../AES-128.srcs/sources_1/new/sub_bytes.sv" \

vlog -work xil_defaultlib  -v2k5 "+incdir+../../../../../Program/Vivado/2025.2/Vivado/data/rsb/busdef" "+incdir+../../../AES-128.gen/sources_1/bd/verification_design/ipshared/ec67/hdl" "+incdir+F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l xil_defaultlib -l axi_infrastructure_v1_1_0 -l axi_vip_v1_1_22 \
"../../../AES-128.srcs/sources_1/new/aes128_ip.v" \

vlog -work axi_infrastructure_v1_1_0  -v2k5 "+incdir+../../../../../Program/Vivado/2025.2/Vivado/data/rsb/busdef" "+incdir+../../../AES-128.gen/sources_1/bd/verification_design/ipshared/ec67/hdl" "+incdir+F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l xil_defaultlib -l axi_infrastructure_v1_1_0 -l axi_vip_v1_1_22 \
"../../../AES-128.gen/sources_1/bd/verification_design/ipshared/ec67/hdl/axi_infrastructure_v1_1_vl_rfs.v" \

vlog -work xil_defaultlib  -sv2k12 "+incdir+../../../../../Program/Vivado/2025.2/Vivado/data/rsb/busdef" "+incdir+../../../AES-128.gen/sources_1/bd/verification_design/ipshared/ec67/hdl" "+incdir+F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l xil_defaultlib -l axi_infrastructure_v1_1_0 -l axi_vip_v1_1_22 \
"../../../AES-128.gen/sources_1/bd/verification_design/ip/verification_design_axi_vip_0_0/sim/verification_design_axi_vip_0_0_pkg.sv" \

vlog -work axi_vip_v1_1_22  -sv2k12 "+incdir+../../../../../Program/Vivado/2025.2/Vivado/data/rsb/busdef" "+incdir+../../../AES-128.gen/sources_1/bd/verification_design/ipshared/ec67/hdl" "+incdir+F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l xil_defaultlib -l axi_infrastructure_v1_1_0 -l axi_vip_v1_1_22 \
"../../../AES-128.gen/sources_1/bd/verification_design/ipshared/b16a/hdl/axi_vip_v1_1_vl_rfs.sv" \

vlog -work xil_defaultlib  -sv2k12 "+incdir+../../../../../Program/Vivado/2025.2/Vivado/data/rsb/busdef" "+incdir+../../../AES-128.gen/sources_1/bd/verification_design/ipshared/ec67/hdl" "+incdir+F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l xil_defaultlib -l axi_infrastructure_v1_1_0 -l axi_vip_v1_1_22 \
"../../../AES-128.gen/sources_1/bd/verification_design/ip/verification_design_axi_vip_0_0/sim/verification_design_axi_vip_0_0.sv" \

vlog -work xil_defaultlib  -v2k5 "+incdir+../../../../../Program/Vivado/2025.2/Vivado/data/rsb/busdef" "+incdir+../../../AES-128.gen/sources_1/bd/verification_design/ipshared/ec67/hdl" "+incdir+F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l xil_defaultlib -l axi_infrastructure_v1_1_0 -l axi_vip_v1_1_22 \
"../../../AES-128.gen/sources_1/bd/verification_design/ip/verification_design_aes128_ip_0_0/sim/verification_design_aes128_ip_0_0.v" \
"../../../AES-128.gen/sources_1/bd/verification_design/sim/verification_design.v" \
"../../../AES-128.gen/sources_1/bd/verification_design/hdl/verification_design_wrapper.v" \

vlog -work xil_defaultlib  -sv2k12 "+incdir+../../../../../Program/Vivado/2025.2/Vivado/data/rsb/busdef" "+incdir+../../../AES-128.gen/sources_1/bd/verification_design/ipshared/ec67/hdl" "+incdir+F:/Program/Vivado/2025.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l xil_defaultlib -l axi_infrastructure_v1_1_0 -l axi_vip_v1_1_22 \
"../../../AES-128.srcs/sim_1/new/aes128_vip_sim.sv" \

vlog -work xil_defaultlib \
"glbl.v"

