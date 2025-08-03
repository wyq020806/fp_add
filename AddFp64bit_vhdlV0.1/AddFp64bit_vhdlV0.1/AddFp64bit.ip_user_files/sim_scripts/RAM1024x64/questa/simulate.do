onbreak {quit -f}
onerror {quit -f}

vsim -lib xil_defaultlib RAM1024x64_opt

do {wave.do}

view wave
view structure
view signals

do {RAM1024x64.udo}

run -all

quit -force
