// =============================================================================
// Module:  elbert_v2_blinky
// Board:   Numato Lab Elbert V2 (Xilinx Spartan-3A XC3S50A-4TQ144C)
// Clock:   12 MHz onboard oscillator (Pin P129)
//
// Description:
//   Starter verification example for the Elbert V2 FPGA board.
//   - Push button SW1 (P80, active-low) resets the counter.
//   - DIP Switch 8 (P70, active-low):
//       OFF (high): Runs an 8-bit LED binary counter (~2 Hz) so you can
//                   confirm the 12 MHz clock and bitstream programming work.
//       ON  (low):  Directly mirrors DIP Switches 1..8 onto LEDs 0..7
//                   (ON = LED lit) to verify switch inputs.
// =============================================================================
`timescale 1ns / 1ps

module elbert_v2_blinky #(
    // 12,000,000 Hz / 6,000,000 = 2 Hz tick rate
    parameter integer TICK_DIV = 6000000
) (
    input  wire       clk_12m,    // 12 MHz system clock (P129)
    input  wire       btn_rst_n,  // Push button SW1 (P80, active-low, PULLUP)
    input  wire [7:0] dip_sw_n,   // 8-way DIP switch (active-low, PULLUP)
    output reg  [7:0] led         // 8 onboard LEDs (active-high)
);

    // Synchronize active-low reset button to clk_12m
    reg [1:0] rst_sync;
    wire      rst_n = rst_sync[1];

    always @(posedge clk_12m) begin
        rst_sync <= {rst_sync[0], btn_rst_n};
    end

    // Convert active-low DIP switches to active-high logic (1 = switch ON)
    wire [7:0] dip_sw = ~dip_sw_n;

    // Clock divider for ~2 Hz visible LED counter
    reg [22:0] div_cnt;
    reg [7:0]  led_cnt;

    always @(posedge clk_12m) begin
        if (!rst_n) begin
            div_cnt <= 23'd0;
            led_cnt <= 8'd0;
        end else begin
            if (div_cnt == (TICK_DIV - 1)) begin
                div_cnt <= 23'd0;
                led_cnt <= led_cnt + 8'd1;
            end else begin
                div_cnt <= div_cnt + 23'd1;
            end
        end
    end

    // Output multiplexer: DIP[7] selects switch-mirror vs. counter mode
    always @(posedge clk_12m) begin
        if (!rst_n) begin
            led <= 8'h00;
        end else if (dip_sw[7]) begin
            led <= dip_sw;
        end else begin
            led <= led_cnt;
        end
    end

endmodule
