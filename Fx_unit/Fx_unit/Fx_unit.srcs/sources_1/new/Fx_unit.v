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
    wire signed [15:0] signed_aud = $signed({1'b0, audio_in}) - 13'sd2048;

    // wire [31:0] gained_aud;
    // gain fx_gain (clk, sample, signed_aud, gain, gained_out);
    wire signed [15:0] predelay_aud, delay_aud, feedback, wet, audio_fx;
    predelay P (.clk(clk), .sample(new_data), .audio_in(signed_aud), .len(720), .audio_out(predelay_aud));
    delay D (.clk(clk), .sample(new_data), .audio_in(predelay_aud), .DEPTH(96000), .audio_out(delay_aud));
    assign feedback = signed_aud + wet;
    gain G(.clk(clk), .sample(new_data), .audio_in(feedback), .gain(16'sh6666), .audio_out(wet));
    mix2aud M (.clk(clk), .sample(new_data), .a(signed_aud), .b(wet), .mix(16'h7FFF), .audio_out(audio_fx));
    // mix2aud M (.clk(clk), .sample(new_data), .a(signed_aud), .b(wet), .mix(0), .audio_out(audio_fx));

    // wire [12:0] audio_fx_unsigned;
    // assign audio_fx_unsigned = (audio_fx >>> 4) + 2048;
    // assign audio_out = (audio_fx_unsigned) ? 12'h7FFF : audio_fx_unsigned[11:0];
    wire signed [16:0] temp = audio_fx + 17'sd2048;
    assign audio_out = (audio_fx > 2047) ? 12'hFFF : 
                       (audio_fx < -2048) ? 0 :
                        temp[11:0];



endmodule