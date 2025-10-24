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
    input clk,
    output audio,
    input Mic3_sclk,
    input Mic3_cs,
    input Mic3_miso
    );
    wire sample;
    wire spi_clk;
    wire reset = 0;
    wire [11:0] Mic3_aud;
    wire Mic3_new_data;
    Spi_clk fx_spi(clk, spi_clk);
    Fs_clk fx_fs(clk, sample);
    mic3 fx_mic(.clk (clk), .rst (rst), .ext_spi_clk (spi_clk),
                .SCLK (Mic3_sclk), .CS (Mic3_cs), .MISO (Mic3_miso),
                .read (sample), .audio (Mic3_aud), .new_data (Mic3_new_data));
    wire signed [15:0] signed_aud = ( $signed({1'b0, Mic3_aud}) - 16'sd2048 ) << 4;
    // wire [31:0] gained_aud;
    // gain fx_gain (clk, sample, signed_aud, gain, gained_out);
    wire signed [15:0] delay_aud, feedback, wet, audio_out;
    delay #(.DEPTH(15000)) D (.clk(clk), .sample(sample), .audio_in(signed_aud), .audio_out(delay_aud))
    gain G(.clk(clk), .sample(sample), .audio_in(feedback), .gain(16'h4000), .audio_out(wet));
    assign feedback = signed_aud + wet;
    mix2aud M (.clk(clk), .sample(sample), .a(signed_aud), .b(wet), .mix(16'h3333), .audio_out(audio_out));
    wire signed [11:0] dac_in;
    assign dac_in = audio_out >>> 4;


endmodule