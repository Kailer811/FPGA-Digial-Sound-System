`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/27/2025 12:06:46 AM
// Design Name: 
// Module Name: compression3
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



module compression2 (
    input  wire clk,
    input  wire rst,
    input  wire sample_valid,
    input  wire [11:0] audio,   // 12-bit unsigned audio input
    output wire [11:0] out      // 12-bit unsigned compressed output
);
    
    wire [11:0] THRES = 12'd2100;
    wire [11:0] THRES2 = THRES + 12'd400; 
    wire [11:0] THRES3 = THRES2 + 12'd800;  // compression threshold
        

    reg [11:0] comp_audio;
    reg [11:0] excess;
    reg [11:0] comp_excess;

    always @(posedge clk or posedge rst) begin
        if (rst)
            comp_audio <= 12'd0;
        else begin
            if (audio > THRES3) 
                begin
                    comp_audio <= audio >> 3;
                end
            else if (audio > THRES2)
                begin
                    comp_audio <= audio >> 2;
                end
            else if (audio > THRES) 
                begin
                    comp_audio <= audio >> 1;
                end
            else begin
                    comp_audio <= audio;
                end
        end
    end
    assign out = comp_audio;
endmodule