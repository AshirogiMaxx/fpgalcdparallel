// =============================================================================
// Module:  ili9341_bus
// Target:  Xilinx Spartan-3A (Verilog-2001 / ISE 14.7 XST compatible)
//
// Description:
//   8-bit 8080-I parallel write interface for the ILI9341 TFT controller.
//   Write-only (lcd_rd_n is held HIGH permanently to prevent bus contention
//   with 5V/3.3V level-shifted Arduino Mega shields).
//
//   Timing at 12 MHz (83.33 ns clock period):
//     - Setup (data/RS valid before WR_N falls):  83.3 ns  (spec >= 0 ns)
//     - WR_N low pulse width:                     83.3 ns  (spec >= 15 ns)
//     - Data setup before WR_N rising edge:      166.7 ns  (spec >= 10 ns)
//     - Data hold after WR_N rising edge:         83.3 ns  (spec >= 10 ns)
//     - WR_N high pulse width (with registered controller): 250.0 ns (spec >= 15 ns)
//     - Effective throughput: 4 clocks/byte = 3 MB/s (~19.5 FPS @ 320x240 RGB565)
// =============================================================================
`timescale 1ns / 1ps

module ili9341_bus (
    input  wire       clk,
    input  wire       rst_n,

    // Handshake interface
    input  wire       start,        // Pulse high for 1 cycle when ready == 1
    input  wire       is_data,      // 0 = Command (RS=0), 1 = Data (RS=1)
    input  wire [7:0] tx_byte,      // 8-bit command or data payload
    input  wire       keep_cs_low,  // 1 = keep CS_N asserted while idle
    output wire       ready,        // 1 = ready to accept a new byte

    // ILI9341 8080-I 8-bit parallel pins (all registered, glitch-free)
    output reg        lcd_cs_n,
    output reg        lcd_rs,
    output reg        lcd_wr_n,
    output wire       lcd_rd_n,
    output reg  [7:0] lcd_d
);

    localparam [1:0] ST_IDLE    = 2'd0;
    localparam [1:0] ST_WR_LOW  = 2'd1;
    localparam [1:0] ST_WR_HIGH = 2'd2;

    reg [1:0] state;

    // Permanently HIGH: display never drives the parallel data bus
    assign lcd_rd_n = 1'b1;
    assign ready    = (state == ST_IDLE);

    always @(posedge clk) begin
        if (!rst_n) begin
            state    <= ST_IDLE;
            lcd_cs_n <= 1'b1;
            lcd_rs   <= 1'b1;
            lcd_wr_n <= 1'b1;
            lcd_d    <= 8'h00;
        end else begin
            case (state)
                ST_IDLE: begin
                    lcd_wr_n <= 1'b1;
                    if (start) begin
                        lcd_cs_n <= 1'b0;
                        lcd_rs   <= is_data;
                        lcd_d    <= tx_byte;
                        state    <= ST_WR_LOW;
                    end else begin
                        lcd_cs_n <= ~keep_cs_low;
                    end
                end

                ST_WR_LOW: begin
                    // Drive WR_N low after 1 full clock of data/RS setup
                    lcd_wr_n <= 1'b0;
                    state    <= ST_WR_HIGH;
                end

                ST_WR_HIGH: begin
                    // Rising edge of WR_N latches byte into ILI9341;
                    // data & RS remain unchanged through the following cycle
                    lcd_wr_n <= 1'b1;
                    state    <= ST_IDLE;
                end

                default: begin
                    state    <= ST_IDLE;
                    lcd_wr_n <= 1'b1;
                    lcd_cs_n <= 1'b1;
                end
            endcase
        end
    end

endmodule
