`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2025 09:10:37 AM
// Design Name: 
// Module Name: Top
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


module Top(
    input CLOCK,
    input [12:0] ADC,
    output frequency,
    output amplitude
    );
    parameter tres_high = 1;
    parameter tres_low = 0;
    
    frq_48khz fa1 (CLOCK, sample_valid);
    wire sample_valid;
    always @ (posedge CLOCK) begin
        if (sample_valid) ;
    end 
endmodule
