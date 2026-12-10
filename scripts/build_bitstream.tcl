# vivado -mode batch -source scripts/build_bitstream.tcl
source [file join [file dirname [file normalize [info script]]] .. create_project.tcl]
foreach run {synth_1 impl_1} {
    set handle [get_runs $run]
    set stale [get_property NEEDS_REFRESH $handle]
    if {$stale eq "1" || $stale eq "true"} {reset_run $run}
    set completed [get_property STATUS $handle]
    set final_step [expr {$run eq "synth_1" ? "synth_design" : "write_bitstream"}]
    if {![string match "${final_step} Complete*" $completed]} {
        if {$run eq "synth_1"} {
            launch_runs $run -jobs 4
        } else {
            launch_runs $run -to_step write_bitstream -jobs 4
        }
        wait_on_run $run
        set completed [get_property STATUS $handle]
        if {![string match "${final_step} Complete*" $completed]} {
            error "$run stopped with status $completed. Check the Vivado run log."
        }
    }
}
open_run impl_1
report_timing_summary -file [file join $snake_out timing_summary.rpt]
set worst [get_timing_paths -quiet -max_paths 1 -delay_type max]
if {![llength $worst] || [get_property SLACK $worst] < 0} {
    error "Review the routed setup timing in timing_summary.rpt before the demo."
}
puts "Bitstream: [file join [get_property DIRECTORY [get_runs impl_1]] snake2p_top.bit]"
