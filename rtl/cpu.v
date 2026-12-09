`default_nettype none

module cpu #(parameter PROG = "tb/prog_a.hex") (
    input wire clk,
    input wire reset
);
    // Block 1: PC
    reg [31:0] pc;
    wire [31:0] pc_plus4 = pc + 4;
    wire [31:0] pc_next;

    always @(posedge clk) begin
        if(reset)
            pc <= 32'd0;
        else pc <= pc_next;
    end

    // Block 2: Instruction Memory
    wire [31:0] instr;
    imem #(.INIT_FILE(PROG)) imem_inst (.instr_addr(pc), .instr(instr));

    // Block 3: Control Decoder
    wire reg_write;
    wire [1:0] alu_src_a; // 0 = rs1, 1 = PC, 2 = zero
    wire alu_src_b; // 0 = rs2, 1 = imm
    wire [3:0] alu_op;
    wire [2:0] imm_sel; // 0 = I, 1 = S, 2 = SB, 3 = U, 4 = UJ
    wire mem_write;
    wire [1:0] result_src; // 0 = ALU, 1 = memory, 2 = PC + 4
    wire branch;
    wire jump;
    wire jalr;

    decoder decoder_inst (.instr(instr), .reg_write(reg_write), .alu_src_a(alu_src_a),
                 .alu_src_b(alu_src_b), .alu_op(alu_op), .imm_sel(imm_sel),
                 .mem_write(mem_write), .result_src(result_src),
                 .branch(branch), .jump(jump), .jalr(jalr));
    
    wire [31:0] result;
    wire [31:0] rs1_data;
    wire [31:0] rs2_data;
    regfile regfile_inst (.clk(clk), .reg_we(reg_write & ~reset), .rs1(instr[19:15]), .rs2(instr[24:20]), 
                .rd(instr[11:7]), .rd_data(result), .rs1_data(rs1_data), .rs2_data(rs2_data));
    // N.T reg_we = reg_write & ~reset to avoid CPU from repeatedly executing the first instruction (stored on pc = 0) when the cpu is in reset

    wire [31:0] imm;
    immgen immgen_inst (.instr(instr), .imm_sel(imm_sel), .imm(imm));

    wire [31:0] alu_a;
    wire [31:0] alu_b;
    wire [31:0] alu_result;
    wire alu_zero;
    alu alu_inst (.a(alu_a), .b(alu_b), .alu_op(alu_op), .result(alu_result), .zero(alu_zero));

    // Data Memory & Memory Mapped I/O
    wire [31:0] mem_data;
    wire is_io = (alu_result[31:28] == 4'h1);
    dmem dmem_inst (.clk(clk), .mem_we(mem_write & ~is_io & ~reset), .data_addr(alu_result), .write_data(rs2_data), .read_data(mem_data));

    console console_inst (.clk(clk), .console_we(mem_write & is_io & ~reset), .addr(alu_result), .console_data(rs2_data));

    // Muxes
    // 1) alu_src_a : 0 = rs1, 1 = PC, 2 = zero
    assign alu_a = (alu_src_a == 2'd0) ? rs1_data : ( (alu_src_a == 2'd1) ? pc : 32'd0);

    // 2) alu_src_b : 0 = rs2, 1 = imm
    assign alu_b = (alu_src_b == 1'd0) ? rs2_data : imm;

    // 3) result_src : 0 = ALU, 1 = memory, 2 = PC + 4
    assign result = (result_src == 2'd0) ? alu_result : ((result_src == 2'd1) ? mem_data : pc_plus4);

    // ALU is occupied during a branch, hence the target needs its own adder.
    wire [31:0] pc_target = pc + imm; 

    wire invert = instr[14] ^ instr[12];
    wire branch_taken = alu_zero ^ invert;

    assign pc_next = (jalr) ? {alu_result[31:1], 1'b0} : 
                     ( (jump || (branch && branch_taken)) ? pc_target : pc_plus4); 



endmodule

`default_nettype wire