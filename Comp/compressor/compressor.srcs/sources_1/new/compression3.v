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



module compression3 (
    input  wire sw, 
    input  wire clk,
    input  wire rst,
    input  wire sample_valid,
    input  wire [11:0] audio,   
    output wire [11:0] out     
);
    
    wire [11:0] THRES = (sw) ? 12'd1900 : 12'd2400;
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
                    excess <= audio - THRES;
                    comp_excess <= excess >> 6;
                    comp_audio <= comp_excess + THRES;
                end
            else if (audio > THRES2)
                begin
                    excess <= audio - THRES;
                    comp_excess <= excess >> 4;
                    comp_audio <= comp_excess + THRES;
                end
            else if (audio > THRES) 
                begin
                    excess <= audio - THRES;
                    comp_excess <= excess >> 3;
                    comp_audio <= comp_excess + THRES;
                end
            else begin
                    comp_audio <= audio;
                end
        end
    end
    assign out = comp_audio;
endmodule