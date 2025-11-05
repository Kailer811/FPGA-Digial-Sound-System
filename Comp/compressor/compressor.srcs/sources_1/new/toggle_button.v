`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/02/2025 04:10:30 PM
// Design Name: 
// Module Name: toggle_button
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


module toggle_button(
    input  wire clk,
    input  wire rst,
    input  wire btn,   // raw noisy button input
    output reg  state = 1'b0      // toggled output
);
    
    reg [15:0] counter = 0;
    reg btn_sync, btn_prev, btn_debounced;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter <= 0;
            btn_sync <= 0;
            btn_prev <= 0;
            btn_debounced <= 0;
            state <= 0;
        end else begin
            if (btn) begin
                state <= ~state;
            end
        end
    end
endmodule
