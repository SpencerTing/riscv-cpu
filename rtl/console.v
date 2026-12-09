module console (
    input clk,
    input console_we,
    input [31:0] addr,
    input [31:0] console_data
);
    always @(posedge clk)
    begin
        if(console_we)
        begin
            if (addr[3:0] == 4'h0) $write("%c", console_data[7:0]); 
            else if (addr[3:0] == 4'h4) $finish;
        end
    end

endmodule

// N.T. 
// Partial address decoding: only addr[3:0] is checked, so multiple addresses may map to the same operation.
// Simulation-only console: $write emulates UART output, while $finish terminates the simulation.