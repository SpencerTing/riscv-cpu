module immgen_tb;

    reg [31:0] instr;
    reg [2:0] imm_sel;
    wire [31:0] imm;

    immgen dut (.instr(instr), .imm_sel(imm_sel), .imm(imm));

    integer errors = 0;
    task check (input [31:0] test_instr, input [2:0] test_imm_sel, input [31:0] exp_imm);
        begin
            instr = test_instr;
            imm_sel = test_imm_sel;
            #1; // Wait for Combinational to Settle
            if(imm !== exp_imm) begin
                $display("FAIL: instr = %h, imm_sel = %d, exp_imm = %h -> Got %h",
                            test_instr, test_imm_sel, exp_imm, imm);
                errors = errors + 1;
            end
        end 

    endtask

    initial begin
        // imm_sel: 0 = I-type, 1 = S-type, 2 = SB-type, 3 = U-type, 4 = UJ-type

        // ---------- I-type ----------
        check(32'h00500093, 3'd0, 32'h00000005);  // addi x1, x0, 5
        check(32'hFFF00093, 3'd0, 32'hFFFFFFFF);  // addi x1, x0, -1    → sign-extended
        check(32'h7FF00093, 3'd0, 32'h000007FF);  // addi x1, x0, 2047  → largest positive
        check(32'h80000093, 3'd0, 32'hFFFFF800);  // addi x1, x0, -2048 → most negative
        check(32'h0080A103, 3'd0, 32'h00000008);  // lw x2, 8(x1)       → load offset

        // ---------- S-type (imm split: [11:5] in inst[31:25], [4:0] in inst[11:7]) ----------
        check(32'h00512423, 3'd1, 32'h00000008);  // sw x5, 8(x2)
        check(32'hFE512E23, 3'd1, 32'hFFFFFFFC);  // sw x5, -4(x2)      → negative offset
        check(32'h125121A3, 3'd1, 32'h00000123);  // sw x5, 0x123(x2)   → both halves non-zero

        // ---------- SB-type (bit 0 always 0) ----------
        check(32'h00208463, 3'd2, 32'h00000008);  // beq x1, x2, +8     → forward branch
        check(32'hFE208CE3, 3'd2, 32'hFFFFFFF8);  // beq x1, x2, -8     → backward branch (loop)
        check(32'h000000E3, 3'd2, 32'h00000800);  // beq x0, x0, +2048  → only imm[11] set (lives in inst[7])

        // ---------- U-type (low 12 bits are zero, no sign extension) ----------
        check(32'h123450B7, 3'd3, 32'h12345000);  // lui x1, 0x12345
        check(32'hFFFFF0B7, 3'd3, 32'hFFFFF000);  // lui x1, 0xFFFFF

        // ---------- UJ-type (bit 0 always 0) ----------
        check(32'h008000EF, 3'd4, 32'h00000008);  // jal x1, +8
        check(32'hFFDFF0EF, 3'd4, 32'hFFFFFFFC);  // jal x1, -4         → backward jump
        check(32'h0010006F, 3'd4, 32'h00000800);  // jal x0, +2048      → only imm[11] set (lives in inst[20])
        check(32'h0000106F, 3'd4, 32'h00001000);  // jal x0, +4096      → only imm[12] set (lives in inst[12])

        // ---------- Undefined imm_sel ----------
        check(32'hFFFFFFFF, 3'd7, 32'h00000000);  // default → 0

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);

        $finish;
    end

endmodule