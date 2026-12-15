`default_nettype none

module alu(
    input   logic   [7:0]   rs_val,
    input   logic   [7:0]   rt_val,
    input   logic   alu_sel,
    input   logic   [1:0]   opcode,

    output  logic   [7:0]   alu_out   
);
    localparam ADD = 2'b00, SUB = 2'b01, MUL = 2'b10, DIV = 2'b11;
    logic [7:0] out;
    logic [2:0] nzp;

    assign nzp = {
        (rs_val < rt_val),
        (rs_val == rt_val),
        (rs_val > rt_val)
    };

    always_comb begin
        out = 8'd0;
        case (opcode)
            ADD: out = rs_val + rt_val;
            SUB: out = rs_val - rt_val;
            MUL: out = rs_val * rt_val;
            DIV: out = (rt_val == 8'd0) ? 8'd0 : rs_val / rt_val;
        endcase
    end

    assign alu_out = (alu_sel) ? {5'b00000, nzp} : out;

endmodule
