module dmem #(parameter DEPTH = 1024)(
    input clk,
    input mem_write,
    input [31:0] data_addr,
    input [31:0] write_data,
    output [31:0] read_data
);
    reg [31:0] data_mem [0:DEPTH - 1];

    // Read Data
    assign read_data = data_mem[data_addr[11:2]];

    // Write Data, On the Clock Edge and when mem_write = 1
    always @(posedge clk) begin
        if(mem_write)
            data_mem[data_addr[11:2]] <= write_data;
    end


endmodule