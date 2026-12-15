`default_nettype none

module dcr #(
    parameter int NUM_PARAMS = 4
)(
    input   logic   clk,
    input   logic   reset,

    input   logic   dcr_we,
    input   logic [7:0]     dcr_data,
    input   logic [7:0]     dcr_addr,

    output  logic [7:0]     thread_count,
    output  logic [NUM_PARAMS-1:0][7:0]  params
);  
    always_ff @(posedge clk) begin
        if(reset) begin
            thread_count <= 8'd0;
            params <= '0;
        end else if (dcr_we) begin
            if (dcr_addr == 8'd0)
                thread_count <= dcr_data;
            for (int i = 0; i < NUM_PARAMS; i++) begin
                if (dcr_addr == 8'(i + 1)) begin
                    params[i] <= dcr_data;
                end 
            end
        end
    end

endmodule
