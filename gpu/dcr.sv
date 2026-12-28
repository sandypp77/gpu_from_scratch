`default_nettype none

module dcr #(
    parameter int NUM_PARAMS = 4,
    parameter int DATA_BITS = 32,
    parameter int DCR_ADDR_BITS = 8
)(
    input   logic   clk,
    input   logic   reset,

    input   logic   dcr_we,
    input   logic [DATA_BITS-1:0]     dcr_data,
    input   logic [DCR_ADDR_BITS-1:0]     dcr_addr,

    output  logic [15:0]     thread_count,
    output  logic [NUM_PARAMS-1:0][DATA_BITS-1:0]  params
);  
    always_ff @(posedge clk) begin
        if(reset) begin
            thread_count <= '0;
            params <= '0;
        end else if (dcr_we) begin
            if (dcr_addr == '0)
                thread_count <= dcr_data[15:0];
            for (int i = 0; i < NUM_PARAMS; i++) begin
                if (dcr_addr == DCR_ADDR_BITS'(i + 1)) begin
                    params[i] <= dcr_data;
                end 
            end
        end
    end

endmodule
