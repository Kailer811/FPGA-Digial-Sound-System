`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/25/2025 11:43:30 AM
// Design Name: 
// Module Name: amp2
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


module amp2(
    input clk,
    input rst,
    input [11:0] audio,
    // input MISO_mic, //P3
    // output CS_mic, //P1
    // output SPI_SCLK_mic, //P4
    output sync_dac, //P1
    output sclk_dac, //P4
    output sdata_dac,
    output sdata_dac2 //P2-3
    );
    wire update, new_data, sclkdac_en;

    assign sdata_dac2 = sdata_dac;

    da2AutoUpdate dacUpdater(clk,rst,sync_dac,update,2'd0,audio);
    da2 dac(clk, rst, sclk_dac, sdata_dac, sync_dac, sclkdac_en, 2'd0, audio, update);
    clkDiv25en sclkGEN(clk, rst, sclkdac_en, sclk_dac);
endmodule
