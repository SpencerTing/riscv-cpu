# Static timing analysis of the synthesized RISC-V core (SkyWater 130nm)
# Run from the repo root:  sta -exit sta/sta.tcl
#
# Tcl basics used here:
#   command arg arg ...   one command per line, arguments separated by spaces
#   [command ...]         run the inner command first and use its result as an argument
#   set name value        store a value in a variable; read it back with $name
#   # text                a comment

# ---------- 1. Load the cell library and the netlist ----------

# The Sky130 cell library: what each cell does, and how slow it is
read_liberty synth/sky130_fd_sc_hd__tt_025C_1v80.lib

# The gate-level netlist written by Yosys (synth/synth_sky130.ys)
read_verilog synth/core_netlist_timing.v

# Connect every cell in the netlist to its library description, with core as the top module
link_design core

# ---------- 2. Constraints: tell STA how the design is used ----------

# The clock: 20 ns period = 50 MHz
set period 20
create_clock -name clk -period $period [get_ports clk]

# Every input except the clock itself arrives 0 ns after the clock edge.
# This assumes the memories outside the core respond instantly (optimistic, for a first run).
set data_inputs [delete_from_list [all_inputs] [get_ports clk]]
set_input_delay 0 -clock clk $data_inputs

# Every output must be ready 0 ns before the next clock edge,
# i.e. the outside world needs no extra time after the core's outputs settle.
set_output_delay 0 -clock clk [all_outputs]

# ---------- 3. Reports ----------

# The single worst (slowest) path, gate by gate
report_checks -path_delay max

# Worst negative slack: 0 if every path meets timing, negative if any path is too slow
report_wns

# The shortest clock period the design could run at, and the matching frequency
report_clock_min_period