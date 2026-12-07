module immgen (
    input [31:0] instr, // 32-bit Instruction
    input [2:0] imm_sel, //Immediate Type to Decode - R, I, S, SB, U, UJ
    output reg [31:0] imm // Rebuilt Immediate
);

    // imm_sel: 0 = I-type, 1 = S-type, 2 = B-type, 3 = U-type, 4 = J-type
    always @(*)
        begin
            case (imm_sel) 
                3'd0: imm = { {21{instr[31]}}, instr[30:25], instr[24:21], instr[20] };
                3'd1: imm = { {21{instr[31]}}, instr[30:25], instr[11:8], instr[7] };
                3'd2: imm = { {20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0 };
                3'd3: imm = { instr[31], instr[30:20], instr[19:12], 12'd0 };
                3'd4: imm = { {12{instr[31]}}, instr[19:12], instr[20], instr[30:25], instr[24:21], 1'b0};
                default: imm = 32'd0;
            endcase
        end


endmodule