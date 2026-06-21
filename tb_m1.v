`timescale 1ns / 1ps
`include "m1.v"

module tb_m1;

    // 1. 全局信号
    reg clk;
    reg rst_n;
    wire rst = ~rst_n; // 提供高电平复位给 my_reg 和 my_mem

    // 初始化时钟
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk; // 10ns 周期
    end

    // 2. 测试部件连线声明
    // PC & Adder
    reg  [31:0] next_pc;
    wire [31:0] pc;
    wire [31:0] pc_plus_4;
    
    // MUX
    reg  mux_sel;
    reg  [31:0] mux_in0, mux_in1;
    wire [31:0] mux_out;

    // Register File
    reg  rf_we;
    reg  [4:0] rs1, rs2, rd;
    reg  [31:0] wd;
    wire [31:0] rd1, rd2;

    // Memory
    reg  mem_we;
    reg  [31:0] mem_addr;
    reg  [31:0] mem_data_in;
    wire [31:0] mem_data_out;

    // 3. 实例化 M1 模块
    pc_reg PC_INST (
        .clk(clk), .rst_n(rst_n), .next_pc(next_pc), .pc(pc)
    );

    adder_32b ADDER_INST (
        .a(pc), .b(32'd4), .sum(pc_plus_4)
    );

    mux_2to1_32b MUX_INST (
        .sel(mux_sel), .data0(mux_in0), .data1(mux_in1), .out(mux_out)
    );

    my_reg REGFILE (
        .clk(clk), .rst(rst), .rf_we(rf_we), 
        .rs1(rs1), .rs2(rs2), .rd(rd), .wd(wd),
        .rd1(rd1), .rd2(rd2)
    );

    my_mem DMEM (
        .clk(clk), .rst(rst), .we(mem_we), 
        .addr(mem_addr), .data_in(mem_data_in), .data_out(mem_data_out)
    );

    // 4. 测试流程
    initial begin
        // 生成波形文件，便于用 GTKWave 查看
        $dumpfile("m1_test.vcd");
        $dumpvars(0, tb_m1);

        // -- 初始状态 --
        rst_n = 0;
        next_pc = 32'b0;
        mux_sel = 0; mux_in0 = 32'hAAAA; mux_in1 = 32'hBBBB;
        rf_we = 0; rs1 = 0; rs2 = 0; rd = 0; wd = 0;
        mem_we = 0; mem_addr = 0; mem_data_in = 0;

        #15 rst_n = 1; // 释放复位

        // ---------------------------------------------------------
        // 测试 1: PC 和加法器 (PC 是否能输出 0, 然后 +4)
        // ---------------------------------------------------------
        $display("--- Test 1: PC & Adder ---");
        next_pc = pc_plus_4; // 模拟正常的 PC 递增
        #10; 
        if (pc == 32'd4) $display("PASS: PC incremented to 4"); else $display("FAIL: PC is %0d", pc);
        #10;
        if (pc == 32'd8) $display("PASS: PC incremented to 8"); else $display("FAIL: PC is %0d", pc);

        // ---------------------------------------------------------
        // 测试 2: MUX 测试
        // ---------------------------------------------------------
        $display("--- Test 2: Multiplexer ---");
        mux_sel = 0; #1;
        if (mux_out == 32'hAAAA) $display("PASS: MUX selected data0");
        mux_sel = 1; #1;
        if (mux_out == 32'hBBBB) $display("PASS: MUX selected data1");

        // ---------------------------------------------------------
        // 测试 3: Register File (x0 保护和普通寄存器读写)
        // ---------------------------------------------------------
        $display("--- Test 3: Register File ---");
        // 尝试写入 x1
        @(negedge clk); 
        rf_we = 1; rd = 5'd1; wd = 32'hDEADBEEF;
        @(negedge clk);
        rf_we = 0; rs1 = 5'd1; #1;
        if (rd1 == 32'hDEADBEEF) $display("PASS: Wrote and read x1 successfully");

        // 尝试写入 x0 (应该被忽略)
        @(negedge clk);
        rf_we = 1; rd = 5'd0; wd = 32'hFFFFFFFF;
        @(negedge clk);
        rf_we = 0; rs2 = 5'd0; #1;
        if (rd2 == 32'd0) $display("PASS: x0 correctly remained 0 after write attempt"); else $display("FAIL: x0 overwritten!");

        // ---------------------------------------------------------
        // 测试 4: Memory (写数据然后再读出来)
        // ---------------------------------------------------------
        $display("--- Test 4: Memory ---");
        @(negedge clk);
        mem_we = 1; 
        mem_addr = 32'h00000010; // 注意：这是字节地址 16 (字索引 4)
        mem_data_in = 32'h12345678;
        @(negedge clk);
        mem_we = 0; #1;
        if (mem_data_out == 32'h12345678) $display("PASS: Memory read/write working"); else $display("FAIL: Memory mismatch");

        $display("--- All M1 Tests Completed ---");
        #20 $finish;
    end
endmodule