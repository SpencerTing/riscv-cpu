module alu (
    input [31:0] a,
    input [31:0] b,
    input [3:0] alu_op,
    output reg [31:0] result,
    output zero
);

    always @(*) begin
        case (alu_op)
            4'b0000: result = a + b; // ADD - Addition
            4'b1000: result = a - b; // SUB - Subtraction
            4'b0001: result = a << b[4:0]; // SLL - Shift Left Logical
            4'b0010: result = $signed(a) < $signed(b) ? 1 : 0; // SLT - Signed Comparison
            4'b0011: result = a < b ? 1 : 0; // SLTU - Unsigned Comparison
            4'b0100: result = a ^ b; // XOR - Exclusive-OR
            4'b0101: result = a >> b[4:0]; // SRL - Shift Right Logical
            4'b1101: result = $signed(a) >>> b[4:0]; // SRA - Shift Right Arithmetic
            4'b0110: result = a | b; // OR
            4'b0111: result = a & b; // AND
            default: result = 32'd0;
        endcase
    end

    // The zero flag allows the CPU to reuse the ALU’s subtraction hardware to 
    // check whether two values are equal.
    assign zero = (result == 32'd0);

endmodule