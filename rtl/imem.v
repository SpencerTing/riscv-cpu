module imem #(parameter DEPTH = 1024, parameter INIT_FILE = "tb/test.hex") (
    input [31:0] instr_addr, // 32-bit Address Port, In Actual 12-bit addr[11:0] Holds the Address
    output [31:0] instr // 32-bit instruction
);

    reg [31:0] instr_mem [0:DEPTH - 1]; // Instruction Memory

    initial $readmemh(INIT_FILE, instr_mem); // Store the Hexadecimal Instructions written in the File into the Instruction Memory Array

    assign instr = instr_mem[instr_addr[11:2]];

endmodule