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
    wire signed [15:0] pre_in, wet_sum, audio_fx; 
    wire signed [15:0] wet0, wet_damp0, fb_mul0, fb_sum0, wet1, wet_damp1, fb_mul1, fb_sum1, wet2, wet_damp2, fb_mul2, fb_sum2; 
    wire signed [15:0] wet3, wet_damp3, fb_mul3, fb_sum3, wet4, wet_damp4, fb_mul4, fb_sum4, wet5, wet_damp5, fb_mul5, fb_sum5;

    predelay P (.clk(clk), .sample(new_data), .audio_in(dry), .len(720), .audio_out(pre_in));
    
    lowpass lp0 (.clk(clk), .sample(new_data), .in(wet0), .alpha(16'h3333), .out(wet_damp0));
    gain G0(.clk(clk), .sample(new_data), .audio_in(wet0), .gain(16'h7B37), .audio_out(fb_mul0));
    assign fb_sum0 = pre_in + fb_mul0;
    delay #(.DEPTH(1499)) D0 (.clk(clk), .sample(new_data), .audio_in(fb_sum0), .audio_out(wet0));
    lowpass lp1 (.clk(clk), .sample(new_data), .in(wet1), .alpha(16'h3333), .out(wet_damp1));
    gain G1(.clk(clk), .sample(new_data), .audio_in(wet1), .gain(16'h797D), .audio_out(fb_mul1));
    assign fb_sum1 = pre_in + fb_mul1;
    delay #(.DEPTH(1999)) D1 (.clk(clk), .sample(new_data), .audio_in(fb_sum1), .audio_out(wet1));
    lowpass lp2 (.clk(clk), .sample(new_data), .in(wet2), .alpha(16'h3333), .out(wet_damp2));
    gain G2(.clk(clk), .sample(new_data), .audio_in(wet2), .gain(16'h786E), .audio_out(fb_mul2));
    assign fb_sum2 = pre_in + fb_mul2;
    delay #(.DEPTH(2383)) D2 (.clk(clk), .sample(new_data), .audio_in(fb_sum2), .audio_out(wet2));
    lowpass lp3 (.clk(clk), .sample(new_data), .in(wet3), .alpha(16'h3333), .out(wet_damp3));
    gain G3(.clk(clk), .sample(new_data), .audio_in(wet3), .gain(16'h7735), .audio_out(fb_mul3));
    assign fb_sum3 = pre_in + fb_mul3;
    delay #(.DEPTH(2801)) D3 (.clk(clk), .sample(new_data), .audio_in(fb_sum3), .audio_out(wet3));
    lowpass lp4 (.clk(clk), .sample(new_data), .in(wet4), .alpha(16'h3333), .out(wet_damp4));
    gain G4(.clk(clk), .sample(new_data), .audio_in(wet4), .gain(16'h7600), .audio_out(fb_mul4));
    assign fb_sum4 = pre_in + fb_mul4;
    delay #(.DEPTH(3251)) D4 (.clk(clk), .sample(new_data), .audio_in(fb_sum4), .audio_out(wet4));
    lowpass lp5 (.clk(clk), .sample(new_data), .in(wet5), .alpha(16'h3333), .out(wet_damp5));
    gain G5(.clk(clk), .sample(new_data), .audio_in(wet5), .gain(16'h7580), .audio_out(fb_mul5));
    assign fb_sum5 = pre_in + fb_mul5;
    delay #(.DEPTH(3529)) D5 (.clk(clk), .sample(new_data), .audio_in(fb_sum5), .audio_out(wet5));

    wire signed [19:0] wet_sum_wide =
        $signed({wet0[15], wet0}) +  
        $signed({wet1[15], wet1}) +
        $signed({wet2[15], wet2}) +
        $signed({wet3[15], wet3}) +
        $signed({wet4[15], wet4}) +
        $signed({wet5[15], wet5});

    assign wet_sum = (wet_sum_wide > 20'sd32767) ? 16'sh7FFF :
                     (wet_sum_wide < -20'sd32768) ? 16'sh8000 : wet_sum_wide[15:0];    

    // gain G(.clk(clk), .sample(new_data), .audio_in(wet1), .gain(16'sh6666), .audio_out(fb_mul1));
    // assign fb_sum1 = pre_in + fb_mul1;
    // delay #(.DEPTH(48000)) D (.clk(clk), .sample(new_data), .audio_in(fb_sum1), .audio_out(wet1));

    mix2aud M (.clk(clk), .sample(new_data), .a(dry), .b(wet_sum), .mix(16'h1316), .audio_out(audio_fx));
    // mix2aud M (.clk(clk), .sample(new_data), .a(signed_aud), .b(wet), .mix(0), .audio_out(audio_fx));

    // wire [12:0] audio_fx_unsigned;
    // assign audio_fx_unsigned = (audio_fx >>> 4) + 2048;
    // assign audio_out = (audio_fx_unsigned) ? 12'h7FFF : audio_fx_unsigned[11:0];
    wire signed [16:0] temp = audio_fx + 17'sd2048;
    assign audio_out = (audio_fx > 2047) ? 12'hFFF : 
                       (audio_fx < -2048) ? 0 :
                        temp[11:0];



endmodule