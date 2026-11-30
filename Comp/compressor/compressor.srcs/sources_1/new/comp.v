`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/22/2025 03:49:06 PM
// Design Name: 
// Module Name: comp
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


module mic_compressor_simple #(
  parameter WIDTH       = 12,
  parameter MID_LEVEL   = 12'd2048,  // midpoint of 12-bit unsigned audio
  parameter THRESHOLD   = 12'd1500,  // fixed threshold (adjust this)
  parameter RATIO_NUM   = 1,         // numerator of ratio (e.g. 1:2)
  parameter RATIO_DEN   = 2          // denominator of ratio (e.g. 1:2)
)(
  input clk,
  input rst,

  // From mic3
  input [WIDTH-1:0] audio_u12,
  input new_data,

  // Output compressed audio
  output reg [WIDTH-1:0] audio_comp_u12,
  output comp_valid
  
);
    integer signed delta;
    integer y_signed;

  // === 1) Convert unsigned to signed centered signal (-2048..+2047) ===
  wire signed [13:0] x_signed = $signed({2'b00, audio_u12}) - $signed({2'b00, MID_LEVEL});
  wire [11:0] abs_x = x_signed[13] ? (~x_signed[11:0] + 1'b1) : x_signed[11:0];

  // === 2) Compute compression gain ===
always @(*) begin
    // default: below threshold -> unchanged
    y_signed = x_signed;
  
    if (abs_x > THRESHOLD) begin
      // new_amp = threshold + (abs_x - threshold)/ratio
      // Keep sign of original sample
      delta = (abs_x - THRESHOLD) * RATIO_NUM / RATIO_DEN;
  
      if (x_signed[13]) begin
        y_signed = -($signed({2'b00, THRESHOLD}) + delta);
      end else begin
        y_signed =  ($signed({2'b00, THRESHOLD}) + delta);
      end
    end
  end

  // === 3) Re-bias back to unsigned range (0..4095) ===
  wire signed [13:0] y_rebiased = y_signed + $signed({2'b00, MID_LEVEL});

  // Saturate to 0-4095 just in case
  wire [11:0] y_sat =
    (y_rebiased < 0)              ? 12'd0 :
    (y_rebiased > 14'd4095)       ? 12'd4095 :
                                    y_rebiased[11:0];

  // === 4) Output register ===
  always @(posedge clk) begin
    if (rst)
      audio_comp_u12 <= 12'd0;
    else if (new_data)
      audio_comp_u12 <= y_sat;
  end

  assign comp_valid = new_data;
endmodule
