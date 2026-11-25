# Source in the GUI Tcl console, or run in batch with optional project path and testbench.
set root [file normalize [file join [file dirname [info script]] ..]]
set destination [file join $root build gui]
set sim_top tb_estimator
set smoke 0
if {[info exists argc] && $argc > 0} { set destination [file normalize [lindex $argv 0]] }
if {[info exists argc] && $argc > 1} { set sim_top [lindex $argv 1] }
if {[info exists argc] && $argc > 2} { set smoke [lindex $argv 2] }
if {$sim_top ni {tb_estimator tb_mlp tb_edge_demo}} { error "Unknown simulation top $sim_top" }
create_project bms_edge $destination -part xc7s15ftgb196-1
set rtl [file join $root rtl]
set sources [glob -directory $rtl *.v *.vh]
add_files -fileset sources_1 -norecurse $sources
set_property include_dirs [list $rtl] [get_filesets sources_1]
set_property top edge_bms_demo [get_filesets sources_1]
add_files -fileset constrs_1 -norecurse [file join $root constraints edge_spartan7.xdc]
add_files -fileset sim_1 -norecurse [glob -directory [file join $root tb] *.sv]
set_property include_dirs [list $rtl] [get_filesets sim_1]
set_property top $sim_top [get_filesets sim_1]
set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
set sim_data [file join $destination bms_edge.sim sim_1 behav xsim data]
file mkdir $sim_data
foreach fixture [glob -directory [file join $root data] *.mem] {
    file copy -force $fixture $sim_data
}
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "BMS_GUI_PROJECT [file join $destination bms_edge.xpr]"
if {$smoke} {
    launch_simulation
    run all
    close_sim
}
