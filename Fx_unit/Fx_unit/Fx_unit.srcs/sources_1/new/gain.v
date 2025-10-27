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
    input clk,
    input sample,
    input signed [15:0] audio_in,
    input signed [15:0] gain,
    output reg signed [15:0] audio_out
    );
    reg signed [31:0] product;
    reg signed [31:0] multiply;

    always @ (posedge clk) begin
        if (sample) begin
            product <= audio_in * gain;
            multiply <= product >>> 15;
            audio_out <= (multiply > 32767) ? 16'sh7FFF : (multiply < -32768) ? 16'sh8000 : multiply[15:0];
        end
    end
endmodule
