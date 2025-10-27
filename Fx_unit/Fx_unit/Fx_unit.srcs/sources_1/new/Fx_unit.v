`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/16/2025 10:46:31 PM
// Design Name: 
// Module Name: Fx_unit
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


module Fx_unit(
    input clk, rst, new_data,
    input [11:0] audio_in,
    output [11:0] audio_out
    );

    // 12-bit unsigned -> signed, then up-scale to 16-bit
    wire signed [15:0] dry = $signed({1'b0, audio_in}) - 13'sd2048;

    // wire [31:0] gained_aud;
    // gain fx_gain (clk, sample, signed_aud, gain, gained_out);
    wire signed [15:0] pre_in, wet, fb_mul, fb_sum, audio_fx;
    predelay P (.clk(clk), .sample(new_data), .audio_in(dry), .len(720), .audio_out(pre_in));
    gain G(.clk(clk), .sample(new_data), .audio_in(wet), .gain(16'sh6666), .audio_out(fb_mul));
    assign fb_sum = pre_in + fb_mul;
    delay #(.DEPTH(96000)) D (.clk(clk), .sample(new_data), .audio_in(fb_sum), .audio_out(wet));
    mix2aud M (.clk(clk), .sample(new_data), .a(dry), .b(wet), .mix(16'h7FFF), .audio_out(audio_fx));
    // mix2aud M (.clk(clk), .sample(new_data), .a(signed_aud), .b(wet), .mix(0), .audio_out(audio_fx));

    // wire [12:0] audio_fx_unsigned;
    // assign audio_fx_unsigned = (audio_fx >>> 4) + 2048;
    // assign audio_out = (audio_fx_unsigned) ? 12'h7FFF : audio_fx_unsigned[11:0];
    wire signed [16:0] temp = audio_fx + 17'sd2048;
    assign audio_out = (audio_fx > 2047) ? 12'hFFF : 
                       (audio_fx < -2048) ? 0 :
                        temp[11:0];



endmodule