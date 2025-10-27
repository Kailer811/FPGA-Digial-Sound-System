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

module delay #(
// parameter DEPTH = 96000  // e.g. 1 second at 48 kHz
    )(
    input clk,
    input sample,
    input signed [15:0] audio_in,
    input [16:0] DEPTH,
    output reg signed [15:0] audio_out
    );
    reg [$clog2(DEPTH)-1:0] w = 0;
    reg signed [15:0] ram [0:DEPTH-1];

    always @(posedge clk) begin
        if (sample) begin
            audio_out <= ram[w];           // read old sample (delayed output)
            ram[w] <= audio_in;        // store new input sample
            w <= (w == DEPTH-1) ? 0 : w + 1; // increment pointer
        end
    end
endmodule


