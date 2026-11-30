`default_nettype none

module alu(
    input   logic [1:0]     alu_op,
    input   logic [7:0]     rs_val,
    input   logic [7:0]     rt_val,
    input   logic           out_sel,

    output  logic [7:0]     alu_out
);
    localparam ADD = 2'b00, SUB = 2'b01, MUL = 2'b10, DIV = 2'b11;

    logic [7:0] arith;
    logic [2:0] nzp;

    assign nzp = {
        (rs_val < rt_val),
        (rs_val == rt_val),
        (rs_val > rt_val)
    };

    always_comb begin
        arith = 8'b00;
        case (alu_op)
            ADD: arith = rs_val + rt_val;
            SUB: arith = rs_val - rt_val;
            MUL: arith = rs_val * rt_val;
            DIV: arith = (rt_val == 8'b00) ? 8'b00 : rs_val / rt_val;
        endcase
    end

    assign alu_out = (out_sel) ? {5'b00000, nzp} : arith;

endmodule

