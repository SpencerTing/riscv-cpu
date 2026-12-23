`default_nettype none

module core_pipe (
    input  wire        clk,
    input  wire        reset,

    // Instruction fetch interface (to instruction memory)
    output wire [31:0] imem_addr,
    input  wire [31:0] imem_data,

    // Data bus interface (shared by data memory and I/O devices)
    output wire [31:0] bus_addr,
    output wire [31:0] bus_wdata,
    output wire        bus_we,
    input  wire [31:0] bus_rdata
);
    assign imem_addr = 32'd0;

    assign bus_addr = 32'd0;
    assign bus_wdata = 32'd0;
    assign bus_we = 1'd0;

    // Register File
    wire [31:0] rs1_data;
    wire [31:0] rs2_data;

    regfile regfile_inst (.clk(clk), .reg_we(1'b0),
                          .rs1(5'd0), .rs2(5'd0), .rd(5'd0),
                          .rd_data(32'd0), .rs1_data(rs1_data), .rs2_data(rs2_data));


endmodule

`default_nettype wire