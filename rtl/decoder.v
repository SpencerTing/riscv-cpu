module decoder (
    input [31:0] instr,
    output reg reg_write,
    output reg [1:0] alu_src_a,   // 0 = rs1, 1 = PC, 2 = zero
    output reg alu_src_b,         // 0 = rs2, 1 = imm
    output reg [3:0] alu_op,
    output reg [2:0] imm_sel,     // 0 = I, 1 = S, 2 = B, 3 = U, 4 = J
    output reg mem_write,
    output reg [1:0] result_src,  // 0 = ALU, 1 = memory, 2 = PC + 4
    output reg branch,
    output reg jump,
    output reg jalr
);

    wire [6:0] opcode  = instr[6:0];
    wire [2:0] funct3  = instr[14:12];
    wire       instr30 = instr[30];

    localparam OP_R      = 7'b0110011;
    localparam OP_I      = 7'b0010011;
    localparam OP_LOAD   = 7'b0000011;
    localparam OP_STORE  = 7'b0100011;
    localparam OP_BRANCH = 7'b1100011;
    localparam OP_JAL    = 7'b1101111;
    localparam OP_JALR   = 7'b1100111;
    localparam OP_LUI    = 7'b0110111;
    localparam OP_AUIPC  = 7'b0010111;

    always @(*) begin
        // Safe defaults: an unknown instruction writes nothing and doesn't jump
        reg_write = 1'b0; alu_src_a = 2'd0; alu_src_b = 1'b0; alu_op = 4'd0; imm_sel = 3'd0;
        mem_write = 1'b0; result_src = 2'd0; branch = 1'b0; jump = 1'b0; jalr = 1'b0;

        case (opcode)
            OP_R: begin
                reg_write = 1'b1;                 // rd = rs1 OP rs2
                alu_op    = {instr30, funct3};    // encoding taken straight from the instruction
            end

            OP_I: begin
                reg_write = 1'b1;                 // rd = rs1 OP imm
                alu_src_b = 1'b1;                 // b = immediate
                imm_sel   = 3'd0;                 // I-type
                alu_op    = {(funct3 == 3'b101) ? instr30 : 1'b0, funct3}; // bit 30 only for srli/srai
            end

            OP_LOAD: begin
                reg_write  = 1'b1;                // rd = memory[rs1 + imm]
                alu_src_b  = 1'b1;                // b = offset
                alu_op     = 4'b0000;             // ADD → address
                imm_sel    = 3'd0;                // I-type          // FIXED width
                result_src = 2'd1;                // write back memory data  // FIXED width
            end

            OP_STORE: begin
                alu_src_b = 1'b1;                 // b = offset
                alu_op    = 4'b0000;              // ADD → address
                imm_sel   = 3'd1;                 // S-type
                mem_write = 1'b1;                 // memory[rs1 + imm] = rs2
            end

            OP_BRANCH: begin
                alu_op  = (funct3[2:1] == 2'b00) ? 4'b1000 :   // beq/bne   → SUB
                          (funct3[2:1] == 2'b10) ? 4'b0010 :   // blt/bge   → SLT
                                                   4'b0011;    // bltu/bgeu → SLTU
                imm_sel = 3'd2;                   // B-type
                branch  = 1'b1;                   // jump only if condition holds  // FIXED: removed jump = 1
            end

            OP_JAL: begin
                reg_write  = 1'b1;                // rd = PC + 4 (return address)
                imm_sel    = 3'd4;                // J-type
                result_src = 2'd2;                // write back PC + 4
                jump       = 1'b1;                // next PC = PC + imm (separate adder, ALU unused)
            end

            OP_JALR: begin
                reg_write  = 1'b1;                // rd = PC + 4 (return address)
                alu_src_b  = 1'b1;                // b = offset
                alu_op     = 4'b0000;             // ADD → target = rs1 + imm
                imm_sel    = 3'd0;                // I-type
                result_src = 2'd2;                // write back PC + 4
                jump       = 1'b1;
                jalr       = 1'b1;                // next PC = ALU result, not PC + imm
            end

            OP_LUI: begin
                reg_write = 1'b1;                 // rd = imm
                alu_src_a = 2'd2;                 // a = 0
                alu_src_b = 1'b1;                 // b = imm
                alu_op    = 4'b0000;              // 0 + imm
                imm_sel   = 3'd3;                 // U-type
            end

            OP_AUIPC: begin
                reg_write = 1'b1;                 // rd = PC + imm
                alu_src_a = 2'd1;                 // a = PC
                alu_src_b = 1'b1;                 // b = imm
                alu_op    = 4'b0000;              // PC + imm
                imm_sel   = 3'd3;                 // U-type
            end

            default: ;                            // unknown opcode → keep safe defaults
        endcase
    end

endmodule