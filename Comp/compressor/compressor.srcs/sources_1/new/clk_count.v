`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/06/2025 03:13:49 PM
// Design Name: 
// Module Name: clk_count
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


module clk_count(
input clk,
input rst,
output reg[3:0] count = 0
    );
    wire clk_500;
    Clk_500Hz ck (clk,rst,clk_500);
    always @ (posedge clk_500) begin 
        
        count <= count == 4 ? 0 : count + 1 ;
        
    end
endmodule
