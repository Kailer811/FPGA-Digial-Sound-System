`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/27/2025 12:46:09 PM
// Design Name: 
// Module Name: delay_fx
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


module delay_fx (
    input clk, new_data,
    input [11:0] audio_in,
    output [11:0] audio_out
);
    localparam signed [15:0] ONE = 16'h7FFF;
    // 12-bit unsigned -> signed, then up-scale to 16-bit
    wire signed [15:0] dry = $signed({1'b0, audio_in}) - 13'sd2048;
    wire signed [15:0] wet, fb_mul, fb_sum, audio_delay, audio_fx;
    gain G (.clk(clk), .sample(new_data), .audio_in(wet), .gain(16'h5000), .audio_out(fb_mul));
    assign fb_sum = dry + fb_mul;
    delay #(.DEPTH(96000)) D(.clk(clk), .sample(new_data), .audio_in(fb_sum), .audio_out(wet));
    mix2aud M(.clk(clk), .sample(new_data), .a(dry), .b(wet), .mix(16'h3000), .audio_out(audio_fx));

    wire signed [16:0] temp = audio_fx + 17'sd2048;
    assign audio_out = (audio_fx > 2047) ? 12'hFFF : 
                       (audio_fx < -2048) ? 0 :
                        temp[11:0];
endmodule
