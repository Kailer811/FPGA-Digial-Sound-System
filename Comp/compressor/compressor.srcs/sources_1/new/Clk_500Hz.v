`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/06/2025 03:17:31 PM
// Design Name: 
// Module Name: Clk_500Hz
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


module Clk_500Hz(
input clk,
input rst,
output reg clk_500 = 0
    );
    reg [21:0] count = 0;
    always @ (posedge clk) begin
        count <= count == 100000 ? 0 : count + 1 ;
        if (count == 0) begin
            clk_500 <= ~clk_500; 
        end
    end
    
endmodule
