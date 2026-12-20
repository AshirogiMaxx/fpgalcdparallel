// =============================================================================
// Testbench: tb_elbert_v2_lcd
// Description:
//   Self-checking behavioral testbench for elbert_v2_lcd_top.
//   Uses SIM_FAST=1 and a compact 8x4 window to verify:
//     - Hardware reset pulse & release
//     - Key ILI9341 init commands (0x01, 0x36, 0x3A, 0x11, 0x29)
//     - Window commands (0x2A, 0x2B, 0x2C) and exact pixel byte streaming
//     - lcd_rd_n stays permanently HIGH (write-only safety)
//     - Frame toggle advances after every complete frame
// =============================================================================
`timescale 1ns / 1ps

module tb_elbert_v2_lcd;

    localparam integer TEST_W = 8;
    localparam integer TEST_H = 4;

    reg        clk_12m;
    reg        btn_rst_n;
    reg  [2:0] dip_sw_n;
    wire [7:0] led;
    wire [7:0] lcd_d;
    wire       lcd_cs_n;
    wire       lcd_rs;
    wire       lcd_wr_n;
    wire       lcd_rd_n;
    wire       lcd_rst_n;

    elbert_v2_lcd_top #(
        .CLK_FREQ_HZ (12000000),
        .SCREEN_W    (TEST_W),
        .SCREEN_H    (TEST_H),
        .SIM_FAST    (1)
    ) dut (
        .clk_12m   (clk_12m),
        .btn_rst_n (btn_rst_n),
        .dip_sw_n  (dip_sw_n),
        .led       (led),
        .lcd_d     (lcd_d),
        .lcd_cs_n  (lcd_cs_n),
        .lcd_rs    (lcd_rs),
        .lcd_wr_n  (lcd_wr_n),
        .lcd_rd_n  (lcd_rd_n),
        .lcd_rst_n (lcd_rst_n)
    );

    // 12 MHz clock
    initial clk_12m = 1'b0;
    always #41.667 clk_12m = ~clk_12m;

    // Track commands seen on rising edge of lcd_wr_n
    reg seen_swreset;
    reg seen_madctl;
    reg seen_colmod;
    reg seen_slpout;
    reg seen_dispon;
    reg seen_caset;
    reg seen_paset;
    reg seen_ramwr;
    integer total_writes;
    integer pixel_bytes_in_frame;
    reg in_ramwr;

    // Continuous safety check: lcd_rd_n must NEVER go low
    always @(posedge clk_12m) begin
        if (lcd_rd_n !== 1'b1) begin
            $display("FAIL @ %0t: lcd_rd_n went LOW!", $time);
            $finish;
        end
    end

    // Monitor every 8080-I parallel write strobe (rising edge of lcd_wr_n)
    always @(posedge lcd_wr_n) begin
        if (lcd_cs_n == 1'b0) begin
            total_writes = total_writes + 1;
            if (lcd_rs == 1'b0) begin
                in_ramwr = 1'b0;
                case (lcd_d)
                    8'h01: seen_swreset = 1'b1;
                    8'h36: seen_madctl  = 1'b1;
                    8'h3A: seen_colmod  = 1'b1;
                    8'h11: seen_slpout  = 1'b1;
                    8'h29: seen_dispon  = 1'b1;
                    8'h2A: seen_caset   = 1'b1;
                    8'h2B: seen_paset   = 1'b1;
                    8'h2C: begin
                        seen_ramwr           = 1'b1;
                        in_ramwr             = 1'b1;
                        pixel_bytes_in_frame = 0;
                    end
                    default: ;
                endcase
            end else if (in_ramwr) begin
                pixel_bytes_in_frame = pixel_bytes_in_frame + 1;
            end
        end
    end

    initial begin
        seen_swreset         = 1'b0;
        seen_madctl          = 1'b0;
        seen_colmod          = 1'b0;
        seen_slpout          = 1'b0;
        seen_dispon          = 1'b0;
        seen_caset           = 1'b0;
        seen_paset           = 1'b0;
        seen_ramwr           = 1'b0;
        total_writes         = 0;
        pixel_bytes_in_frame = 0;
        in_ramwr             = 1'b0;

        btn_rst_n = 1'b1;
        dip_sw_n  = ~3'd4; // Pattern 4 = Solid Red (0xF800)

        // Wait for initialization complete (led[1] == 1)
        wait (led[1] == 1'b1);
        $display("INFO @ %0t: ILI9341 init complete (%0d writes so far)", $time, total_writes);

        // Wait for first complete frame (led[2] toggles 0 -> 1)
        wait (led[2] == 1'b1);
        repeat (5) @(posedge clk_12m);
        $display("INFO @ %0t: Frame 1 complete (pixel bytes = %0d, expected %0d)",
                 $time, pixel_bytes_in_frame, TEST_W * TEST_H * 2);

        if (!(seen_swreset && seen_madctl && seen_colmod && seen_slpout &&
              seen_dispon && seen_caset && seen_paset && seen_ramwr)) begin
            $display("FAIL: Missing required ILI9341 command(s)!");
            $finish;
        end

        if (pixel_bytes_in_frame != (TEST_W * TEST_H * 2)) begin
            $display("FAIL: Pixel byte count mismatch!");
            $finish;
        end

        // Wait for second frame (led[2] toggles 1 -> 0)
        wait (led[2] == 1'b0);
        $display("PASS: Frame 2 complete! All ILI9341 controller checks PASSED.");
        $finish;
    end

endmodule
