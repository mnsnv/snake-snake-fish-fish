# Source this file from the Vivado Tcl Console or run in batch mode.
set snake_root [file dirname [file normalize [info script]]]
set snake_out [file join $snake_root build vivado]
set snake_xpr [file join $snake_out snake_battle.xpr]
set snake_current [current_project -quiet]

if {$snake_current ne ""} {
    set same_project [expr {
        [file normalize [get_property DIRECTORY $snake_current]] eq $snake_out &&
        [get_property NAME $snake_current] eq "snake_battle"
    }]
    if {!$same_project} {
        error "Another project is open. Close it, then source this script."
    }
} elseif {[file exists $snake_xpr]} {
    open_project $snake_xpr
} else {
    create_project snake_battle $snake_out -part xc7a100tcsg324-1
    set_property target_language Verilog [current_project]
    add_files -fileset sources_1 [lsort [glob [file join $snake_root rtl *.v]]]
    add_files -fileset constrs_1 [file join $snake_root constraints nexys_a7_100t.xdc]
    add_files -fileset sim_1 [lsort [glob [file join $snake_root tb *.sv]]]
    set_property top snake2p_top [get_filesets sources_1]
    set_property top tb_engine [get_filesets sim_1]
    set_property xsim.simulate.runtime all [get_filesets sim_1]
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1
}
puts "Snake Battle project: $snake_xpr"
