// ---------------------------------------------------------
// 1. 符号扩展器 (Sign Extender)
// 负责根据指令类型，提取立即数并扩展为 32 位
// ---------------------------------------------------------
module sign_extender (
    input  [31:0] instr,
    input  [2:0]  sel_ext, // 000: I-type, 001: S-type
    output reg [31:0] imm
);
    always @(*) begin
        case (sel_ext)
            3'b000: imm = {{20{instr[31]}}, instr[31:20]};                  // I-type (addi, lw等)
            3'b001: imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};     // S-type (sw)
            default: imm = 32'b0;
        endcase
    end
endmodule

// ---------------------------------------------------------
// 2. 算术逻辑单元 (ALU)
// ---------------------------------------------------------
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
            4'b0000: result = a + b;                                  // ADD
            4'b1000: result = a - b;                                  // SUB
            4'b0001: result = a << b[4:0];                            // SLL
            4'b0010: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0; // SLT (有符号比较)
            4'b0011: result = (a < b) ? 32'd1 : 32'd0;                // SLTU (无符号比较)
            4'b0100: result = a ^ b;                                  // XOR
            4'b0101: result = a >> b[4:0];                            // SRL (逻辑右移)
            4'b1101: result = $signed(a) >>> b[4:0];                  // SRA (算术右移)
            4'b0110: result = a | b;                                  // OR
            4'b0111: result = a & b;                                  // AND
            default: result = 32'b0;
        endcase
    end
endmodule

// ---------------------------------------------------------
// 3. 控制器 (Controller)
// 根据 opcode 和 funct 字段生成控制信号
// ---------------------------------------------------------
module controller (
    input  [6:0] opcode,
    input  [2:0] funct3,
    input        funct7_5, // 指令第30位，用于区分 add/sub 和 srl/sra
    output reg       rf_we,
    output reg       sel_alu_src_b, // 0: Reg2, 1: Imm
    output reg       dmem_we,
    output reg       sel_result,    // 0: ALU, 1: DMEM
    output reg [2:0] sel_ext,       // 控制符号扩展类型
    output reg [3:0] alu_control    // 控制 ALU 操作
);
    reg [1:0] alu_op; // 中间信号，用于第二级解码

    // 第一级解码 (参考 Table 4)
    always @(*) begin
        // 默认值，防止锁存器
        rf_we = 0; sel_alu_src_b = 0; dmem_we = 0; sel_result = 0; sel_ext = 3'b000; alu_op = 2'b00;
        
        case (opcode)
            7'b0110011: begin // R-type
                rf_we = 1; sel_alu_src_b = 0; sel_result = 0; alu_op = 2'b01;
            end
            7'b0010011: begin // I-type (A&L)
                rf_we = 1; sel_alu_src_b = 1; sel_ext = 3'b000; sel_result = 0; alu_op = 2'b10;
            end
            7'b0000011: begin // lw
                rf_we = 1; sel_alu_src_b = 1; sel_ext = 3'b000; dmem_we = 0; sel_result = 1; alu_op = 2'b00;
            end
            7'b0100011: begin // sw
                rf_we = 0; sel_alu_src_b = 1; sel_ext = 3'b001; dmem_we = 1; alu_op = 2'b00;
            end
        endcase
    end

    // 第二级解码：ALU 控制 (参考 Table 5)
    always @(*) begin
        case (alu_op)
            2'b00: alu_control = 4'b0000; // lw/sw: 需要加法算地址
            2'b01: alu_control = {funct7_5, funct3}; // R-type (巧妙利用 funct7_5 作为最高位区分 add/sub)
            2'b10: begin // I-type
                // 只有移位指令 (funct3 为 001, 101) 才可能看 funct7_5
                if (funct3 == 3'b101) alu_control = {funct7_5, funct3}; 
                else alu_control = {1'b0, funct3};
            end
            default: alu_control = 4'b0000;
        endcase
    end
endmodule