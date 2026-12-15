`default_nettype none

module pc (
    input  logic        clk,
    input  logic        reset,
    input  logic        update,
    input  logic [2:0]  alu_nzp,
    input  logic [7:0]  imm,
    input  logic        nzp_we,
    input  logic        is_branch,
    input  logic [2:0]  br_nzp,
    output logic [7:0]  pc
);
    logic [2:0] nzp;
    logic selection;
    
    // Determine the selection combination between the result of selection and NZP Register state (Look at `nzp` is included in the code)
    assign selection = is_branch && ((nzp & br_nzp) != 3'b000); 

    always_ff @(posedge clk) begin
        if (reset) begin
            pc <= 8'd0;
            nzp <= 3'b010;
        end else if (update) begin
            if (nzp_we) nzp <= alu_nzp; // The NZP register 
            pc <= selection ? imm : pc + 8'd1; // Selection write mux inside the PC
        end
    end

endmodule
