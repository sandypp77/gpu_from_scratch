`default_nettype none

module alu #(
    parameter int DATA_BITS = 32
)(
    input   logic   [DATA_BITS-1:0]   rs_val,
    input   logic   [DATA_BITS-1:0]   rt_val,
    input   logic   alu_sel,
    input   logic   [1:0]   opcode,

    output  logic   [DATA_BITS-1:0]   alu_out   
);
    localparam ADD = 2'b00, SUB = 2'b01, MUL = 2'b10, DIV = 2'b11;
    logic [DATA_BITS-1:0] out;
    logic [2:0] nzp;

    assign nzp = {
        (rs_val < rt_val),
        (rs_val == rt_val),
        (rs_val > rt_val)
    };

    always_comb begin
        out = '0;
        case (opcode)
            ADD: out = rs_val + rt_val;
            SUB: out = rs_val - rt_val;
            MUL: out = rs_val * rt_val;
            DIV: out = (rt_val == '0) ? '0 : rs_val / rt_val;
        endcase
    end

    assign alu_out = (alu_sel) ? DATA_BITS'(nzp) : out;

endmodule
