set top_dir [pwd]
set proj_name main
set part_name xc7a35ticpg236-1L
set src_files [list $top_dir/config.vh $top_dir/proc.v $top_dir/cfu.v $top_dir/main.v $top_dir/mpu.v]
set nproc [exec nproc]

set file [open "$top_dir/config.vh"]
if {[regexp {`define\s+CLK_FREQ_MHZ\s+(\d+)} [read $file] -> freq]} {
    puts "Found frequency: $freq MHz"
} else {
    puts "CLK_FREQ_MHZ not found in config.vh"
    close $file
    exit 1
}
close $file

create_project -force $proj_name $top_dir/vivado -part $part_name

add_files -force -scan_for_includes $src_files
add_files -fileset constrs_1 $top_dir/main.xdc

check_syntax -fileset sources_1
if {[regexp {CRITICAL WARNING:} [check_syntax -return_string -fileset sources_1]]} {
    puts "Syntax check failed. Exiting..."
    exit 1
}

close_project
