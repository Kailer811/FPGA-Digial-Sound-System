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



module compression4 (
    input wire sw2,
    input  wire sw, 
    input  wire clk,
    input  wire rst,
    input  wire sample_valid,
    input  wire [11:0] audio,   
    output wire [11:0] out     
);
    wire [5:0] Ratio = sw2 ? 1 : 3;
    wire [11:0] THRES = (sw) ? 12'd1700 : 12'd2700;
    wire [11:0] THRES2 = THRES + 12'd400; 
    wire [11:0] THRES3 = THRES2 + 12'd800;  // compression threshold
        

    reg [11:0] comp_audio;
    reg [11:0] comp_target;
    reg [11:0] excess;
    reg [11:0] comp_excess;

    always @(posedge clk or posedge rst) begin
        if (rst)
            comp_audio <= 12'd0;
        else begin
            if (audio > THRES3) 
                begin
                    excess <= audio - THRES;
                    comp_excess <= excess >>  Ratio + 4;
                    comp_target <= comp_excess + THRES;
                end
            else if (audio > THRES2)
                begin
                    excess <= audio - THRES;
                    comp_excess <= excess >> Ratio + 2;
                    comp_target <= comp_excess + THRES;
                end
            else if (audio > THRES) 
                begin
                    excess <= audio - THRES;
                    comp_excess <= excess >> Ratio + 1;
                    comp_target <= comp_excess + THRES;
                end
            else begin
                    comp_target <= audio;
                end
        end
    end
    
    //attack (how much the gain should increase by)
    
    reg [11:0] smoothed_out;
    wire up   = (comp_target > smoothed_out);
    wire down = (comp_target < smoothed_out);
    
    wire [11:0] diff_up   = up   ? (comp_target - smoothed_out) : 12'd0;
    wire [11:0] diff_down = down ? (smoothed_out - comp_target) : 12'd0;
    
    wire [11:0] step_attack  = (diff_up   >> 2)  | (diff_up   ? 12'd1 : 12'd0);
    wire [11:0] step_release = (diff_down >> 2) | (diff_down ? 12'd1 : 12'd0);
    
    reg [12:0] next_up;
    reg [12:0] next_dn;

    always @(posedge clk or posedge rst) begin
            if (rst) begin
                smoothed_out <= 12'd0;
            end 
            else begin
                if (up) begin
                    next_up = {1'b0, smoothed_out} + {1'b0, step_attack};
                    if (next_up[11:0] > comp_target)  
                    begin
                        smoothed_out <= comp_target;
                    end 
                    else begin
                        smoothed_out <= next_up[11:0];
                    end
                end
                else if (down) begin
                    next_dn = {1'b0, smoothed_out} - {1'b0, step_release};
                    if (next_dn[11:0] < comp_target) begin 
                    smoothed_out <= comp_target; 
                    end
                    else begin
                        smoothed_out <= next_dn[11:0];
                    end
                end
                else begin
                    smoothed_out <= smoothed_out;
                end
             end
         end
    
    assign out = smoothed_out;
endmodule