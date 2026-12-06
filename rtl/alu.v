module alu (
    input [31:0] a,
    input [31:0] b,
    input [3:0] alu_op,
    output reg [31:0] result,
    output zero
);

    always @(*) begin
        case (alu_op)
            4'd0: result = a + b;
            4'd1: result = a - b;
            default: result = 32'd0;
        endcase
    end

    // The zero flag allows the CPU to reuse the ALU’s subtraction hardware to 
    // check whether two values are equal.
    assign zero = (result == 32'd0);

endmodule