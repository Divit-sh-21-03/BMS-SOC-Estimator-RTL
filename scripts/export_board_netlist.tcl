# Export a functional simulation netlist from the routed EDGE build.
open_checkpoint [lindex $argv 0]
write_verilog -force -mode funcsim [lindex $argv 1]
close_design
