`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2025 09:50:29 AM
// Design Name: 
// Module Name: gain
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

module gain(
    input                clk,
    input                sample,
    input  signed [15:0] audio_in,
    input         [15:0] gain,
    output reg signed [15:0] audio_out
);
    (* use_dsp = "yes" *) wire signed [31:0] prod = audio_in * $signed(gain);
    always @(posedge clk) if (sample)
        audio_out <= (prod + 32'sd16384) >>> 15;
endmodule

