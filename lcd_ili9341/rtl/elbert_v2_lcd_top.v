// =============================================================================
// Module:  elbert_v2_lcd_top
// Board:   Numato Lab Elbert V2 (Xilinx Spartan-3A XC3S50A-4TQ144C)
// Display: Elecrow 2.8" 320x240 TFT Touch Shield (ILI9341, 8-bit parallel)
//
// Description:
//   Top-level FPGA design driving the Elecrow 2.8" ILI9341 display directly
//   over its 8-bit 8080 parallel bus from Elbert V2 Headers P1 and P2.
//
//   Controls:
//     - Push Button SW1 (P80): Reset & re-initialize LCD
//     - DIP Switches 1..3 (P58, P59, P60): Select test pattern (0..7)
//
//   Status LEDs:
//     - led[0]   : ~1 Hz FPGA heartbeat
//     - led[1]   : 1 = ILI9341 initialization complete
//     - led[2]   : Toggles once per full 320x240 frame (~26 Hz)
//     - led[5:3] : Active pattern_sel[2:0]
//     - led[7:6] : Controller phase (01=HW Reset, 10=Init ROM, 11=Streaming)
// =============================================================================
`timescale 1ns / 1ps

module elbert_v2_lcd_top #(
    parameter integer CLK_FREQ_HZ = 12000000,
    parameter integer SCREEN_W    = 320,
    parameter integer SCREEN_H    = 240,
    parameter integer SIM_FAST    = 0
) (
    input  wire       clk_12m,      // 12 MHz onboard clock (P129)
    input  wire       btn_rst_n,    // Push button SW1 (P80, active-low)
    input  wire [2:0] dip_sw_n,     // DIP switches 1..3 (P58..P60, active-low)
    output wire [7:0] led,          // 8 onboard status LEDs

    // Elecrow 2.8" ILI9341 8-bit Parallel Interface
    output wire [7:0] lcd_d,        // Header P1 pins 1..8 -> LCD_D0..LCD_D7
    output wire       lcd_cs_n,     // Header P2 pin 1     -> LCD_CS
    output wire       lcd_rs,       // Header P2 pin 2     -> LCD_RS (LCD_CD)
    output wire       lcd_wr_n,     // Header P2 pin 3     -> LCD_WR
    output wire       lcd_rd_n,     // Header P2 pin 4     -> LCD_RD (held HIGH)
    output wire       lcd_rst_n     // Header P2 pin 5     -> LCD_RST
);

    // Power-on reset + push-button reset synchronizer
    reg [3:0] por_cnt = 4'd0;
    reg [1:0] btn_sync = 2'b11;
    wire      por_done = (por_cnt == 4'hF);

    always @(posedge clk_12m) begin
        if (!por_done) begin
            por_cnt <= por_cnt + 4'd1;
        end
        btn_sync <= {btn_sync[0], btn_rst_n};
    end

    wire sys_rst_n = por_done & btn_sync[1];

    // Synchronize active-low DIP switches and invert to active-high pattern_sel
    reg [2:0] dip_sync1;
    reg [2:0] dip_sync2;

    always @(posedge clk_12m) begin
        dip_sync1 <= ~dip_sw_n;
        dip_sync2 <= dip_sync1;
    end

    // ~1 Hz heartbeat LED
    reg [23:0] hb_cnt;
    always @(posedge clk_12m) begin
        if (!sys_rst_n) begin
            hb_cnt <= 24'd0;
        end else begin
            hb_cnt <= hb_cnt + 24'd1;
        end
    end

    wire       init_done;
    wire       frame_toggle;
    wire [1:0] phase_status;

    ili9341_controller #(
        .CLK_FREQ_HZ (CLK_FREQ_HZ),
        .SCREEN_W    (SCREEN_W),
        .SCREEN_H    (SCREEN_H),
        .SIM_FAST    (SIM_FAST)
    ) u_lcd_ctrl (
        .clk          (clk_12m),
        .rst_n        (sys_rst_n),
        .pattern_sel  (dip_sync2),
        .init_done    (init_done),
        .frame_toggle (frame_toggle),
        .phase_status (phase_status),
        .lcd_cs_n     (lcd_cs_n),
        .lcd_rs       (lcd_rs),
        .lcd_wr_n     (lcd_wr_n),
        .lcd_rd_n     (lcd_rd_n),
        .lcd_rst_n    (lcd_rst_n),
        .lcd_d        (lcd_d)
    );

    assign led[0]   = hb_cnt[23];
    assign led[1]   = init_done;
    assign led[2]   = frame_toggle;
    assign led[5:3] = dip_sync2;
    assign led[7:6] = phase_status;

endmodule
