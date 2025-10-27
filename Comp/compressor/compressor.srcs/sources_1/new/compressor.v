`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/25/2025 02:38:06 PM
// Design Name: 
// Module Name: compressor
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


module compressor(
input clk,
input rst,
input sample_valid,
input [11:0] audio,
output [11:0] out
    );
    wire [13:0] thres = 14'd500;
    wire [13:0] middle = 14'd2048;
    wire [13:0] cat_audio = {2'b00, audio}; 
    wire signed [13:0] sign_audio = $signed(cat_audio) - $signed(middle); 
    
    //wire signed [13:0] sign_thres = $signed(thres) - $signed(middle);
    
    wire [12:0] abs_audio = sign_audio[13] ? (~sign_audio[12:0] + 1'b1) : sign_audio[12:0];
    wire signed [13:0] sign_thres = $signed({2'b00, thres}) - $signed({2'b00, middle});
    wire [12:0] thres_mag = sign_thres[13] ? (~sign_thres[12:0] + 1'b1) : sign_thres[12:0];
    
    reg [15:0] env;  // carry headroom; store as 16-bit
      wire [15:0] abs_x_ext = {3'b000, abs_audio}; // 13->16
      wire [15:0] env_err   = (abs_x_ext > env) ? (abs_x_ext - env) : (env - abs_x_ext);
      wire        rising    = (abs_x_ext > env);
    
      wire [15:0] env_delta_attack  = env_err >> 3;
      wire [15:0] env_delta_release = env_err >> 7;
    
      always @(posedge clk or posedge rst) begin
        if (rst) env <= 16'd0;
        else if (sample_valid) begin
          if (rising) env <= env + env_delta_attack;
          else        env <= env - env_delta_release;
        end
      end
      
      reg signed [13:0] comp_audio;
      
      always @(posedge clk or posedge rst) begin
        if (rst)
          comp_audio <= 14'd0;
        else if (sample_valid) begin
          if (abs_audio > thres_mag)
            comp_audio <= sign_audio / 3;  // divide by 3 when above threshold
          else
            comp_audio <= sign_audio;      // no compression
        end
      end
    wire signed [13:0] out_signed = comp_audio + $signed(middle);
    wire [13:0] out_clipped = 
        (out_signed < 0) ? 14'd0 :
        (out_signed > 14'd4095) ? 14'd4095 :
        out_signed;
    
    assign out = out_clipped[11:0];
endmodule
