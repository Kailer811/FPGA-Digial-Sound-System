`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/31/2025 12:24:20 PM
// Design Name: 
// Module Name: lowpass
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


module lowpass(
    input clk,
    input sample,
    input signed [15:0] in,
    input signed [15:0] alpha,
    output reg signed [15:0] out
    );
    wire signed [15:0] diff = in - out;

    (* use_dsp = "yes" *) wire signed [31:0] prod = diff * alpha;

    wire signed [15:0] delta = (prod + 32'sd16384) >>> 15;

    always @ (posedge clk) begin
        if (sample) out <= out + delta;
    end
endmodule
