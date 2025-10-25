`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2025 10:33:45 AM
// Design Name: 
// Module Name: delay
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

module delay(
    input clk,
    input sample,
    input signed [15:0] audio_in,
    output reg signed [15:0] delay
    );
    reg [$clog2(DEPTH)-1:0] w = 0;
    reg signed [15:0] ram [0:DEPTH-1];
    always @ (posedge clk) begin
        if (sample) begin
            y <= ram[w];
            ram[w] <= w;
            w <= (w==DEPTH-1) ? 0 : w+1;
        end
    end            
endmodule

