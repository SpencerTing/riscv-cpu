module decoder_tb;

    reg  [31:0] instr;
    wire        reg_write;
    wire [1:0]  alu_src_a;   // 0 = rs1, 1 = PC, 2 = zero
    wire        alu_src_b;   // 0 = rs2, 1 = imm
    wire [3:0]  alu_op;
    wire [2:0]  imm_sel;     // 0 = I, 1 = S, 2 = B, 3 = U, 4 = J
    wire        mem_write;
    wire [1:0]  result_src;  // 0 = ALU, 1 = memory, 2 = PC + 4
    wire        branch;
    wire        jump;
    wire        jalr;

    decoder dut (.instr(instr), .reg_write(reg_write), .alu_src_a(alu_src_a),
                 .alu_src_b(alu_src_b), .alu_op(alu_op), .imm_sel(imm_sel),
                 .mem_write(mem_write), .result_src(result_src),
                 .branch(branch), .jump(jump), .jalr(jalr));

    integer errors = 0;

    // Order of expected values = same order as the decoder table columns
    task check(input [31:0] i,
               input e_rw, input [1:0] e_sa, input e_sb, input [3:0] e_op,
               input [2:0] e_imm, input e_mw, input [1:0] e_rs,
               input e_br, input e_j, input e_jalr);
        begin
            instr = i;
            #1;
            if ({reg_write, alu_src_a, alu_src_b, alu_op, imm_sel, mem_write, result_src, branch, jump, jalr}
                !== {e_rw, e_sa, e_sb, e_op, e_imm, e_mw, e_rs, e_br, e_j, e_jalr}) begin
                $display("FAIL instr=%h", i);
                $display("  got: rw=%b sa=%0d sb=%b op=%b imm=%0d mw=%b rs=%0d br=%b j=%b jalr=%b",
                         reg_write, alu_src_a, alu_src_b, alu_op, imm_sel, mem_write, result_src, branch, jump, jalr);
                $display("  exp: rw=%b sa=%0d sb=%b op=%b imm=%0d mw=%b rs=%0d br=%b j=%b jalr=%b",
                         e_rw, e_sa, e_sb, e_op, e_imm, e_mw, e_rs, e_br, e_j, e_jalr);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        //            instr         rw sa sb  alu_op  imm mw rs br j jalr

        // ---------- R-type: alu_op = {instr[30], funct3} ----------
        check(32'h002081B3,  1, 0, 0, 4'b0000, 0, 0, 0, 0, 0, 0); // add  x3, x1, x2
        check(32'h402081B3,  1, 0, 0, 4'b1000, 0, 0, 0, 0, 0, 0); // sub  x3, x1, x2
        check(32'h4020D1B3,  1, 0, 0, 4'b1101, 0, 0, 0, 0, 0, 0); // sra  x3, x1, x2
        check(32'h0020B1B3,  1, 0, 0, 4'b0011, 0, 0, 0, 0, 0, 0); // sltu x3, x1, x2

        // ---------- I-type ALU: bit 30 only counts for funct3 = 101 ----------
        check(32'h00500093,  1, 0, 1, 4'b0000, 0, 0, 0, 0, 0, 0); // addi x1, x0, 5
        check(32'hFFF00093,  1, 0, 1, 4'b0000, 0, 0, 0, 0, 0, 0); // addi x1, x0, -1  ← bit30=1, must stay ADD (the trap!)
        check(32'hFFF17093,  1, 0, 1, 4'b0111, 0, 0, 0, 0, 0, 0); // andi x1, x2, -1  ← bit30=1, must stay AND
        check(32'h00415093,  1, 0, 1, 4'b0101, 0, 0, 0, 0, 0, 0); // srli x1, x2, 4
        check(32'h40415093,  1, 0, 1, 4'b1101, 0, 0, 0, 0, 0, 0); // srai x1, x2, 4   ← bit30 used

        // ---------- Load / Store ----------
        check(32'h0080A103,  1, 0, 1, 4'b0000, 0, 0, 1, 0, 0, 0); // lw x2, 8(x1)
        check(32'h00512423,  0, 0, 1, 4'b0000, 1, 1, 0, 0, 0, 0); // sw x5, 8(x2)

        // ---------- Branches: alu_op from funct3[2:1] ----------
        check(32'h00208463,  0, 0, 0, 4'b1000, 2, 0, 0, 1, 0, 0); // beq  x1, x2, +8 → SUB
        check(32'h00209463,  0, 0, 0, 4'b1000, 2, 0, 0, 1, 0, 0); // bne  x1, x2, +8 → SUB
        check(32'h0020C463,  0, 0, 0, 4'b0010, 2, 0, 0, 1, 0, 0); // blt  x1, x2, +8 → SLT
        check(32'h0020F463,  0, 0, 0, 4'b0011, 2, 0, 0, 1, 0, 0); // bgeu x1, x2, +8 → SLTU

        // ---------- Jumps ----------
        check(32'h008000EF,  1, 0, 0, 4'b0000, 4, 0, 2, 0, 1, 0); // jal  x1, +8
        check(32'h00008067,  1, 0, 1, 4'b0000, 0, 0, 2, 0, 1, 1); // jalr x0, 0(x1)  (this is "ret")

        // ---------- Upper immediates ----------
        check(32'h123450B7,  1, 2, 1, 4'b0000, 3, 0, 0, 0, 0, 0); // lui   x1, 0x12345 → a = zero
        check(32'h00001097,  1, 1, 1, 4'b0000, 3, 0, 0, 0, 0, 0); // auipc x1, 0x1     → a = PC

        // ---------- Unknown opcodes → safe defaults (nothing written) ----------
        check(32'h00000000,  0, 0, 0, 4'b0000, 0, 0, 0, 0, 0, 0); // all zeros
        check(32'hFFFFFFFF,  0, 0, 0, 4'b0000, 0, 0, 0, 0, 0, 0); // all ones

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule