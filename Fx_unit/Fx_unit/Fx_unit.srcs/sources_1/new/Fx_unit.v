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
endmodule
