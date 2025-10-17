`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/16/2025 10:23:37 PM
// Design Name: 
// Module Name: Fs_clk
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


module Fs_clk(
    input clk,
    output reg mod_clk
    );
    reg [10:0] counter;
    initial begin
        counter = 0;
        mod_clk = 0;
    end
    always @(posedge clk) begin
        counter = counter == 2000 ? 0 : counter + 1;
        mod_clk = counter == 2000 ? ~mod_clk : mod_clk;
    end
endmodule
