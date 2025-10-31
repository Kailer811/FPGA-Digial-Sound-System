`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/27/2025 12:17:58 PM
// Design Name: 
// Module Name: pre-delay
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


// -----------------------------
// predelay.v
// Variable-length pre-delay using a circular buffer (BRAM-inferred).
// - WIDTH: sample bit width (signed). Use 16 for Q1.15 audio.
// - DEPTH_MAX: buffer size in samples (power of two recommended).
// Notes:
// * dout is valid one sample after the first write (sync read).
// * Until 'filled' >= len, dout = 0 to avoid garbage.
// -----------------------------
// predelay_ram.v  (pure Verilog-2001)
module predelay #(
  parameter integer WIDTH = 16,
  parameter integer DEPTH_MAX = 8192          // power of two recommended
)(
  input  wire                    clk,
  input  wire                    sample,      // 1-cycle strobe at fs
  input  wire signed [WIDTH-1:0] audio_in,
  input  wire [15:0]             len,         // 0..DEPTH_MAX-1 (in samples)
  output reg  signed [WIDTH-1:0] audio_out
);

  // Vivado accepts $clog2 even in .v
  localparam integer AW = $clog2(DEPTH_MAX);

  // Block RAM
  // synthesis attribute ram_style of mem is "block"
  reg signed [WIDTH-1:0] mem [0:DEPTH_MAX-1];

  // Pointers and counters
  reg [AW-1:0] wptr = {AW{1'b0}};
  reg [AW-1:0] rptr = {AW{1'b0}};
  reg [AW:0]   filled = {AW+1{1'b0}};  // counts up to DEPTH_MAX

  // Clamp len to [0, DEPTH_MAX-1] and reduce to AW bits
  reg [AW-1:0] len_clamped;
  always @* begin
    if (len >= DEPTH_MAX[15:0]) len_clamped = DEPTH_MAX[AW-1:0] - 1'b1;
    else                        len_clamped = len[AW-1:0];
  end

  // Compare 'filled' (AW+1) against len (zero-extended)
  wire [AW:0] len_ext = {1'b0, len_clamped};
  wire        have_data = (filled >= len_ext);

  // Next read pointer: wptr - len (wraps naturally in AW bits)
  wire [AW-1:0] rptr_next = wptr - len_clamped;

  always @(posedge clk) begin
    if (sample) begin
      // write current sample
      mem[wptr] <= audio_in;
      wptr <= wptr + 1'b1;

      // update read pointer for next cycle
      rptr <= rptr_next;

      // synchronous read: use rptr from previous cycle
      audio_out <= have_data ? mem[rptr] : {WIDTH{1'b0}};

      // track fill (saturate at DEPTH_MAX)
      if (filled != {1'b0, {AW{1'b1}}})  // == DEPTH_MAX
        filled <= filled + 1'b1;
    end
  end

endmodule

