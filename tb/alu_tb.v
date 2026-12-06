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
        $dumpfile("alu.vvp.vcd");
        $dumpvars(0, alu_tb);

        // ---------- ADD (0000) ----------
        check(4'b0000, 5, 3, 8, 0);                          // 5 + 3 = 8
        check(4'b0000, 32'hFFFFFFFF, 1, 32'h00000000, 1);    // 0xFFFFFFFF + 1 = 0 (wraps around)

        // ---------- SUB (1000) ----------
        check(4'b1000, 5, 3, 2, 0);                          // 5 - 3 = 2
        check(4'b1000, 3, 5, 32'hFFFFFFFE, 0);               // 3 - 5 = -2 = 0xFFFFFFFE
        check(4'b1000, 7, 7, 0, 1);                          // 7 - 7 = 0 → zero=1 (beq)

        // ---------- SLL (0001) ----------
        check(4'b0001, 1, 31, 32'h80000000, 0);              // 1 << 31 = 0x80000000
        check(4'b0001, 1, 33, 2, 0);                         // 1 << 33 → only b[4:0]=1 used → 2
        check(4'b0001, 32'h0000000F, 4, 32'h000000F0, 0);    // 0xF << 4 = 0xF0

        // ---------- SLT (0010) signed ----------
        check(4'b0010, 32'hFFFFFFFF, 1, 1, 0);               // -1 < 1 → 1
        check(4'b0010, 1, 32'hFFFFFFFF, 0, 1);               // 1 < -1 → 0
        check(4'b0010, 32'hFFFFFFFB, 32'hFFFFFFFD, 1, 0);    // -5 < -3 → 1
        check(4'b0010, 5, 5, 0, 1);                          // 5 < 5 → 0

        // ---------- SLTU (0011) unsigned ----------
        check(4'b0011, 32'hFFFFFFFF, 1, 0, 1);               // 4294967295 < 1 → 0
        check(4'b0011, 1, 32'hFFFFFFFF, 1, 0);               // 1 < 4294967295 → 1

        // ---------- XOR (0100) ----------
        check(4'b0100, 32'hF0F0F0F0, 32'h0FF00FF0, 32'hFF00FF00, 0); // F0F0F0F0 ^ 0FF00FF0 = FF00FF00
        check(4'b0100, 32'h12345678, 32'h12345678, 0, 1);              // x ^ x = 0

        // ---------- SRL (0101) logical ----------
        check(4'b0101, 32'h80000000, 4, 32'h08000000, 0);    // fills with 0s → 0x08000000
        check(4'b0101, 32'hFFFFFFFF, 31, 1, 0);              // 0xFFFFFFFF >> 31 = 1
        check(4'b0101, 32'hFFFFFFFF, 32, 32'hFFFFFFFF, 0);   // shift 32 → b[4:0]=0 → unchanged

        // ---------- SRA (1101) arithmetic ----------
        check(4'b1101, 32'h80000000, 4, 32'hF8000000, 0);    // fills with sign bit 1 → 0xF8000000
        check(4'b1101, 32'h40000000, 4, 32'h04000000, 0);    // positive: same as SRL → 0x04000000
        check(4'b1101, 32'h80000000, 31, 32'hFFFFFFFF, 0);   // -2^31 >>> 31 = -1 = 0xFFFFFFFF

        // ---------- OR (0110) ----------
        check(4'b0110, 32'hF0F0F0F0, 32'h0FF00FF0, 32'hFFF0FFF0, 0); // F0F0F0F0 | 0FF00FF0 = FFF0FFF0
        check(4'b0110, 0, 0, 0, 1);                                    // 0 | 0 = 0

        // ---------- AND (0111) ----------
        check(4'b0111, 32'hF0F0F0F0, 32'h0FF00FF0, 32'h00F000F0, 0); // F0F0F0F0 & 0FF00FF0 = 00F000F0
        check(4'b0111, 32'hAAAAAAAA, 32'h55555555, 0, 1);             // alternating bits → 0

        // ---------- Undefined op ----------
        check(4'b1111, 32'h12345678, 32'h9ABCDEF0, 0, 1);    // default → 0

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);

        $finish;
    end

endmodule