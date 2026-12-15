`default_nettype none

module dcr(
    input   logic   clk,
    input   logic   reset,

    input   logic   dcr_we,
    input   logic [7:0]    dcr_data,
    output  logic [7:0]    dcr_rdata
);  
    always_ff @(posedge clk) begin
        if(reset) begin
            dcr_rdata <= 8'd0;
        end else if (dcr_we) begin
            dcr_rdata <= dcr_data;
        end
    end

endmodule
