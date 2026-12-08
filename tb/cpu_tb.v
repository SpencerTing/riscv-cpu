module cpu_tb;

    reg clk = 0; always #5 clk = ~clk;
    reg reset;
    cpu dut (.clk(clk), .reset(reset));

    always @(posedge clk) if (!reset)
        $display("pc=%h instr=%h x1=%h x2=%h x3=%h", dut.pc, dut.instr,
           dut.regfile_inst.regs[1], dut.regfile_inst.regs[2], dut.regfile_inst.regs[3], dut.regfile_inst.regs[4]);

    initial begin
        reset = 1;
        repeat (2) @(posedge clk);
        reset = 0;
        repeat (5) @(posedge clk);
        #1;
        reset = 1;

        $display("x0 = %d, x1 = %h, x2 = %h, x3 = %h, x4 = %h", 
            dut.regfile_inst.regs[0], dut.regfile_inst.regs[1], 
            dut.regfile_inst.regs[2], dut.regfile_inst.regs[3], dut.regfile_inst.regs[4]);
        
        $finish;
    end

endmodule