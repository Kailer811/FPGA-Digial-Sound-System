`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Digilent-style Utilities
// Engineer: Ryan-compatible version
//
// Create Date: 2025/10/24
// Design Name: SSD Utility
// Module Name: ssd_util
// Description:
//   Simple 4-digit seven-segment display driver for Basys3.
//   Converts 4-bit input nibbles into active-low segment patterns.
//
//   To use:
//     - Instantiate ssd_driver to display 4 digits.
//     - Provide 4 hex digits (or BCD) as input.
//
// Inputs/Outputs:
//   clk       - 100 MHz Basys3 clock
//   rst       - active-high reset
//   in0..in3  - 4-bit nibbles for each digit
//   an        - 4-bit anode outputs (active-low)
//   seg       - 7-bit segment outputs (active-low)
//   dp        - decimal point (active-low)
//
//////////////////////////////////////////////////////////////////////////////////

module ssd_util(
    input clk,
    input rst,
    input [3:0] in0, in1, in2, in3,
    output reg [3:0] an,
    output reg [6:0] seg,
    output reg dp
);
    reg [1:0] digit_sel;
    reg [3:0] curr_val;
    reg [16:0] refresh_count;

    // Refresh rate control (about 1 kHz digit scan)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            refresh_count <= 0;
            digit_sel <= 0;
        end else begin
            refresh_count <= refresh_count + 1;
            if (refresh_count == 100000) begin  // ~1ms at 100 MHz
                refresh_count <= 0;
                digit_sel <= digit_sel + 1;
            end
        end
    end

    // Choose which digit is active
    always @(*) begin
        case(digit_sel)
            2'b00: begin an = 4'b1110; curr_val = in0; end
            2'b01: begin an = 4'b1101; curr_val = in1; end
            2'b10: begin an = 4'b1011; curr_val = in2; end
            2'b11: begin an = 4'b0111; curr_val = in3; end
        endcase
    end

    // Seven-segment encoding (active low)
    always @(*) begin
        case(curr_val)
            4'h0: seg = 7'b1000000;
            4'h1: seg = 7'b1111001;
            4'h2: seg = 7'b0100100;
            4'h3: seg = 7'b0110000;
            4'h4: seg = 7'b0011001;
            4'h5: seg = 7'b0010010;
            4'h6: seg = 7'b0000010;
            4'h7: seg = 7'b1111000;
            4'h8: seg = 7'b0000000;
            4'h9: seg = 7'b0010000;
            4'hA: seg = 7'b0001000;
            4'hB: seg = 7'b0000011;
            4'hC: seg = 7'b1000110;
            4'hD: seg = 7'b0100001;
            4'hE: seg = 7'b0000110;
            4'hF: seg = 7'b0001110;
            default: seg = 7'b1111111; // all off
        endcase
    end

    // Decimal point off
    always @(*) begin
        dp = 1'b1;
    end
endmodule
