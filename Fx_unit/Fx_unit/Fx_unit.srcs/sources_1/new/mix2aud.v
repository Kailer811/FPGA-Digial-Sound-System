`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2025 11:07:22 AM
// Design Name: 
// Module Name: mix2aud
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module mix2aud(
    input  clk,
    input  sample,                // 1-cycle strobe @ fs
    input  signed [15:0] a,       // dry  (Q1.15)
    input  signed [15:0] b,       // wet  (Q1.15)
    input         [15:0] mix,     // 0..0x7FFF (Q1.15)
    output reg signed [15:0] audio_out
);
    localparam signed [15:0] ONE = 16'sh7FFF;   // ~1.0 in Q1.15

    // Weights
    wire signed [15:0] wA = ONE - $signed(mix); // 1 - mix
    wire signed [15:0] wB = $signed(mix);       // mix

    // --- Multiplies in DSP48s ---
    (* use_dsp = "yes" *) wire signed [31:0] prodA = a * wA;  // 16x16 -> 32
    (* use_dsp = "yes" *) wire signed [31:0] prodB = b * wB;

    // Round-to-nearest, then bring back to Q1.15
    wire signed [31:0] a_q15 = (prodA + 32'sd16384) >>> 15;   // +2^14
    wire signed [31:0] b_q15 = (prodB + 32'sd16384) >>> 15;

    // Sum (still Q1.15 in 32-bit container)
    wire signed [31:0] sum32 = a_q15 + b_q15;

    // Saturate to 16-bit
    wire signed [15:0] sat16 =
        (sum32 > 32'sd32767)  ? 16'sh7FFF :
        (sum32 < -32'sd32768) ? 16'sh8000 :
                                 sum32[15:0];

    always @(posedge clk) begin
        if (sample) begin
            audio_out <= sat16;
        end
    end
endmodule


