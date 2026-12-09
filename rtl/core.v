`default_nettype none

module core (
    input  wire        clk,
    input  wire        reset,

    // Instruction fetch interface (to instruction memory)
    output wire [31:0] imem_addr,
    input  wire [31:0] imem_data,

    // Data bus interface (shared by data memory and I/O devices)
    output wire [31:0] bus_addr,
    output wire [31:0] bus_wdata,
    output wire        bus_we,
    input  wire [31:0] bus_rdata
);
    // Inputs from the top level (cpu.v)
    wire [31:0] instr    = imem_data;   // fetched instruction
    wire [31:0] mem_data = bus_rdata;   // data returned by a load

    // Program Counter
    reg  [31:0] pc;
    wire [31:0] pc_plus4 = pc + 4;
    wire [31:0] pc_next;

    always @(posedge clk) begin
        if (reset)
            pc <= 32'd0;
        else
            pc <= pc_next;
    end

    // Control Decoder
    wire       reg_write;
    wire [1:0] alu_src_a;   // 0 = rs1, 1 = PC, 2 = zero
    wire       alu_src_b;   // 0 = rs2, 1 = imm
    wire [3:0] alu_op;
    wire [2:0] imm_sel;     // 0 = I, 1 = S, 2 = SB, 3 = U, 4 = UJ
    wire       dmem_write;
    wire [1:0] result_src;  // 0 = ALU, 1 = memory, 2 = PC + 4
    wire       branch;
    wire       jump;
    wire       jalr;

    decoder decoder_inst (.instr(instr), .reg_write(reg_write), .alu_src_a(alu_src_a),
                          .alu_src_b(alu_src_b), .alu_op(alu_op), .imm_sel(imm_sel),
                          .dmem_write(dmem_write), .result_src(result_src),
                          .branch(branch), .jump(jump), .jalr(jalr));

    // Register File
    wire [31:0] result;
    wire [31:0] rs1_data;
    wire [31:0] rs2_data;

    // reg_we = reg_write & ~reset: block register writes while in reset
    regfile regfile_inst (.clk(clk), .reg_we(reg_write & ~reset),
                          .rs1(instr[19:15]), .rs2(instr[24:20]), .rd(instr[11:7]),
                          .rd_data(result), .rs1_data(rs1_data), .rs2_data(rs2_data));

    // Immediate Generator
    wire [31:0] imm;
    immgen immgen_inst (.instr(instr), .imm_sel(imm_sel), .imm(imm));

    // ALU
    wire [31:0] alu_a;
    wire [31:0] alu_b;
    wire [31:0] alu_result;
    wire        alu_zero;
    alu alu_inst (.a(alu_a), .b(alu_b), .alu_op(alu_op), .result(alu_result), .zero(alu_zero));

    // Muxes
    // 1) alu_src_a : 0 = rs1, 1 = PC, 2 = zero
    assign alu_a = (alu_src_a == 2'd0) ? rs1_data : ((alu_src_a == 2'd1) ? pc : 32'd0);

    // 2) alu_src_b : 0 = rs2, 1 = imm
    assign alu_b = (alu_src_b == 1'b0) ? rs2_data : imm;

    // 3) result_src : 0 = ALU, 1 = memory, 2 = PC + 4
    assign result = (result_src == 2'd0) ? alu_result :
                    ((result_src == 2'd1) ? mem_data : pc_plus4);

    // Next PC
    // The ALU is busy comparing during a branch, so the target needs its own adder.
    wire [31:0] pc_target = pc + imm;

    // Branch condition: invert the zero flag for bne / blt / bltu
    wire invert       = instr[14] ^ instr[12];   // funct3[2] ^ funct3[0]
    wire branch_taken = alu_zero ^ invert;

    assign pc_next = jalr ? {alu_result[31:1], 1'b0} :
                     ((jump || (branch && branch_taken)) ? pc_target : pc_plus4);

    // Outputs to the top level (cpu.v)
    assign imem_addr = pc;                   // address of the current instruction
    assign bus_addr  = alu_result;           // load/store address (rs1 + imm)
    assign bus_wdata = rs2_data;             // data to store (sw)
    assign bus_we    = dmem_write & ~reset;   // store requested, blocked during reset

endmodule

`default_nettype wire