module hello_tb;
    reg clk = 0; always #5 clk = ~clk;
    reg reset;

    cpu #(.PROG("tb/prog_hello.hex")) dut (.clk(clk), .reset(reset));

    initial begin
        reset = 1;
        repeat (2) @(posedge clk);
        reset = 0;

        repeat (100) @(posedge clk);       // safety timeout
        $display("\nTIMEOUT: program never reached the exit address");
        $finish;
    end
endmodule