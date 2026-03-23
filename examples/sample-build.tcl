# sample-build.tcl
# Full CLI-driven Vivado build: read sources → synthesise → implement → bitstream.
# Run via: vivado -mode batch -source sample-build.tcl

set PROJECT_NAME  "my_fpga_project"
set PART          "xc7a35tcpg236-1"
set TOP_MODULE    "top"
set SRC_DIR       "./src"
set CONSTRAINTS   "./constraints/pins.xdc"
set OUTPUT_DIR    "./output"

file mkdir $OUTPUT_DIR

puts "=== Reading sources ==="
read_verilog [glob ${SRC_DIR}/*.v]

puts "=== Reading constraints ==="
read_xdc $CONSTRAINTS

puts "=== Synthesis ==="
synth_design -top $TOP_MODULE -part $PART
write_checkpoint -force ${OUTPUT_DIR}/post_synth.dcp
report_timing_summary -file ${OUTPUT_DIR}/post_synth_timing.rpt
report_utilization    -file ${OUTPUT_DIR}/post_synth_util.rpt

puts "=== Placement ==="
opt_design
place_design
phys_opt_design
write_checkpoint -force ${OUTPUT_DIR}/post_place.dcp

puts "=== Routing ==="
route_design
write_checkpoint -force ${OUTPUT_DIR}/post_route.dcp
report_timing_summary -file ${OUTPUT_DIR}/post_route_timing.rpt
report_utilization    -file ${OUTPUT_DIR}/post_route_util.rpt
report_power          -file ${OUTPUT_DIR}/post_route_power.rpt
report_drc            -file ${OUTPUT_DIR}/post_route_drc.rpt

puts "=== Bitstream ==="
write_bitstream -force ${OUTPUT_DIR}/${PROJECT_NAME}.bit
puts "=== Done: ${OUTPUT_DIR}/${PROJECT_NAME}.bit ==="
