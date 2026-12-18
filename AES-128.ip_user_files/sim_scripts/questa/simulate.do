onbreak {quit -f}
onerror {quit -f}

vsim  -lib xil_defaultlib aes128_vip_sim_opt

set NumericStdNoWarnings 1
set StdArithNoWarnings 1

do {wave.do}

view wave
view structure
view signals

do {aes128_vip_sim.udo}

run 1000ns

quit -force
