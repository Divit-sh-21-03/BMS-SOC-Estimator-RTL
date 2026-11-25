# EDGE Spartan-7 XC7S15-1FTGB196C vendor master XDC subset.
# https://allaboutfpga.com/edge-spartan-7-fpga-kit-xdc-pin-details/
set_property -dict {PACKAGE_PIN H11 IOSTANDARD LVCMOS33} [get_ports clk]
create_clock -name sys_clk -period 20.000 [get_ports clk]
set_property -dict {PACKAGE_PIN J13 IOSTANDARD LVCMOS33 PULLDOWN TRUE} [get_ports reset_button]
set_property -dict {PACKAGE_PIN K12 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN M12 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN M14 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN P13 IOSTANDARD LVCMOS33} [get_ports {led[3]}]
# Button enters the two-flop synchronizer. LEDs are visual indicators with no external clock.
set_false_path -from [get_ports reset_button]
set_false_path -to [get_ports {led[*]}]
