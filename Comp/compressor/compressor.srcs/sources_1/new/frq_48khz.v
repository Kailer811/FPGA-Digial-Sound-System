`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2025 09:22:07 AM
// Design Name: 
// Module Name: frq_48khz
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


module frq_48khz(
    input CLOCK,
    output reg valid = 0
    );
    reg [12:0] count = 0;
    always @(posedge CLOCK) begin
        count = count == 2083 ?  0 : count + 1;
        valid = count == 2083 ? 1 : 0;
    end
endmodule
