`ifdef USE_PIPE
  `define CORE_PATH dut.gen_pipe.core_inst
  `define PIPE_VAL  1
`else
  `define CORE_PATH dut.gen_single.core_inst
  `define PIPE_VAL  0
`endif

module cpu_tb;

    reg clk = 0; always #5 clk = ~clk;
    reg reset;
    cpu #(.PROG("tb/prog_c.hex"), .PIPE(`PIPE_VAL)) dut (.clk(clk), .reset(reset));

    always @(posedge clk) if (!reset)
        $display("pc=%h instr=%h x1=%h x2=%h", dut.imem_addr, dut.imem_data,
           `CORE_PATH.regfile_inst.regs[1], `CORE_PATH.regfile_inst.regs[2]);

    integer errors = 0;
    task check_reg(input [4:0] r, input [31:0] exp);
        begin
            if (`CORE_PATH.regfile_inst.regs[r] !== exp) begin
                $display("FAIL: x%0d = %h, expected %h", r, `CORE_PATH.regfile_inst.regs[r], exp);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        reset = 1;
        repeat (2) @(posedge clk);
        reset = 0;
        repeat (30) @(posedge clk);
        #1;

        check_reg(1, 32'h0000000F);   // sum = 5+4+3+2+1 = 15  → loop ran 5 times
        check_reg(2, 32'h00000000);   // i counted down to 0   → bne fell through
        check_reg(3, 32'h00000018);   // jal  saved PC+4 = 0x18
        check_reg(4, 32'hxxxxxxxx);   // never written         → jal skipped 0x18
        check_reg(5, 32'h00000020);   // jalr saved PC+4 = 0x20
        check_reg(6, 32'hxxxxxxxx);   // never written         → jalr skipped 0x20
        check_reg(7, 32'h00000001);   // landed at 0x24
        if (dut.imem_addr !== 32'h00000028)  // should be spinning on the halt
            begin $display("FAIL: pc = %h, expected 00000028 (halt)", dut.imem_addr); errors = errors + 1; end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        
        $finish;
    end

endmodule