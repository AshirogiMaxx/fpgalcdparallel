// =============================================================================
// Module:  ili9341_init_rom
// Target:  Xilinx Spartan-3A (Verilog-2001 / ISE 14.7 XST compatible)
//
// Description:
//   Compact initialization sequence ROM for the ILI9341 320x240 TFT LCD
//   configured in 8-bit 8080 parallel mode, 16-bit RGB565 pixel format,
//   landscape orientation (320 wide x 240 tall, MADCTL = 0x28).
//
//   Entry format (10 bits): { op[1:0], payload[7:0] }
//     2'b00 = OP_CMD   : Write command byte (RS = 0)
//     2'b01 = OP_DATA  : Write parameter/data byte (RS = 1)
//     2'b10 = OP_DELAY : Wait `payload` milliseconds
//     2'b11 = OP_END   : End of initialization sequence
// =============================================================================
`timescale 1ns / 1ps

module ili9341_init_rom (
    input  wire       clk,
    input  wire [6:0] addr,
    output reg  [9:0] entry
);

    localparam [1:0] OP_CMD   = 2'b00;
    localparam [1:0] OP_DATA  = 2'b01;
    localparam [1:0] OP_DELAY = 2'b10;
    localparam [1:0] OP_END   = 2'b11;

    always @(posedge clk) begin
        case (addr)
            // Software Reset + 150 ms delay
            7'd0:  entry <= {OP_CMD,   8'h01};
            7'd1:  entry <= {OP_DELAY, 8'd150};

            // Display OFF during configuration
            7'd2:  entry <= {OP_CMD,   8'h28};

            // Power Control B (0xCF)
            7'd3:  entry <= {OP_CMD,   8'hCF};
            7'd4:  entry <= {OP_DATA,  8'h00};
            7'd5:  entry <= {OP_DATA,  8'hC1};
            7'd6:  entry <= {OP_DATA,  8'h30};

            // Power On Sequence Control (0xED)
            7'd7:  entry <= {OP_CMD,   8'hED};
            7'd8:  entry <= {OP_DATA,  8'h64};
            7'd9:  entry <= {OP_DATA,  8'h03};
            7'd10: entry <= {OP_DATA,  8'h12};
            7'd11: entry <= {OP_DATA,  8'h81};

            // Driver Timing Control A (0xE8)
            7'd12: entry <= {OP_CMD,   8'hE8};
            7'd13: entry <= {OP_DATA,  8'h85};
            7'd14: entry <= {OP_DATA,  8'h00};
            7'd15: entry <= {OP_DATA,  8'h78};

            // Power Control A (0xCB)
            7'd16: entry <= {OP_CMD,   8'hCB};
            7'd17: entry <= {OP_DATA,  8'h39};
            7'd18: entry <= {OP_DATA,  8'h2C};
            7'd19: entry <= {OP_DATA,  8'h00};
            7'd20: entry <= {OP_DATA,  8'h34};
            7'd21: entry <= {OP_DATA,  8'h02};

            // Pump Ratio Control (0xF7)
            7'd22: entry <= {OP_CMD,   8'hF7};
            7'd23: entry <= {OP_DATA,  8'h20};

            // Driver Timing Control B (0xEA)
            7'd24: entry <= {OP_CMD,   8'hEA};
            7'd25: entry <= {OP_DATA,  8'h00};
            7'd26: entry <= {OP_DATA,  8'h00};

            // Power Control 1 (0xC0): VRH = 4.60V
            7'd27: entry <= {OP_CMD,   8'hC0};
            7'd28: entry <= {OP_DATA,  8'h23};

            // Power Control 2 (0xC1)
            7'd29: entry <= {OP_CMD,   8'hC1};
            7'd30: entry <= {OP_DATA,  8'h10};

            // VCOM Control 1 (0xC5)
            7'd31: entry <= {OP_CMD,   8'hC5};
            7'd32: entry <= {OP_DATA,  8'h3E};
            7'd33: entry <= {OP_DATA,  8'h28};

            // VCOM Control 2 (0xC7)
            7'd34: entry <= {OP_CMD,   8'hC7};
            7'd35: entry <= {OP_DATA,  8'h86};

            // Memory Access Control (0x36):
            //   0x28 = Landscape 320x240 (MV=1, BGR=1)
            //   (Change to 0xE8 to rotate 180 degrees if mounted upside-down)
            7'd36: entry <= {OP_CMD,   8'h36};
            7'd37: entry <= {OP_DATA,  8'h28};

            // Pixel Format Set (0x3A): 16-bit/pixel RGB565
            7'd38: entry <= {OP_CMD,   8'h3A};
            7'd39: entry <= {OP_DATA,  8'h55};

            // Frame Rate Control (0xB1): 79 Hz
            7'd40: entry <= {OP_CMD,   8'hB1};
            7'd41: entry <= {OP_DATA,  8'h00};
            7'd42: entry <= {OP_DATA,  8'h18};

            // Display Function Control (0xB6)
            7'd43: entry <= {OP_CMD,   8'hB6};
            7'd44: entry <= {OP_DATA,  8'h08};
            7'd45: entry <= {OP_DATA,  8'h82};
            7'd46: entry <= {OP_DATA,  8'h27};

            // 3Gamma Function Disable (0xF2)
            7'd47: entry <= {OP_CMD,   8'hF2};
            7'd48: entry <= {OP_DATA,  8'h00};

            // Gamma Curve Selected (0x26)
            7'd49: entry <= {OP_CMD,   8'h26};
            7'd50: entry <= {OP_DATA,  8'h01};

            // Positive Gamma Correction (0xE0)
            7'd51: entry <= {OP_CMD,   8'hE0};
            7'd52: entry <= {OP_DATA,  8'h0F};
            7'd53: entry <= {OP_DATA,  8'h31};
            7'd54: entry <= {OP_DATA,  8'h2B};
            7'd55: entry <= {OP_DATA,  8'h0C};
            7'd56: entry <= {OP_DATA,  8'h0E};
            7'd57: entry <= {OP_DATA,  8'h08};
            7'd58: entry <= {OP_DATA,  8'h4E};
            7'd59: entry <= {OP_DATA,  8'hF1};
            7'd60: entry <= {OP_DATA,  8'h37};
            7'd61: entry <= {OP_DATA,  8'h07};
            7'd62: entry <= {OP_DATA,  8'h10};
            7'd63: entry <= {OP_DATA,  8'h03};
            7'd64: entry <= {OP_DATA,  8'h0E};
            7'd65: entry <= {OP_DATA,  8'h09};
            7'd66: entry <= {OP_DATA,  8'h00};

            // Negative Gamma Correction (0xE1)
            7'd67: entry <= {OP_CMD,   8'hE1};
            7'd68: entry <= {OP_DATA,  8'h00};
            7'd69: entry <= {OP_DATA,  8'h0E};
            7'd70: entry <= {OP_DATA,  8'h14};
            7'd71: entry <= {OP_DATA,  8'h03};
            7'd72: entry <= {OP_DATA,  8'h11};
            7'd73: entry <= {OP_DATA,  8'h07};
            7'd74: entry <= {OP_DATA,  8'h31};
            7'd75: entry <= {OP_DATA,  8'hC1};
            7'd76: entry <= {OP_DATA,  8'h48};
            7'd77: entry <= {OP_DATA,  8'h08};
            7'd78: entry <= {OP_DATA,  8'h0F};
            7'd79: entry <= {OP_DATA,  8'h0C};
            7'd80: entry <= {OP_DATA,  8'h31};
            7'd81: entry <= {OP_DATA,  8'h36};
            7'd82: entry <= {OP_DATA,  8'h0F};

            // Exit Sleep (0x11) + 150 ms delay
            7'd83: entry <= {OP_CMD,   8'h11};
            7'd84: entry <= {OP_DELAY, 8'd150};

            // Display ON (0x29) + 20 ms delay
            7'd85: entry <= {OP_CMD,   8'h29};
            7'd86: entry <= {OP_DELAY, 8'd20};

            // End of Init Sequence
            default: entry <= {OP_END, 8'h00};
        endcase
    end

endmodule
