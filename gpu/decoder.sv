`default_nettype none

module decoder(
    input   logic [15:0]    instruction,
    output  logic [3:0]     rs_addr,
    output  logic [3:0]     rt_addr,
    output  logic [3:0]     rd_addr,
    output  logic [7:0]     imm8,
    output  logic [1:0]     alu_op,
    output  logic           alu_sel,
    output  logic [1:0]     out_sel,
    output  logic           reg_we,
    output  logic           is_branch,
    output  logic [2:0]     br_nzp, 
    output  logic           mem_read,
    output  logic           mem_write,
    output  logic           nzp_we,
    output  logic           ret
);
    logic [3:0] opcode;
    assign opcode = instruction[15:12];
    assign rd_addr = instruction[11:8];
    assign rs_addr = instruction[7:4];
    assign rt_addr = instruction[3:0];
    assign imm8 = instruction[7:0];
    assign br_nzp = instruction[11:9];

    localparam logic [3:0] NOP = 4'b0000,
        BR = 4'b0001,
        CMP = 4'b0010,
        ADD = 4'b0011,
        SUB = 4'b0100,
        MUL = 4'b0101,
        DIV = 4'b0110,
        LDR = 4'b0111,
        STR = 4'b1000,
        CONST = 4'b1001,
        LDP = 4'b1010,
        RET = 4'b1111;

    always_comb begin
        {alu_op, alu_sel, out_sel, reg_we, mem_read, mem_write, is_branch, nzp_we, ret} = '0;

        case (opcode)
            NOP: ;
            BR: is_branch = 1'b1;
            CMP: begin
                alu_sel = 1'b1;
                nzp_we = 1'b1;
            end
            ADD: begin
                alu_op = 2'b00;
                out_sel = 2'b00;
                reg_we = 1'b1;
            end
            SUB: begin
                alu_op = 2'b01;
                out_sel = 2'b00;
                reg_we = 1'b1;
            end
            MUL: begin
                alu_op = 2'b10;
                out_sel = 2'b00;
                reg_we = 1'b1;
            end
            DIV: begin
                alu_op = 2'b11;
                out_sel = 2'b00;
                reg_we = 1'b1;
            end
            LDR: begin
                mem_read = 1'b1;
                reg_we = 1'b1;
                out_sel = 2'b01;          
            end
            STR: mem_write = 1'b1;
            CONST: begin
                reg_we = 1'b1;
                out_sel = 2'b10;
            end
            LDP: begin
                reg_we = 1'b1;
                out_sel = 2'b11;
            end
            RET: ret = 1'b1;
            default: ;
        endcase
    end

endmodule
