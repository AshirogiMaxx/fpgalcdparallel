// =============================================================================
// Module:  ili9341_controller
// Target:  Xilinx Spartan-3A (Verilog-2001 / ISE 14.7 XST compatible)
//
// Description:
//   Complete ILI9341 TFT LCD controller state machine:
//     1. Hardware reset pulse (20 ms low, 150 ms recovery wait)
//     2. Plays back ili9341_init_rom initialization sequence
//     3. Continuously refreshes the full 320x240 screen using pattern_gen
//        (re-issues CASET/PASET/RAMWR every frame for automatic resync)
// =============================================================================
`timescale 1ns / 1ps

module ili9341_controller #(
    parameter integer CLK_FREQ_HZ = 12000000,
    parameter integer SCREEN_W    = 320,
    parameter integer SCREEN_H    = 240,
    parameter integer SIM_FAST    = 0
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [2:0] pattern_sel,

    // Status outputs for onboard LEDs
    output reg        init_done,
    output reg        frame_toggle,
    output wire [1:0] phase_status,

    // ILI9341 8-bit parallel LCD interface
    output wire       lcd_cs_n,
    output wire       lcd_rs,
    output wire       lcd_wr_n,
    output wire       lcd_rd_n,
    output reg        lcd_rst_n,
    output wire [7:0] lcd_d
);

    // 1 ms tick divider (shortened in simulation when SIM_FAST = 1)
    localparam integer MS_CYCLES = (SIM_FAST != 0) ? 4 : (CLK_FREQ_HZ / 1000);

    // End coordinates for CASET (0..SCREEN_W-1) and PASET (0..SCREEN_H-1)
    localparam [15:0] X_END = SCREEN_W - 1;
    localparam [15:0] Y_END = SCREEN_H - 1;

    // Init ROM opcodes
    localparam [1:0] OP_CMD   = 2'b00;
    localparam [1:0] OP_DATA  = 2'b01;
    localparam [1:0] OP_DELAY = 2'b10;
    localparam [1:0] OP_END   = 2'b11;

    // Controller FSM states
    localparam [3:0] S_HW_RST_LOW  = 4'd0;
    localparam [3:0] S_HW_RST_WAIT = 4'd1;
    localparam [3:0] S_INIT_FETCH  = 4'd2;
    localparam [3:0] S_INIT_EXEC   = 4'd3;
    localparam [3:0] S_INIT_DELAY  = 4'd4;
    localparam [3:0] S_WIN_SEND    = 4'd5;
    localparam [3:0] S_PIX_HI      = 4'd6;
    localparam [3:0] S_PIX_LO      = 4'd7;

    reg [3:0]  state;
    reg [13:0] ms_sub_cnt;
    reg [7:0]  ms_rem;

    // Init ROM signals
    reg  [6:0] rom_addr;
    wire [9:0] rom_entry;
    wire [1:0] rom_op   = rom_entry[9:8];
    wire [7:0] rom_data = rom_entry[7:0];

    ili9341_init_rom u_init_rom (
        .clk   (clk),
        .addr  (rom_addr),
        .entry (rom_entry)
    );

    // Window command sequence index (0..10)
    reg [3:0] win_idx;
    reg       win_is_data;
    reg [7:0] win_byte;

    always @(*) begin
        case (win_idx)
            4'd0:  begin win_is_data = 1'b0; win_byte = 8'h2A;        end // CASET
            4'd1:  begin win_is_data = 1'b1; win_byte = 8'h00;        end // X start H
            4'd2:  begin win_is_data = 1'b1; win_byte = 8'h00;        end // X start L
            4'd3:  begin win_is_data = 1'b1; win_byte = X_END[15:8];  end // X end H
            4'd4:  begin win_is_data = 1'b1; win_byte = X_END[7:0];   end // X end L
            4'd5:  begin win_is_data = 1'b0; win_byte = 8'h2B;        end // PASET
            4'd6:  begin win_is_data = 1'b1; win_byte = 8'h00;        end // Y start H
            4'd7:  begin win_is_data = 1'b1; win_byte = 8'h00;        end // Y start L
            4'd8:  begin win_is_data = 1'b1; win_byte = Y_END[15:8];  end // Y end H
            4'd9:  begin win_is_data = 1'b1; win_byte = Y_END[7:0];   end // Y end L
            default: begin win_is_data = 1'b0; win_byte = 8'h2C;      end // RAMWR
        endcase
    end

    // Pixel coordinates & pattern generator
    reg  [8:0]  pix_x;
    reg  [7:0]  pix_y;
    reg  [7:0]  frame_cnt;
    reg  [7:0]  pix_lo_buf;
    wire [15:0] pix_rgb565;

    pattern_gen u_pattern (
        .x           (pix_x),
        .y           (pix_y),
        .frame_cnt   (frame_cnt),
        .pattern_sel (pattern_sel),
        .rgb565      (pix_rgb565)
    );

    // Parallel bus writer interface
    reg        bus_start;
    reg        bus_is_data;
    reg  [7:0] bus_tx_byte;
    reg        bus_keep_cs;
    wire       bus_ready;

    ili9341_bus u_bus (
        .clk         (clk),
        .rst_n       (rst_n),
        .start       (bus_start),
        .is_data     (bus_is_data),
        .tx_byte     (bus_tx_byte),
        .keep_cs_low (bus_keep_cs),
        .ready       (bus_ready),
        .lcd_cs_n    (lcd_cs_n),
        .lcd_rs      (lcd_rs),
        .lcd_wr_n    (lcd_wr_n),
        .lcd_rd_n    (lcd_rd_n),
        .lcd_d       (lcd_d)
    );

    // 2-bit status indicator for debugging via onboard LEDs
    assign phase_status = (state == S_HW_RST_LOW || state == S_HW_RST_WAIT) ? 2'b01 :
                          (state == S_INIT_FETCH || state == S_INIT_EXEC || state == S_INIT_DELAY) ? 2'b10 :
                          2'b11;

    // Main controller FSM
    always @(posedge clk) begin
        if (!rst_n) begin
            state        <= S_HW_RST_LOW;
            lcd_rst_n    <= 1'b0;
            ms_sub_cnt   <= 14'd0;
            ms_rem       <= 8'd20;
            rom_addr     <= 7'd0;
            win_idx      <= 4'd0;
            pix_x        <= 9'd0;
            pix_y        <= 8'd0;
            frame_cnt    <= 8'd0;
            pix_lo_buf   <= 8'h00;
            init_done    <= 1'b0;
            frame_toggle <= 1'b0;
            bus_start    <= 1'b0;
            bus_is_data  <= 1'b0;
            bus_tx_byte  <= 8'h00;
            bus_keep_cs  <= 1'b0;
        end else begin
            // Default: single-cycle pulse for bus_start
            bus_start <= 1'b0;

            case (state)
                // -------------------------------------------------------------
                // Phase 1: Hardware Reset (20 ms LOW, then 150 ms HIGH)
                // -------------------------------------------------------------
                S_HW_RST_LOW: begin
                    lcd_rst_n   <= 1'b0;
                    bus_keep_cs <= 1'b0;
                    if (ms_rem == 8'd0) begin
                        lcd_rst_n  <= 1'b1;
                        ms_sub_cnt <= 14'd0;
                        ms_rem     <= 8'd150;
                        state      <= S_HW_RST_WAIT;
                    end else if (ms_sub_cnt == (MS_CYCLES - 1)) begin
                        ms_sub_cnt <= 14'd0;
                        ms_rem     <= ms_rem - 8'd1;
                    end else begin
                        ms_sub_cnt <= ms_sub_cnt + 14'd1;
                    end
                end

                S_HW_RST_WAIT: begin
                    lcd_rst_n <= 1'b1;
                    if (ms_rem == 8'd0) begin
                        rom_addr <= 7'd0;
                        state    <= S_INIT_FETCH;
                    end else if (ms_sub_cnt == (MS_CYCLES - 1)) begin
                        ms_sub_cnt <= 14'd0;
                        ms_rem     <= ms_rem - 8'd1;
                    end else begin
                        ms_sub_cnt <= ms_sub_cnt + 14'd1;
                    end
                end

                // -------------------------------------------------------------
                // Phase 2: Execute ILI9341 Initialization ROM
                // -------------------------------------------------------------
                S_INIT_FETCH: begin
                    // Wait 1 cycle for synchronous ROM read at rom_addr
                    bus_keep_cs <= 1'b1;
                    state       <= S_INIT_EXEC;
                end

                S_INIT_EXEC: begin
                    case (rom_op)
                        OP_CMD, OP_DATA: begin
                            if (bus_ready && !bus_start) begin
                                bus_start   <= 1'b1;
                                bus_is_data <= (rom_op == OP_DATA);
                                bus_tx_byte <= rom_data;
                                rom_addr    <= rom_addr + 7'd1;
                                state       <= S_INIT_FETCH;
                            end
                        end

                        OP_DELAY: begin
                            // Wait for previous byte write to finish before delaying
                            if (bus_ready && !bus_start) begin
                                ms_sub_cnt <= 14'd0;
                                ms_rem     <= rom_data;
                                rom_addr   <= rom_addr + 7'd1;
                                state      <= S_INIT_DELAY;
                            end
                        end

                        default: begin
                            // OP_END: Initialization complete -> start frame loop
                            if (bus_ready && !bus_start) begin
                                init_done <= 1'b1;
                                win_idx   <= 4'd0;
                                state     <= S_WIN_SEND;
                            end
                        end
                    endcase
                end

                S_INIT_DELAY: begin
                    if (ms_rem == 8'd0) begin
                        state <= S_INIT_FETCH;
                    end else if (ms_sub_cnt == (MS_CYCLES - 1)) begin
                        ms_sub_cnt <= 14'd0;
                        ms_rem     <= ms_rem - 8'd1;
                    end else begin
                        ms_sub_cnt <= ms_sub_cnt + 14'd1;
                    end
                end

                // -------------------------------------------------------------
                // Phase 3: Frame Window Setup (CASET + PASET + RAMWR)
                // -------------------------------------------------------------
                S_WIN_SEND: begin
                    bus_keep_cs <= 1'b1;
                    if (bus_ready && !bus_start) begin
                        bus_start   <= 1'b1;
                        bus_is_data <= win_is_data;
                        bus_tx_byte <= win_byte;
                        if (win_idx == 4'd10) begin
                            win_idx <= 4'd0;
                            pix_x   <= 9'd0;
                            pix_y   <= 8'd0;
                            state   <= S_PIX_HI;
                        end else begin
                            win_idx <= win_idx + 4'd1;
                        end
                    end
                end

                // -------------------------------------------------------------
                // Phase 4: Stream 320x240 RGB565 Pixels (2 bytes per pixel)
                // -------------------------------------------------------------
                S_PIX_HI: begin
                    if (bus_ready && !bus_start) begin
                        bus_start   <= 1'b1;
                        bus_is_data <= 1'b1;
                        bus_tx_byte <= pix_rgb565[15:8];
                        pix_lo_buf  <= pix_rgb565[7:0];
                        state       <= S_PIX_LO;
                    end
                end

                S_PIX_LO: begin
                    if (bus_ready && !bus_start) begin
                        bus_start   <= 1'b1;
                        bus_is_data <= 1'b1;
                        bus_tx_byte <= pix_lo_buf;

                        if (pix_x == (SCREEN_W - 1)) begin
                            pix_x <= 9'd0;
                            if (pix_y == (SCREEN_H - 1)) begin
                                pix_y        <= 8'd0;
                                frame_cnt    <= frame_cnt + 8'd1;
                                frame_toggle <= ~frame_toggle;
                                win_idx      <= 4'd0;
                                state        <= S_WIN_SEND;
                            end else begin
                                pix_y <= pix_y + 8'd1;
                                state <= S_PIX_HI;
                            end
                        end else begin
                            pix_x <= pix_x + 9'd1;
                            state <= S_PIX_HI;
                        end
                    end
                end

                default: begin
                    state <= S_HW_RST_LOW;
                end
            endcase
        end
    end

endmodule
