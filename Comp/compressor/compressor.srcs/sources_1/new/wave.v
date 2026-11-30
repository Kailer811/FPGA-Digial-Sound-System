`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/22/2025 04:03:53 PM
// Design Name: 
// Module Name: wave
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


module wav #(
  parameter integer WIDTH_PX   = 96,
  parameter integer HEIGHT_PX  = 64,
  parameter integer MID_LEVEL  = 12'd2048, // center of 12-bit input
  parameter integer SCALE_SH   = 5,
  parameter integer DECIM      = 1,        // accept every Nth new_data
  parameter         DRAW_AXIS  = 1,        // draw center axis
  parameter integer THICKNESS  = 1         // 0=thin (1px), 1=±1px, 2=±2px
)(
  input  wire               clk,
  input  wire               rst,

  // New audio samples (already compressed or raw)
  input  wire [11:0]        audio_u12, // 0..4095
  input  wire               new_data,  // 1-cycle pulse per sample

  // OLED pixel pipeline from Digilent Oled_Display
  input  wire               frame_begin,
  input  wire               sending_pixels,
  input  wire               sample_pixel,
  input  wire [12:0]        pixel_index, // 0..(96*64-1)

  // Output color (RGB565)
  output reg  [15:0]        oled_data
);
  // -------- screen coords from pixel_index --------
  wire [6:0] x = pixel_index % WIDTH_PX;   // 0..95
  wire [6:0] y = pixel_index / WIDTH_PX;   // 0..63

  // -------- colors (RGB565) --------
  localparam [15:0] COL_BG    = 16'h0000;  // black
  localparam [15:0] COL_TRACE = 16'hF800;  // red
  localparam [15:0] COL_AXIS  = 16'h07E0;  // green
  localparam [15:0] COL_GRID  = 16'h0841;  // dim grayish

  // -------- convert input to centered signed and then to screen y --------
  // signed range ? -2048..+2047
  wire signed [13:0] x_signed = $signed({2'b00, audio_u12}) - $signed({2'b00, MID_LEVEL});

  // center row (mid of 0..63)
  localparam integer Y_MID = HEIGHT_PX/2; // 32

  // scale to screen: y_new = clamp( Y_MID - (x_signed >>> SCALE_SH) )
  wire signed [13:0] y_off   = x_signed >>> SCALE_SH;  // arithmetic shift
  wire signed [13:0] y_calc  = $signed(Y_MID) - y_off;

  wire [6:0] y_clamped = (y_calc < 0)                ? 7'd0  :
                         (y_calc > (HEIGHT_PX-1))    ? (HEIGHT_PX-1) :
                                                      y_calc[6:0];

  // -------- circular buffer: one y per column --------
  // mem[i] holds y for column i in *screen order* relative to write_ptr
  reg [6:0] mem_y [0:WIDTH_PX-1];
  reg [6:0] write_ptr;  // 0..95, points to "next column to receive new sample"

  // decimator to avoid over-filling columns each frame
  reg [$clog2(DECIM+1)-1:0] decim_cnt;
  wire do_store = new_data && (decim_cnt == 0);

  always @(posedge clk) begin
    if (rst) begin
      write_ptr <= 0;
      decim_cnt <= 0;
    end else begin
      // simple decimator
      if (new_data) begin
        if (decim_cnt == 0)
          decim_cnt <= DECIM-1;
        else
          decim_cnt <= decim_cnt - 1'b1;
      end

      // store incoming sample's y into current column, then advance pointer
      if (do_store) begin
        mem_y[write_ptr] <= y_clamped;
        write_ptr <= (write_ptr == WIDTH_PX-1) ? 0 : write_ptr + 1'b1;
      end

      // Optionally, on new frame you could force at least one advance
      // to ensure scrolling even if no audio data. Typically not needed.
    end
  end

  // -------- map screen x -> buffer index (avoid % operator in HW) --------
  // Screen column x should show the sample that is (write_ptr + x) modulo WIDTH_PX
  wire [7:0] sum = write_ptr + x;
  wire [6:0] idx = (sum >= WIDTH_PX) ? (sum - WIDTH_PX) : sum[6:0];

  wire [6:0] y_trace = mem_y[idx];

  // -------- simple vertical line thickness around y_trace --------
  wire hit_trace =
      (THICKNESS == 0) ? (y == y_trace) :
      (THICKNESS == 1) ? ( (y == y_trace) || (y+1 == y_trace) || (y == y_trace+1) ) :
                         ( (y >= (y_trace >= 2 ? y_trace-2 : 0)) &&
                           (y <= (y_trace <= HEIGHT_PX-3 ? y_trace+2 : HEIGHT_PX-1)) );

  // -------- optional grid / axis --------
  wire hit_axis  = (DRAW_AXIS && (y == Y_MID));
  wire hit_gridv = (x % 8 == 0);       // vertical grid every 8 px (subtle)
  wire hit_gridh = (y % 8 == 0);       // horizontal grid every 8 px

  // -------- pixel color --------
  always @(posedge clk) begin
    if (rst) begin
      oled_data <= COL_BG;
    end else if (sample_pixel) begin
      if (hit_trace)
        oled_data <= COL_TRACE;
      else if (hit_axis)
        oled_data <= COL_AXIS;
      else if (hit_gridv || hit_gridh)
        oled_data <= COL_GRID;
      else
        oled_data <= COL_BG;
    end
  end
endmodule
