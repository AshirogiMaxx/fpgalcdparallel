`timescale 1ns / 1ps

module tb_elbert_v2_blinky;

    reg        clk_12m;
    reg        btn_rst_n;
    reg  [7:0] dip_sw_n;
    wire [7:0] led;

    // Fast tick divider for simulation
    elbert_v2_blinky #(
        .TICK_DIV(4)
    ) dut (
        .clk_12m   (clk_12m),
        .btn_rst_n (btn_rst_n),
        .dip_sw_n  (dip_sw_n),
        .led       (led)
    );

    // 12 MHz clock (~83.33 ns period)
    initial clk_12m = 1'b0;
    always #41.667 clk_12m = ~clk_12m;

    initial begin
        btn_rst_n = 1'b0;
        dip_sw_n  = 8'hFF; // All switches OFF

        repeat (5) @(posedge clk_12m);
        btn_rst_n = 1'b1;

        // Wait for counter to increment a few ticks
        repeat (20) @(posedge clk_12m);
        if (led == 8'h00) begin
            $display("FAIL: LED counter did not increment!");
            $finish;
        end
        $display("PASS: Counter mode LED = 0x%02h", led);

        // Enable DIP mirror mode (DIP[7] = ON => dip_sw_n[7] = 0)
        dip_sw_n = ~8'b1010_0101;
        repeat (3) @(posedge clk_12m);
        if (led !== 8'b1010_0101) begin
            $display("FAIL: DIP mirror mismatch, got 0x%02h", led);
            $finish;
        end
        $display("PASS: DIP mirror mode LED = 0x%02h", led);

        $display("ALL BLINKY TESTS PASSED.");
        $finish;
    end

endmodule
