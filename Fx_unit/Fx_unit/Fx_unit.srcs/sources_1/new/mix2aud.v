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
    input  sample,
    input  signed [15:0] a,
    input  signed [15:0] b,
    input [15:0] mix,       // 0..0x7FFF (Q1.15)
    output reg signed [15:0] audio_out
);
    localparam signed [15:0] ONE = 16'sh7FFF;


    wire signed [15:0] wA = ONE - $signed(mix); // 1 - mix
    wire signed [15:0] wB = $signed(mix);       // mix

    // 16x16 -> Q1.15 product
    function automatic signed [31:0] multiply (input signed [15:0] A, input signed [15:0] B);
        reg signed [31:0] product;
        begin
            product  = A * B;          // 32-bit signed
            multiply = product >>> 15; // back to Q1.15
        end
    endfunction

    reg signed [31:0] s; // accumulator in Q1.15 (wider for headroom)

    always @(posedge clk) begin
        if (sample) begin
            // crossfade: a*(1-mix) + b*mix
            s <= multiply(a, wA) + multiply(b, wB);

            // Optional rounding to nearest before truncation:
            // s = s + 32'sd1; // (if you had kept more frac bits)

            // Saturate to 16-bit signed
            if (s > 32'sd32767)       audio_out <= 16'sh7FFF;
            else if (s < -32'sd32768) audio_out <= 16'sh8000;
            else                      audio_out <= s[15:0]; // truncate Q1.15
        end
    end
endmodule

