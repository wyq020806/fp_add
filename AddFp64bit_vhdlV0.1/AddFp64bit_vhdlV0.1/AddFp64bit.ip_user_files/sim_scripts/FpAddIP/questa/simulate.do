onbreak {quit -f}
onerror {quit -f}

vsim -lib xil_defaultlib FpAddIP_opt

do {wave.do}

view wave
view structure
view signals

do {FpAddIP.udo}

run -all

quit -force
