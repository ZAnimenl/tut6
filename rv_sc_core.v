module pc_reg (
    input clk,
    input rst_n,
    input [31:0] next_pc,
    output reg [31:0] pc
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc <= 32'h00000000;
        end else begin
            pc <= next_pc;
        end
    end
endmodule

module adder_32b (
    input  [31:0] a,
    input  [31:0] b,
    output [31:0] sum
);
    assign sum = a + b;
endmodule

module mux_2to1_32b (
    input  sel,
    input  [31:0] data0,
    input  [31:0] data1,
    output [31:0] out
);
    assign out = sel ? data1 : data0;
endmodule

module mux_4to1_32b (
    input  [1:0]  sel,
    input  [31:0] data0, // 00: ALU result
    input  [31:0] data1, // 01: DMEM data
    input  [31:0] data2, // 10: PC + 4 (for JAL)
    input  [31:0] data3, // 11: Immediate (for LUI)
    output reg [31:0] out
);
    always @(*) begin
        case(sel)
            2'b00: out = data0;
            2'b01: out = data1;
            2'b10: out = data2;
            2'b11: out = data3;
        endcase
    end
endmodule

module my_reg (
    input clk,
    input rst,
    input rf_we,
    input [4:0] rs1,
    input [4:0] rs2,
    input [4:0] rd,
    input [31:0] wd,
    output [31:0] rd1,
    output [31:0] rd2
);
    reg [31:0] REG [0:31]; 
    integer i;

    assign rd1 = (rs1 == 5'b0) ? 32'b0 : REG[rs1];
    assign rd2 = (rs2 == 5'b0) ? 32'b0 : REG[rs2];

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                REG[i] <= 32'b0;
            end
        end else if (rf_we && rd != 5'b0) begin 
            REG[rd] <= wd;
        end
    end
endmodule

module my_mem #(parameter MEM_DEPTH = 64) (
    input clk,
    input rst,
    input we,
    input [31:0] addr,
    input [31:0] data_in,
    output [31:0] data_out
);
    reg [31:0] RAM [0:MEM_DEPTH-1];
    wire [29:0] word_addr = addr[31:2]; // 对齐

    assign data_out = RAM[word_addr];

    always @(posedge clk) begin
        if (we) begin
            RAM[word_addr] <= data_in;
        end
    end
endmodule

module sign_extender (
    input  [31:0] instr,
    input  [2:0]  sel_ext, 
    output reg [31:0] imm
);
    always @(*) begin
        case (sel_ext)
            3'b000: imm = {{20{instr[31]}}, instr[31:20]};                                   // I-type
            3'b001: imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};                      // S-type
            3'b010: imm = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};      // B-type (beq)
            3'b011: imm = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};    // J-type (jal)
            3'b100: imm = {instr[31:12], 12'b0};                                             // U-type (lui)
            default: imm = 32'b0;
        endcase
    end
endmodule

module alu (
    input  [31:0] a,
    input  [31:0] b,
    input  [3:0]  alu_ctrl,
    output reg [31:0] result,
    output zero
);
    assign zero = (result == 32'b0);

    always @(*) begin
        case (alu_ctrl)
            4'b0000: result = a + b;
            4'b1000: result = a - b;
            4'b0001: result = a << b[4:0];
            4'b0010: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            4'b0011: result = (a < b) ? 32'd1 : 32'd0;
            4'b0100: result = a ^ b;
            4'b0101: result = a >> b[4:0];
            4'b1101: result = $signed(a) >>> b[4:0];
            4'b0110: result = a | b;
            4'b0111: result = a & b;
            default: result = 32'b0;
        endcase
    end
endmodule

module controller (
    input  [6:0] opcode,
    input  [2:0] funct3,
    input        funct7_5,
    output reg       rf_we,
    output reg       sel_alu_src_b,
    output reg       dmem_we,
    output reg [1:0] sel_result,
    output reg [2:0] sel_ext,
    output reg [3:0] alu_control,
    output reg       branch,
    output reg       jump
);
    reg [1:0] alu_op; 

    always @(*) begin
        rf_we = 0; sel_alu_src_b = 0; dmem_we = 0; sel_result = 2'b00; 
        sel_ext = 3'b000; alu_op = 2'b00; branch = 0; jump = 0;
        
        case (opcode)
            7'b0110011: begin // R-type
                rf_we = 1; sel_alu_src_b = 0; sel_result = 2'b00; alu_op = 2'b01;
            end
            7'b0010011: begin // I-type
                rf_we = 1; sel_alu_src_b = 1; sel_ext = 3'b000; sel_result = 2'b00; alu_op = 2'b10;
            end
            7'b0000011: begin // lw
                rf_we = 1; sel_alu_src_b = 1; sel_ext = 3'b000; dmem_we = 0; sel_result = 2'b01; alu_op = 2'b00;
            end
            7'b0100011: begin // sw
                rf_we = 0; sel_alu_src_b = 1; sel_ext = 3'b001; dmem_we = 1; alu_op = 2'b00;
            end
            7'b1100011: begin // beq
                rf_we = 0; sel_alu_src_b = 0; sel_ext = 3'b010; alu_op = 2'b11; branch = 1;
            end
            7'b1101111: begin // jal
                rf_we = 1; sel_ext = 3'b011; sel_result = 2'b10; jump = 1; 
            end
            7'b0110111: begin // lui
                rf_we = 1; sel_ext = 3'b100; sel_result = 2'b11;
            end
        endcase
    end

    always @(*) begin
        case (alu_op)
            2'b00: alu_control = 4'b0000;
            2'b01: alu_control = {funct7_5, funct3}; 
            2'b10: begin
                if (funct3 == 3'b101) alu_control = {funct7_5, funct3}; 
                else alu_control = {1'b0, funct3};
            end
            2'b11: alu_control = 4'b1000; 
            default: alu_control = 4'b0000;
        endcase
    end
endmodule

module rv_sc(
    input clk,
    input rst_n
);
    wire rst = ~rst_n; 

    wire [31:0] pc, next_pc, pc_plus_4, pc_target;
    wire [31:0] instr, imm_ext, rd1, rd2, alu_b_in, alu_result, dmem_out, wb_data;

    wire rf_we, sel_alu_src_b, dmem_we, branch, jump, alu_zero;
    wire [1:0] sel_result; 
    wire [2:0] sel_ext;    
    wire [3:0] alu_control;

    adder_32b TARGET_ADDER (
        .a(pc), .b(imm_ext), .sum(pc_target)
    );

    wire pc_src = jump | (branch & alu_zero);
    mux_2to1_32b NEXT_PC_MUX (
        .sel(pc_src), .data0(pc_plus_4), .data1(pc_target), .out(next_pc)
    );

    pc_reg PC (
        .clk(clk), .rst_n(rst_n), .next_pc(next_pc), .pc(pc)
    );

    adder_32b PC_ADDER (
        .a(pc), .b(32'd4), .sum(pc_plus_4)
    );

    my_mem IMEM (
        .clk(clk), .rst(rst), .we(1'b0), 
        .addr(pc), .data_in(32'b0), .data_out(instr)
    );

    controller CTRL (
        .opcode(instr[6:0]), .funct3(instr[14:12]), .funct7_5(instr[30]),
        .rf_we(rf_we), .sel_alu_src_b(sel_alu_src_b), .dmem_we(dmem_we),
        .sel_result(sel_result), .sel_ext(sel_ext), .alu_control(alu_control),
        .branch(branch), .jump(jump)
    );

    my_reg REGFILE (
        .clk(clk), .rst(rst), .rf_we(rf_we),
        .rs1(instr[19:15]), .rs2(instr[24:20]), .rd(instr[11:7]), .wd(wb_data),
        .rd1(rd1), .rd2(rd2)
    );

    sign_extender EXTENDER (
        .instr(instr), .sel_ext(sel_ext), .imm(imm_ext)
    );

    mux_2to1_32b ALU_MUX (
        .sel(sel_alu_src_b), .data0(rd2), .data1(imm_ext), .out(alu_b_in)
    );

    alu ALU_CORE (
        .a(rd1), .b(alu_b_in), .alu_ctrl(alu_control),
        .result(alu_result), .zero(alu_zero)
    );

    my_mem DMEM (
        .clk(clk), .rst(rst), .we(dmem_we),
        .addr(alu_result), .data_in(rd2), .data_out(dmem_out)
    );

    mux_4to1_32b WB_MUX (
        .sel(sel_result), .data0(alu_result), .data1(dmem_out), 
        .data2(pc_plus_4), .data3(imm_ext), .out(wb_data)
    );

endmodule