module regfile_tb;

    reg clk = 0;
    always #5 clk = ~clk;

    reg reg_write;
    reg [4:0] rs1, rs2, rd;
    reg [31:0] rd_data;
    wire [31:0] rs1_data, rs2_data;

    regfile dut (.clk(clk), .reg_we(reg_write), .rs1(rs1), .rs2(rs2), .rd(rd), 
                    .rd_data(rd_data), .rs1_data(rs1_data), .rs2_data(rs2_data));

    task write(input [4:0] waddr, input [31:0] data);
        begin
            rd = waddr;   // to-be-written register address
            rd_data = data;   // written value
            reg_write = 1;   // enable writing
            @(posedge clk);   // wait for the rising edge, which is when the write happens
            #1;               // step just past the edge
            reg_write = 0;   // disable writing again
        end
    endtask

    integer errors = 0;
    task check_read (input [4:0] raddr1, input [4:0] raddr2, input [31:0] exp_data1, input [31:0] exp_data2);
        begin
            rs1 = raddr1;
            rs2 = raddr2;
            #1;

            if(rs1_data !== exp_data1) 
                begin
                    errors = errors + 1;
                end
            $display("rs1_data = %d, exp_data1 = %d", rs1_data, exp_data1);

            if(rs2_data !== exp_data2)
                begin
                    errors = errors + 1;
                end
            $display("rs2_data = %d, exp_data2 = %d", rs2_data, exp_data2);

        end

    endtask

    initial begin
        write(0, 99);
        write(1, 10);
        check_read(0, 1, 0, 10);

        reg_write = 0; rd = 1; rd_data = 99;
        @(posedge clk); #1;
        check_read(0, 1, 0, 10);

        write(1, 95);
        write(2, 20);
        check_read(1, 2, 95, 20);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);

        $finish;
    end




endmodule