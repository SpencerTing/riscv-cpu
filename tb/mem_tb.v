module mem_tb;

    reg [31:0] instr_addr;
    wire [31:0] instr;

    reg clk = 0; always #5 clk = ~clk;
    reg dmem_write;
    reg [31:0] data_addr;
    reg [31:0] write_data;
    wire [31:0] read_data;

    imem imem_dut (.instr_addr(instr_addr), .instr(instr));
    dmem dmem_dut (.clk(clk), .dmem_we(dmem_write), .data_addr(data_addr), .write_data(write_data), .read_data(read_data));

    task write (input [31:0] write_addr, input [31:0] test_write_data);
        begin
            dmem_write = 1; data_addr = write_addr; write_data = test_write_data;
            @(posedge clk); // Wait for the Next Clock Edge for the Writing to Happen
            #1; // Delay for Writing to Settle Before Setting dmem_write back to 0
            dmem_write = 0;
        end
    endtask

    integer instr_errors = 0;
    task check_instr (input [31:0] test_instr_addr,  input [31:0] exp_instr);
        begin
            instr_addr = test_instr_addr;
            #1; // Delay for Combinational to Settle Down

            if(instr !== exp_instr) begin
                $display("FAIL instr: addr=%h -> got %h, expected %h", instr_addr, instr, exp_instr);
                instr_errors = instr_errors + 1;
            end
        end
    endtask


    integer data_errors = 0;
    task check_data(input [31:0] test_read_addr, input [31:0] exp_data);
        begin
            
            data_addr = test_read_addr;
            #1; // Delay for Combinational to Settle Down

            if(read_data !== exp_data) begin
                $display("FAIL data:  addr=%h -> got %h, expected %h", data_addr, read_data, exp_data);
                data_errors = data_errors + 1;
            end
        end
    endtask

    initial begin

        check_instr(0, 32'h002081B3); // addr is a Byte Address, so 0x000 refers to Byte 0 which belongs to Word 0
        check_instr(4, 32'h00500093); // 0x004 refers to Byte 4 which belongs to Word 1
        check_instr(8, 32'h0080A103); // 0x008 refers to Byte 8 which belongs to Word 2

        write(0, 32'h12345678);
        write(24, 32'h99999999);
        write(112, 32'h87654321);
        check_data(0, 32'h12345678);
        check_data(24, 32'h99999999);
        check_data(112, 32'h87654321);

        if (instr_errors == 0) $display("ALL INSTRUCTION MEMORY TESTS PASSED");
        else             $display("%0d INSTRUCTION MEMORY TEST(S) FAILED", instr_errors);

        if (data_errors == 0) $display("ALL DATA MEMORY TESTS PASSED");
        else             $display("%0d DATA MEMORY TEST(S) FAILED", data_errors);
        $finish;
    end

    


endmodule