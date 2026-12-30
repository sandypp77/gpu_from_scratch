`default_nettype none

module core #(
    parameter int NUM_THREADS = 4,
    parameter int NUM_WARPS = 4,
    parameter int NUM_PARAMS = 4,
    parameter int DATA_BITS = 32,
    parameter int ADDR_BITS = 16
) (
    input   logic   clk,
    input   logic   reset,

    input   logic   core_start,
    input   logic   [15:0]   block_id,

    input   logic   [NUM_PARAMS-1:0][DATA_BITS-1:0]   params,

    input   logic   prog_mem_ready,
    input   logic   [15:0]  prog_mem_rdata,
    input   logic   [NUM_WARPS-1:0][NUM_THREADS-1:0]   data_mem_ready,
    input   logic   [NUM_WARPS-1:0][NUM_THREADS-1:0][DATA_BITS-1:0]  data_mem_rdata,

    output  logic   core_done,
    output  logic   prog_mem_read_valid,
    output  logic   [ADDR_BITS-1:0]   prog_mem_addr,
    output  logic   [NUM_WARPS-1:0][NUM_THREADS-1:0]   data_mem_read_valid,
    output  logic   [NUM_WARPS-1:0][NUM_THREADS-1:0]   data_mem_write_valid,
    output  logic   [NUM_WARPS-1:0][NUM_THREADS-1:0][ADDR_BITS-1:0]  data_mem_addr,
    output  logic   [NUM_WARPS-1:0][NUM_THREADS-1:0][DATA_BITS-1:0]  data_mem_wdata   
);
    localparam IDLE = 3'd0, FETCH = 3'd1, DECODE = 3'd2, REQUEST = 3'd3, WAIT = 3'd4, EXECUTE = 3'd5, UPDATE = 3'd6, DONE = 3'd7;
    localparam WSEL_ALU = 2'd0, WSEL_LSU = 2'd1, WSEL_IMM = 2'd2, WSEL_LDP = 2'd3;
    
    // --- one per core ---
    logic fetcher_done;
    logic [2:0] core_state;
    logic [$clog2(NUM_WARPS)-1:0] active_warp;

    // decoder outputs, for the instruction being decoded now
    logic [15:0] instruction;
    logic [1:0] opcode, out_sel;
    logic [7:0] imm8;
    logic [2:0] br_nzp;
    logic [3:0] rd_addr, rs_addr, rt_addr;
    logic reg_we, nzp_we, pc_update, reg_update;
    logic ret, mem_write, mem_read, alu_sel, is_branch;

    // --- one per warp ---
    logic [NUM_WARPS-1:0] start_warp, warp_ready, warp_done;
    logic [NUM_WARPS-1:0][7:0] pc;
    logic [NUM_WARPS-1:0][2:0] warp_state;
    logic [NUM_THREADS-1:0][DATA_BITS-1:0] alu_rt, alu_rs, alu_out;
    logic [$clog2(NUM_WARPS)-1:0] alu_warp;

    // decoder outputs, saved for each warp
    logic [NUM_WARPS-1:0][15:0] d_instruction;
    logic [NUM_WARPS-1:0][1:0] d_opcode, d_out_sel;
    logic [NUM_WARPS-1:0][2:0] d_br_nzp;
    logic [NUM_WARPS-1:0][7:0] d_imm8;
    logic [NUM_WARPS-1:0][3:0] d_rd_addr, d_rs_addr, d_rt_addr;
    logic [NUM_WARPS-1:0] d_reg_we, d_nzp_we, d_pc_update, d_reg_update;
    logic [NUM_WARPS-1:0] d_ret, d_mem_write, d_mem_read, d_alu_sel, d_is_branch;

    // ---- one per warp and thread ----
    logic [NUM_WARPS-1:0][NUM_THREADS-1:0] lsu_done;
    logic [NUM_WARPS-1:0][NUM_THREADS-1:0][DATA_BITS-1:0] rs_val, rt_val, rd_val, lsu_out;

    assign alu_rs = rs_val[alu_warp];
    assign alu_rt = rt_val[alu_warp];

    fetcher u_fetcher(
        .clk    (clk),
        .reset  (reset),
        .core_state (core_state),
        .pc (pc[active_warp]),
        .prog_mem_ready  (prog_mem_ready),
        .prog_mem_rdata  (prog_mem_rdata),
        .prog_mem_read_valid  (prog_mem_read_valid),
        .prog_mem_addr   (prog_mem_addr),
        .fetcher_done   (fetcher_done),
        .instruction    (instruction)
    );

    decoder u_decoder(
        .instruction    (instruction),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .alu_op     (opcode),
        .out_sel    (out_sel),
        .alu_sel    (alu_sel),
        .imm8       (imm8),
        .is_branch  (is_branch),
        .reg_we     (reg_we),
        .nzp_we     (nzp_we),
        .br_nzp     (br_nzp),
        .rd_addr    (rd_addr),
        .rs_addr    (rs_addr),
        .rt_addr    (rt_addr),
        .ret        (ret)
    );

    scheduler #(.NUM_THREADS(NUM_THREADS), .NUM_WARPS(NUM_WARPS)) u_scheduler(
        .clk    (clk),
        .reset  (reset),
        .fetcher_done   (fetcher_done),
        .start  (core_start),
        .warp_ready (warp_ready),
        .warp_done  (warp_done),
        .done   (core_done),
        .start_warp (start_warp),
        .active_warp  (active_warp),
        .core_state (core_state)
    );

    always_ff @(posedge clk) begin
        if (fetcher_done) begin
            d_instruction[active_warp] <= instruction;
            d_mem_read[active_warp] <= mem_read;
            d_mem_write[active_warp] <= mem_write;
            d_opcode[active_warp] <= opcode;
            d_out_sel[active_warp] <= out_sel;
            d_alu_sel[active_warp] <= alu_sel;
            d_imm8[active_warp] <= imm8;
            d_is_branch[active_warp] <= is_branch;
            d_reg_we[active_warp] <= reg_we;
            d_nzp_we[active_warp] <= nzp_we;
            d_br_nzp[active_warp] <= br_nzp;
            d_rd_addr[active_warp] <= rd_addr;
            d_rs_addr[active_warp] <= rs_addr;
            d_rt_addr[active_warp] <= rt_addr;
            d_ret[active_warp] <= ret;
        end

        // for (int i = 0; i < NUM_WARPS; i++) begin
        //     if (start_warp[i]) alu_warp <= i[$clog2(NUM_WARPS)-1:0];
        // end
    end

    always_comb begin
        alu_warp = 1'b0;
        for (int i = 0; i < NUM_WARPS; i++) begin
            if (warp_state[i] == UPDATE && !d_mem_read[i] && !d_mem_write[i]) begin
                alu_warp = i[$clog2(NUM_WARPS)-1:0];
            end
        end
    end

    genvar w, t;
    generate
        for (w = 0; w < NUM_WARPS; w++) begin
            warp #(.NUM_THREADS(NUM_THREADS)) u_warp (
                .clk    (clk),
                .reset  (reset),
                .lsu_done   (lsu_done[w]),
                .ret    (d_ret[w]),
                .mem_read   (d_mem_read[w]),
                .mem_write  (d_mem_write[w]),
                .start_warp (start_warp[w]),
                .warp_ready (warp_ready[w]),
                .warp_done  (warp_done[w]),
                .warp_state (warp_state[w])
            );

            pc u_pc(
                .clk    (clk),
                .reset  (reset),
                .target (d_imm8[w]),
                .pc_update (warp_state[w] == UPDATE),
                .alu_nzp    (alu_out[0][2:0]),
                .nzp_we     (d_nzp_we[w]),
                .is_branch  (d_is_branch[w]),
                .br_nzp     (d_br_nzp[w]),
                .pc         (pc[w])
            );

            for (t = 0; t < NUM_THREADS; t++) begin
                // Register
                register #(.THREAD_ID(w * NUM_THREADS + t), .BLOCK_DIM(NUM_WARPS * NUM_THREADS), .DATA_BITS(DATA_BITS)) u_register(
                    .clk    (clk),
                    .reset  (reset),
                    .rd_val (rd_val[w][t]),
                    .block_id   (block_id),
                    .rs_addr    (d_rs_addr[w]),
                    .rt_addr    (d_rt_addr[w]),
                    .rd_addr    (d_rd_addr[w]),
                    .rs_val     (rs_val[w][t]),
                    .rt_val     (rt_val[w][t]),
                    .reg_we     (d_reg_we[w] && (warp_state[w] == UPDATE))
                );

                // lsu
                lsu #(.DATA_BITS(DATA_BITS), .ADDR_BITS(ADDR_BITS)) u_lsu(
                    .clk    (clk),
                    .reset  (reset),
                    .rs_val (rs_val[w][t]),
                    .rt_val (rt_val[w][t]),
                    .mem_write  (d_mem_write[w]),
                    .mem_read   (d_mem_read[w]),
                    .core_state (start_warp[w] ? REQUEST : warp_state[w]),
                    .data_mem_ready (data_mem_ready[w][t]),
                    .data_mem_rdata (data_mem_rdata[w][t]),
                    .data_mem_read_valid    (data_mem_read_valid[w][t]),
                    .data_mem_write_valid   (data_mem_write_valid[w][t]),
                    .data_mem_addr  (data_mem_addr[w][t]),
                    .data_mem_wdata (data_mem_wdata[w][t]),
                    .lsu_done   (lsu_done[w][t]),
                    .lsu_out    (lsu_out[w][t])
                );

                // write mux
                logic [DATA_BITS-1:0] out;
                // always_comb begin
                //     case (out_sel)
                //         WSEL_LSU: out = lsu_out[i];
                //         WSEL_IMM: out = imm8;
                //         WSEL_LDP: out = params[imm8[1:0]];
                //         default: out = alu_out[i];
                //     endcase
                // end
                
                assign out = (d_out_sel[w] == WSEL_LSU) ? lsu_out[w][t]        : 
                            (d_out_sel[w] == WSEL_IMM) ? DATA_BITS'(d_imm8[w])   :       
                            (d_out_sel[w] == WSEL_LDP) ? params[d_imm8[w][1:0]]  :
                                                    alu_out[t]; 
                assign rd_val[w][t] = out; 
            end
        end

        for (t = 0; t < NUM_THREADS; t++) begin
            // alu
            alu #(.DATA_BITS(DATA_BITS)) u_alu(
                .rs_val     (alu_rs[t]),
                .rt_val     (alu_rt[t]),
                .alu_sel    (d_alu_sel[alu_warp]),
                .opcode     (d_opcode[alu_warp]),
                .alu_out    (alu_out[t])
            );
        end
    endgenerate

    // genvar i;
    // generate
    //     for(i = 0; i < NUM_THREADS; i++) begin
    //         register #(.THREAD_ID(i), .BLOCK_DIM(NUM_THREADS), .DATA_BITS(DATA_BITS)) u_register(
    //             .clk    (clk),
    //             .reset  (reset),
    //             .rd_val (rd_val[i]),
    //             .block_id   (block_id),
    //             .rs_addr    (rs_addr),
    //             .rt_addr    (rt_addr),
    //             .rd_addr    (rd_addr),
    //             .rs_val     (rs_val[i]),
    //             .rt_val     (rt_val[i]),
    //             .reg_we     (reg_update)
    //         );

    //         alu #(.DATA_BITS(DATA_BITS)) u_alu(
    //             .rs_val     (rs_val[i]),
    //             .rt_val     (rt_val[i]),
    //             .alu_sel    (alu_sel),
    //             .opcode     (opcode),
    //             .alu_out    (alu_out[i])
    //         );

    //         lsu #(.DATA_BITS(DATA_BITS), .ADDR_BITS(ADDR_BITS)) u_lsu(
    //             .clk    (clk),
    //             .reset  (reset),
    //             .rs_val (rs_val[i]),
    //             .rt_val (rt_val[i]),
    //             .mem_write  (mem_write),
    //             .mem_read   (mem_read),
    //             .core_state (core_state),
    //             .data_mem_ready (data_mem_ready[i]),
    //             .data_mem_rdata (data_mem_rdata[i]),
    //             .data_mem_read_valid    (data_mem_read_valid[i]),
    //             .data_mem_write_valid   (data_mem_write_valid[i]),
    //             .data_mem_addr  (data_mem_addr[i]),
    //             .data_mem_wdata (data_mem_wdata[i]),
    //             .lsu_done   (lsu_done[i]),
    //             .lsu_out    (lsu_out[i])
    //         );

    //         logic [DATA_BITS-1:0] out;
    //         // always_comb begin
    //         //     case (out_sel)
    //         //         WSEL_LSU: out = lsu_out[i];
    //         //         WSEL_IMM: out = imm8;
    //         //         WSEL_LDP: out = params[imm8[1:0]];
    //         //         default: out = alu_out[i];
    //         //     endcase
    //         // end
            
    //         assign out = (out_sel == WSEL_LSU) ? lsu_out[i]         : 
    //                      (out_sel == WSEL_IMM) ? DATA_BITS'(imm8)   :       
    //                      (out_sel == WSEL_LDP) ? params[imm8[1:0]]  :
    //                                              alu_out[i]; 
    //         assign rd_val[i] = out;
    //     end
    // endgenerate

endmodule
