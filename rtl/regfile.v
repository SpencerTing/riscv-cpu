module regfile (
    input clk,
    input reg_we,
    input [4:0] rs1,
    input [4:0] rs2,
    input [4:0] rd,
    input [31:0] rd_data,
    output [31:0] rs1_data,
    output [31:0] rs2_data
);

    reg [31:0] regs [0:31];

    // The register file reads values continuously through combinational logic, while writing occurs only at the clock edge, 
    // preventing combinational loops and allowing the ALU result to settle before being stored.
    // The critical path (register file read → ALU → write data) must complete within one clock period to avoid setup-time violations.
    always @(posedge clk) begin
        if(reg_we && rd != 5'd0) begin
            regs[rd] <= rd_data;
        end
    end

    assign rs1_data = (rs1 == 5'd0) ? 32'd0 : regs[rs1];
    assign rs2_data = (rs2 == 5'd0) ? 32'd0 : regs[rs2];


endmodule