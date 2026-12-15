`default_nettype none

module pc (
    input   logic   clk,
    input   logic   reset,
    input   logic   pc_update,
    input   logic   [2:0]   alu_nzp,
    input   logic   nzp_we,
    input   logic   is_branch,
    input   logic   [2:0]   br_nzp,

    input   logic   [7:0]   target,
    output  logic   [7:0]   pc
);
    logic taken;
    logic [2:0] nzp;

    assign taken = is_branch && ((nzp & br_nzp) != 3'b000);

    always_ff @(posedge clk) begin
        if (reset) begin
            pc <= '0;
            nzp <= 3'b010;
        end else if (pc_update) begin
            if (nzp_we) nzp <= alu_nzp;
            pc <= taken ? target : pc + 8'd1;
        end
    end

endmodule
