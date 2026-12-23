`default_nettype none

module cpu #(parameter PROG = "tb/prog_a.hex", parameter PIPE = 0) (
    input wire clk,
    input wire reset
);

    // Instruction fetch: core <-> imem
    wire [31:0] imem_addr, imem_data;

    // Data bus: core <-> dmem / console
    wire [31:0] bus_addr, bus_wdata, bus_rdata;
    wire        bus_we;

    generate
        if (PIPE) begin: gen_pipe
            core_pipe core_inst (.clk(clk), .reset(reset),
                    .imem_addr(imem_addr), .imem_data(imem_data),                      // instruction fetch
                    .bus_addr(bus_addr), .bus_wdata(bus_wdata), .bus_we(bus_we),       // data write
                    .bus_rdata(bus_rdata));                                            // data read
        end else begin: gen_single
            core core_inst (.clk(clk), .reset(reset),
                    .imem_addr(imem_addr), .imem_data(imem_data),                      // instruction fetch
                    .bus_addr(bus_addr), .bus_wdata(bus_wdata), .bus_we(bus_we),       // data write
                    .bus_rdata(bus_rdata));                                            // data read
        end                                    
    endgenerate
    

    // Instruction Memory
    imem #(.INIT_FILE(PROG)) imem_inst (.instr_addr(imem_addr), .instr(imem_data));

    // Address decode: which device does this bus address belong to?
    //   0x0000_0000 - 0x0000_0FFF : data memory
    //   0x1000_0000               : console (print character)
    //   0x1000_0004               : exit simulation
    wire is_io = (bus_addr[31:28] == 4'h1);

    // Data Memory
    dmem dmem_inst (.clk(clk), .dmem_we(bus_we & ~is_io), .data_addr(bus_addr),
                    .write_data(bus_wdata), .read_data(bus_rdata));

    // Console (simulation-only I/O device)
    console console_inst (.clk(clk), .console_we(bus_we & is_io),
                          .addr(bus_addr), .console_data(bus_wdata));

endmodule

`default_nettype wire