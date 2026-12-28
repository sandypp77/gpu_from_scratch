`default_nettype none

module core #(
    parameter int NUM_THREADS = 4,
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
    input   logic   [NUM_THREADS-1:0]   data_mem_ready,
    input   logic   [NUM_THREADS-1:0][DATA_BITS-1:0]  data_mem_rdata,

    output  logic   core_done,
    output  logic   prog_mem_read_valid,
    output  logic   [ADDR_BITS-1:0]   prog_mem_addr,
    output  logic   [NUM_THREADS-1:0]   data_mem_read_valid,
    output  logic   [NUM_THREADS-1:0]   data_mem_write_valid,
    output  logic   [NUM_THREADS-1:0][ADDR_BITS-1:0]  data_mem_addr,
    output  logic   [NUM_THREADS-1:0][DATA_BITS-1:0]  data_mem_wdata   
);
    localparam IDLE = 3'd0, FETCH = 3'd1, DECODE = 3'd2, REQUEST = 3'd3, WAIT = 3'd4, EXECUTE = 3'd5, UPDATE = 3'd6, DONE = 3'd7;
    localparam WSEL_ALU = 2'd0, WSEL_LSU = 2'd1, WSEL_IMM = 2'd2, WSEL_LDP = 2'd3;
    logic [7:0] imm8;
    logic fetcher_done, ret, mem_write, mem_read, alu_sel, is_branch;
    logic reg_we, nzp_we, pc_update, reg_update;
    logic [2:0] core_state, br_nzp;
    logic [NUM_THREADS-1:0] lsu_done;
    logic [NUM_THREADS-1:0][DATA_BITS-1:0] rd_val, rs_val, rt_val, lsu_out, alu_out;
    logic [3:0] rd_addr, rs_addr, rt_addr;
    logic [15:0] instruction;
    logic [7:0] pc;
    logic [1:0] opcode, out_sel;

    assign pc_update = (core_state == UPDATE);
    assign reg_update = (reg_we && (core_state == UPDATE));

    fetcher u_fetcher(
        .clk    (clk),
        .reset  (reset),
        .core_state (core_state),
        .pc (pc),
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

    scheduler #(.NUM_THREADS(NUM_THREADS)) u_scheduler(
        .clk    (clk),
        .reset  (reset),
        .lsu_done   (lsu_done),
        .fetcher_done   (fetcher_done),
        .start  (core_start), 
        .ret    (ret),
        .mem_write  (mem_write),
        .mem_read   (mem_read),
        .done   (core_done),
        .core_state (core_state)
    );

    pc u_pc(
        .clk    (clk),
        .reset  (reset),
        .target (imm8),
        .pc_update (pc_update),
        .alu_nzp    (alu_out[0][2:0]),
        .nzp_we     (nzp_we),
        .is_branch  (is_branch),
        .br_nzp     (br_nzp),
        .pc         (pc)
    );

    genvar i;
    generate
        for(i = 0; i < NUM_THREADS; i++) begin
            register #(.THREAD_ID(i), .BLOCK_DIM(NUM_THREADS), .DATA_BITS(DATA_BITS)) u_register(
                .clk    (clk),
                .reset  (reset),
                .rd_val (rd_val[i]),
                .block_id   (block_id),
                .rs_addr    (rs_addr),
                .rt_addr    (rt_addr),
                .rd_addr    (rd_addr),
                .rs_val     (rs_val[i]),
                .rt_val     (rt_val[i]),
                .reg_we     (reg_update)
            );

            alu #(.DATA_BITS(DATA_BITS)) u_alu(
                .rs_val     (rs_val[i]),
                .rt_val     (rt_val[i]),
                .alu_sel    (alu_sel),
                .opcode     (opcode),
                .alu_out    (alu_out[i])
            );

            lsu #(.DATA_BITS(DATA_BITS), .ADDR_BITS(ADDR_BITS)) u_lsu(
                .clk    (clk),
                .reset  (reset),
                .rs_val (rs_val[i]),
                .rt_val (rt_val[i]),
                .mem_write  (mem_write),
                .mem_read   (mem_read),
                .core_state (core_state),
                .data_mem_ready (data_mem_ready[i]),
                .data_mem_rdata (data_mem_rdata[i]),
                .data_mem_read_valid    (data_mem_read_valid[i]),
                .data_mem_write_valid   (data_mem_write_valid[i]),
                .data_mem_addr  (data_mem_addr[i]),
                .data_mem_wdata (data_mem_wdata[i]),
                .lsu_done   (lsu_done[i]),
                .lsu_out    (lsu_out[i])
            );

            logic [DATA_BITS-1:0] out;
            // always_comb begin
            //     case (out_sel)
            //         WSEL_LSU: out = lsu_out[i];
            //         WSEL_IMM: out = imm8;
            //         WSEL_LDP: out = params[imm8[1:0]];
            //         default: out = alu_out[i];
            //     endcase
            // end
            
            assign out = (out_sel == WSEL_LSU) ? lsu_out[i]         : 
                         (out_sel == WSEL_IMM) ? DATA_BITS'(imm8)   :       
                         (out_sel == WSEL_LDP) ? params[imm8[1:0]]  :
                                                 alu_out[i]; 
            assign rd_val[i] = out;
        end
    endgenerate

endmodule
