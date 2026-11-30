`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2025 10:33:45 AM
// Design Name: 
// Module Name: delay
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

module delay #(
    parameter integer DEPTH = 96000   // ~2.0 s @ 48 kHz
)(
    input  wire              clk,
    input  wire              sample,         // 1-cycle strobe @ fs
    input  wire signed [15:0] audio_in,
    output reg  signed [15:0] audio_out
);
    localparam AW = $clog2(DEPTH);

    // Force Block RAM
    (* ram_style = "block" *) reg signed [15:0] mem [0:DEPTH-1];

    reg [AW-1:0] addr = 0;

    always @(posedge clk) begin
        if (sample) begin
            // READ-FIRST behavior: read old, then write new at same addr
            audio_out <= mem[addr];          // delayed sample
            mem[addr] <= audio_in;           // store new sample

            addr <= (addr == DEPTH-1) ? {AW{1'b0}} : addr + 1'b1;
        end
    end
endmodule



