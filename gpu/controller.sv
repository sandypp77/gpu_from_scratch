`default_nettype none

module controller #(
    parameter int NUM_CONSUMERS = 8,
    parameter int NUM_CHANNELS = 4,
    parameter int DATA_BITS = 32,
    parameter int ADDR_BITS = 16,
    parameter int WRITE_ENABLE = 1
) (
    input   logic   clk,
    input   logic   reset,

    input   logic [NUM_CONSUMERS-1:0]   c_read_valid,
    input   logic [NUM_CONSUMERS-1:0]   c_write_valid,
    input   logic [NUM_CONSUMERS-1:0][ADDR_BITS-1:0]  c_addr,
    input   logic [NUM_CONSUMERS-1:0][DATA_BITS-1:0]    c_wdata,
    input   logic [NUM_CHANNELS-1:0]    m_ready,
    input   logic [NUM_CHANNELS-1:0][DATA_BITS-1:0] m_rdata,

    output  logic [NUM_CHANNELS-1:0]    m_read_valid,
    output  logic [NUM_CHANNELS-1:0]    m_write_valid,
    output  logic [NUM_CHANNELS-1:0][ADDR_BITS-1:0]   m_addr,
    output  logic [NUM_CHANNELS-1:0][DATA_BITS-1:0] m_wdata,
    output  logic [NUM_CONSUMERS-1:0]   c_ready,
    output  logic [NUM_CONSUMERS-1:0][DATA_BITS-1:0]    c_rdata 
);
    localparam IDLE = 3'd0, READ_WAIT = 3'd1, WRITE_WAIT = 3'd2, READ_RELAYING = 3'd3, WRITE_RELAYING = 3'd4;
    logic [NUM_CONSUMERS-1:0] taken;
    logic [NUM_CONSUMERS-1:0] taken_n;
    logic [NUM_CONSUMERS-1:0] picked;
    logic [NUM_CHANNELS-1:0][7:0] ch_consumers;
    logic [NUM_CHANNELS-1:0][2:0] ch_state;

    always_ff @(posedge clk) begin
        if (reset) begin
            c_ready <= '0;
            c_rdata <= '0;
            m_read_valid <= '0;
            m_write_valid <= '0;
            m_addr <= '0;
            m_wdata <= '0;
            taken <= '0;
            ch_consumers <= '0;
            ch_state <= '0;
        end else begin
            taken_n = taken;

            for (int ch = 0; ch < NUM_CHANNELS; ch++) begin
                case (ch_state[ch]) 
                    IDLE: begin
                        picked = 1'b0;
                        for (int c = 0; c < NUM_CONSUMERS; c++) begin
                            if (!picked && !taken_n[c]) begin
                                if (c_read_valid[c]) begin
                                    m_read_valid[ch] <= c_read_valid[c];
                                    m_addr[ch] <= c_addr[c];
                                    ch_consumers[ch] <= c;
                                    taken_n[c] = 1'b1;
                                    picked = 1'b1;
                                    ch_state[ch] <= READ_WAIT;
                                end else if (c_write_valid[c] && WRITE_ENABLE != 0) begin
                                    m_write_valid[ch] <= c_write_valid[c];
                                    m_addr[ch] <= c_addr[c];
                                    m_wdata[ch] <= c_wdata[c];
                                    ch_consumers[ch] <= c;
                                    taken_n[c] = 1'b1;
                                    picked = 1'b1;
                                    ch_state[ch] <= WRITE_WAIT;
                                end
                            end
                        end
                    end
                    READ_WAIT: if (m_ready[ch]) begin
                        m_read_valid[ch] <= 1'b0; 
                        c_ready[ch_consumers[ch]] <= 1'b1;
                        c_rdata[ch_consumers[ch]] <= m_rdata[ch];
                        ch_state[ch] <= READ_RELAYING;
                    end
                    WRITE_WAIT: if (m_ready[ch]) begin
                        m_write_valid[ch] <= 1'b0;
                        c_ready[ch_consumers[ch]] <= 1'b1;
                        ch_state[ch] <= WRITE_RELAYING;
                    end
                    READ_RELAYING, WRITE_RELAYING: begin
                        if (!c_read_valid[ch_consumers[ch]] && !c_write_valid[ch_consumers[ch]]) begin
                            c_ready[ch_consumers[ch]] <= 1'b0;
                            taken_n[ch_consumers[ch]] = 1'b0;
                            ch_state[ch] <= IDLE;
                        end
                    end
                    default: ch_state[ch] <= IDLE;
                endcase
            end

            taken <= taken_n;
        end
    end


endmodule
