// =============================================================================
// Module:  pattern_gen
// Target:  Xilinx Spartan-3A (Verilog-2001 / ISE 14.7 XST compatible)
//
// Description:
//   Zero-BRAM combinational RGB565 test pattern generator for a 320x240 LCD.
//   Selectable via Elbert V2 DIP switches 1..3 (pattern_sel[2:0]):
//     3'd0 : 8 vertical SMPTE-style color bars + 2 px white frame border
//     3'd1 : Animated scrolling rainbow/stripes + moving white cursor bar
//     3'd2 : 16x16 checkerboard (cyan / dark blue) with red border
//     3'd3 : Smooth RGB565 color gradient
//     3'd4 : Solid Red
//     3'd5 : Solid Green
//     3'd6 : Solid Blue
//     3'd7 : Solid White
// =============================================================================
`timescale 1ns / 1ps

module pattern_gen (
    input  wire [8:0]  x,           // 0..319
    input  wire [7:0]  y,           // 0..239
    input  wire [7:0]  frame_cnt,   // Increments every completed frame
    input  wire [2:0]  pattern_sel, // Selected test pattern
    output reg  [15:0] rgb565       // 16-bit RGB565 color output
);

    // Common RGB565 colors
    localparam [15:0] C_BLACK   = 16'h0000;
    localparam [15:0] C_WHITE   = 16'hFFFF;
    localparam [15:0] C_RED     = 16'hF800;
    localparam [15:0] C_GREEN   = 16'h07E0;
    localparam [15:0] C_BLUE    = 16'h001F;
    localparam [15:0] C_YELLOW  = 16'hFFE0;
    localparam [15:0] C_CYAN    = 16'h07FF;
    localparam [15:0] C_MAGENTA = 16'hF81F;
    localparam [15:0] C_NAVY    = 16'h000F;

    wire is_border = (x < 9'd2) || (x >= 9'd318) || (y < 8'd2) || (y >= 8'd238);

    // Animated horizontal coordinate
    wire [8:0] anim_x = x + {frame_cnt, 1'b0};
    wire [8:0] bar_pos = {1'b0, frame_cnt}; // 0..255 moving vertical bar

    // RGB gradient components
    wire [4:0] grad_r = x[8:4];
    wire [5:0] grad_g = y[7:2];
    wire [4:0] grad_b = x[7:3] ^ y[6:2];

    always @(*) begin
        case (pattern_sel)
            3'd0: begin
                // 8 vertical color bars (40 pixels each = 320 px) + white border
                if (is_border) begin
                    rgb565 = C_WHITE;
                end else if (x < 9'd40) begin
                    rgb565 = C_WHITE;
                end else if (x < 9'd80) begin
                    rgb565 = C_YELLOW;
                end else if (x < 9'd120) begin
                    rgb565 = C_CYAN;
                end else if (x < 9'd160) begin
                    rgb565 = C_GREEN;
                end else if (x < 9'd200) begin
                    rgb565 = C_MAGENTA;
                end else if (x < 9'd240) begin
                    rgb565 = C_RED;
                end else if (x < 9'd280) begin
                    rgb565 = C_BLUE;
                end else begin
                    rgb565 = C_BLACK;
                end
            end

            3'd1: begin
                // Animated scrolling bands + moving vertical white indicator
                if ((x >= bar_pos) && (x < (bar_pos + 9'd8))) begin
                    rgb565 = C_WHITE;
                end else begin
                    case (anim_x[7:5])
                        3'd0:    rgb565 = C_RED;
                        3'd1:    rgb565 = C_YELLOW;
                        3'd2:    rgb565 = C_GREEN;
                        3'd3:    rgb565 = C_CYAN;
                        3'd4:    rgb565 = C_BLUE;
                        3'd5:    rgb565 = C_MAGENTA;
                        3'd6:    rgb565 = {5'd31, 6'd32, 5'd0}; // Orange
                        default: rgb565 = C_NAVY;
                    endcase
                end
            end

            3'd2: begin
                // 16x16 checkerboard with red border
                if (is_border) begin
                    rgb565 = C_RED;
                end else if (x[4] ^ y[4]) begin
                    rgb565 = C_CYAN;
                end else begin
                    rgb565 = C_NAVY;
                end
            end

            3'd3: begin
                // Smooth RGB gradient
                rgb565 = {grad_r, grad_g, grad_b};
            end

            3'd4:    rgb565 = C_RED;
            3'd5:    rgb565 = C_GREEN;
            3'd6:    rgb565 = C_BLUE;
            default: rgb565 = C_WHITE;
        endcase
    end

endmodule
