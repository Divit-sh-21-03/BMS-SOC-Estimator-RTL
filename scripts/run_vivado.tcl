# Run through Vivado batch. See README.md for matching Windows commands.
proc timing_slack {kind} {
    set paths [get_timing_paths -quiet -$kind -max_paths 1]
    if {[llength $paths] == 0} { error "No constrained $kind path" }
    return [get_property SLACK [lindex $paths 0]]
}

proc run_flow {argv} {
    if {[llength $argv] < 4 || [llength $argv] > 7} {
        error "Usage: run_vivado.tcl part clock_ns parallel|serial|board output_dir ?synth|route|bit? ?timing_directive? ?internal|io_model?"
    }
    lassign $argv part period architecture output stage directive scope
    if {$stage eq ""} {set stage route}
    if {$directive eq ""} {set directive Default}
    if {$scope eq ""} {set scope internal}
    if {$architecture ni {parallel serial board} || $stage ni {synth route bit}
        || $scope ni {internal io_model}} {
        error "Invalid architecture, stage, or timing scope"
    }
    if {![string is double -strict $period] || $period <= 2} { error "Invalid clock period" }
    if {$architecture eq "board" && ($part ne "xc7s15ftgb196-1" || $period != 20)} {
        error "EDGE demo requires xc7s15ftgb196-1 and the board oscillator period of 20 ns"
    }
    if {$stage eq "bit" && $architecture ne "board"} {
        error "Bitstream requires the board wrapper and its validated pin constraints"
    }
    if {[llength [get_parts -quiet $part]] != 1} { error "Part $part unavailable" }
    set output [file normalize $output]
    file mkdir $output
    set root [file normalize [file join [file dirname [info script]] ..]]
    set rtl [file join $root rtl]
    set_param general.maxThreads 4
    set_part $part
    foreach source {mlp_core.v coulomb_counter.v bms_estimator.v edge_bms_demo.v} {
        read_verilog [file join $rtl $source]
    }
    if {$architecture eq "board"} {
        set top edge_bms_demo
        read_xdc [file join $root constraints edge_spartan7.xdc]
        synth_design -top $top -part $part -include_dirs $rtl
    } else {
        set top bms_estimator
        set serial [expr {$architecture eq "serial"}]
        if {$scope eq "internal"} {
            set template_name core_internal.xdc.in
        } else {
            set template_name core_clock.xdc.in
        }
        set template [open [file join $root constraints $template_name] r]
        set xdc_data [string map [list BMS_CLOCK_NS $period] [read $template]]
        close $template
        # Model the upstream global clock buffer at the site used by the routed EDGE wrapper.
        if {$scope eq "internal" && $part eq "xc7s15ftgb196-1"} {
            append xdc_data {set_property HD.CLK_SRC BUFGCTRL_X0Y0 [get_ports clk]} "\n"
        }
        set xdc [file join $output core_clock.xdc]
        set handle [open $xdc w]
        puts -nonewline $handle $xdc_data
        close $handle
        read_xdc $xdc
        synth_design -top $top -part $part -mode out_of_context -include_dirs $rtl -generic SERIAL=$serial
    }
    write_checkpoint -force [file join $output synth.dcp]
    report_utilization -file [file join $output synth_utilization.rpt]
    report_utilization -hierarchical -file [file join $output synth_hierarchy.rpt]
    report_timing_summary -report_unconstrained -file [file join $output synth_timing.rpt]
    if {$stage eq "synth"} {return}
    opt_design
    place_design -directive $directive
    report_utilization -file [file join $output place_utilization.rpt]
    report_timing_summary -file [file join $output place_timing.rpt]
    if {[timing_slack setup] < 0} { phys_opt_design }
    route_design -directive $directive
    report_timing_summary -report_unconstrained -file [file join $output route_timing.rpt]
    report_timing -delay_type min_max -max_paths 10 -file [file join $output route_paths.rpt]
    report_utilization -file [file join $output route_utilization.rpt]
    report_utilization -hierarchical -file [file join $output route_hierarchy.rpt]
    report_route_status -file [file join $output route_status.rpt]
    report_drc -file [file join $output route_drc.rpt]
    write_checkpoint -force [file join $output route.dcp]
    set setup [timing_slack setup]
    set hold [timing_slack hold]
    puts "BMS_RESULT part=$part clock_ns=$period top=$top architecture=$architecture setup_wns_ns=$setup hold_whs_ns=$hold"
    if {$stage eq "bit"} {
        if {$setup < 0 || $hold < 0} { error "Timing violations prevent bitstream generation" }
        set errors [get_drc_violations -quiet -filter {SEVERITY == Error}]
        if {[llength $errors]} { error "DRC errors prevent bitstream generation: $errors" }
        write_bitstream -force [file join $output edge_bms_demo.bit]
    }
}
if {[catch {run_flow $argv} reason details]} {
    puts stderr [dict get $details -errorinfo]
    exit 1
}
exit 0
