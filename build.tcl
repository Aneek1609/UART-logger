## ============================================================
## Vivado TCL Build Script
## Run: vivado -mode batch -source build.tcl
## Or:  source build.tcl  (in Vivado Tcl console)
## ============================================================

## Project settings
set project_name "uart_secure_logger"
set project_dir  "./vivado_project"
set part_name    "xc7a35tcpg236-1"

## Create project
create_project $project_name $project_dir -part $part_name -force
set_property target_language Verilog [current_project]
set_property simulator_language Mixed [current_project]

## Source files directory (adjust path as needed)
set src_dir "[file dirname [info script]]"

## Add design sources
add_files -norecurse [list \
    "$src_dir/uart_rx.v"     \
    "$src_dir/password_fsm.v"\
    "$src_dir/data_logger.v" \
    "$src_dir/vga_display.v" \
    "$src_dir/seven_seg_ctrl.v" \
    "$src_dir/led_debounce.v"\
    "$src_dir/top.v"         \
]

## Add constraints
add_files -fileset constrs_1 -norecurse "$src_dir/basys3.xdc"

## Add simulation sources
add_files -fileset sim_1 -norecurse "$src_dir/tb_top.v"
set_property top tb_top [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]

## Set top module
set_property top top [current_fileset]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

## Run simulation (behavioral)
puts "=== Running Behavioral Simulation ==="
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim

## Synthesis
puts "=== Running Synthesis ==="
launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
    error "Synthesis FAILED"
}
puts "Synthesis completed successfully."

## Implementation
puts "=== Running Implementation ==="
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    error "Implementation FAILED"
}
puts "Implementation completed successfully."

## Report timing summary
open_run impl_1
report_timing_summary -file "$project_dir/timing_summary.rpt"
report_utilization   -file "$project_dir/utilization.rpt"
report_power         -file "$project_dir/power.rpt"

puts ""
puts "============================================"
puts " BUILD COMPLETE"
puts " Bitstream: $project_dir/${project_name}.runs/impl_1/top.bit"
puts "============================================"
