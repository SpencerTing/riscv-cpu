module alu_tb;

    reg [31:0] a;
    reg [31:0] b;
    reg [3:0] alu_op;
    wire [31:0] result;
    wire zero;

    alu dut (.a(a), .b(b), .alu_op(alu_op), .result(result), .zero(zero));

    integer errors = 0;
    task check(input [3:0] op, input [31:0] x, input [31:0] y, 
                input [31:0] exp_res, input exp_zero);
        begin
            alu_op = op; a = x; b = y;
            #1; // let the combinational logic settle
            if (result !== exp_res || zero !== exp_zero) begin
                $display("FAIL: op=%0d a=%h b=%h -> got %h (zero=%b), expected %h (zero=%b)",
                            op, x, y, result, zero, exp_res, exp_zero);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        check(0, 5, 3, 8, 0);              // 5 + 3
        check(1, 5, 3, 2, 0);              // 5 - 3
        check(1, 3, 5, 32'hFFFFFFFE, 0);   // 3 - 5 → work out the 32-bit hex value
        check(0, 32'hFFFFFFFF, 1, 0, 1); // overflow wraps to 0xFFFFFFFF + 1 = 0x00000000
        check(1, 7, 7, 0, 1);            // equal → this is what beq relies on
        
        if(errors == 0) $display("ALL TESTS PASSED");
        else $display("errors = %d", errors);

        $finish;
    end

endmodule