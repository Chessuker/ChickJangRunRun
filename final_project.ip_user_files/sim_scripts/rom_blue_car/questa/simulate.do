onbreak {quit -f}
onerror {quit -f}

vsim -t 1ps -lib xil_defaultlib rom_blue_car_opt

do {wave.do}

view wave
view structure
view signals

do {rom_blue_car.udo}

run -all

quit -force
