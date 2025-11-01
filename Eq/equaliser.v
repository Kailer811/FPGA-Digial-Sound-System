`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company:
// Engineer:
//
// Create Date: 17.10.2025 09:24:35
// Design Name:
// Module Name: equaliser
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


//==========================================================
// equaliser.v
// 3-band parametric equaliser with FIR filters
// Features: low, mid, high band filtering with independent gain control
// Compatible with Vivado 2018.2 (Verilog-2005 syntax)
//==========================================================

`timescale 1ns / 1ps

module equaliser #(
    parameter integer DATA_WIDTH = 16
)(
    input  wire                        clk,
    input  wire                        rst_n,
    input  wire signed [DATA_WIDTH-1:0] sample_in,
    input  wire [8:0]                  gain_low,
    input  wire [8:0]                  gain_mid,
    input  wire [8:0]                  gain_high,
    output wire signed [DATA_WIDTH-1:0] sample_out
);

    // Internal signals for each frequency band
    wire signed [DATA_WIDTH-1:0] low_out;
    wire signed [DATA_WIDTH-1:0] mid_out;
    wire signed [DATA_WIDTH-1:0] high_out;
    
    // Instantiate FIR filters
    low_band_fir #(
        .TAPS(32),
        .DATA_WIDTH(DATA_WIDTH)
    ) u_low (
        .clk(clk),
        .rst_n(rst_n),
        .sample_in(sample_in),
        .sample_out(low_out)
    );
    
    mid_band_fir #(
        .TAPS(32),
        .DATA_WIDTH(DATA_WIDTH)
    ) u_mid (
        .clk(clk),
        .rst_n(rst_n),
        .sample_in(sample_in),
        .sample_out(mid_out)
    );
    
    high_band_fir #(
        .TAPS(32),
        .DATA_WIDTH(DATA_WIDTH)
    ) u_high (
        .clk(clk),
        .rst_n(rst_n),
        .sample_in(sample_in),
        .sample_out(high_out)
    );
    
    // Apply gain to each band separately (prevents overflow)
    reg signed [DATA_WIDTH+8:0] low_gained;   // 25 bits
    reg signed [DATA_WIDTH+8:0] mid_gained;   // 25 bits
    reg signed [DATA_WIDTH+8:0] high_gained;  // 25 bits
    reg signed [DATA_WIDTH+10:0] mixed;       // 27 bits (enough for sum of three 25-bit values)
    reg signed [DATA_WIDTH-1:0] sample_out_temp;
    
    // Apply gains and mix
    always @(*) begin
        // Apply gain to each band
        low_gained  = (low_out  * $signed({1'b0, gain_low}));
        mid_gained  = (mid_out  * $signed({1'b0, gain_mid}));
        high_gained = (high_out * $signed({1'b0, gain_high}));
        
        // Sum all bands (with proper bit width)
        mixed = low_gained + mid_gained + high_gained;
        
        // Scale back down by 8 bits (to compensate for 9-bit gain)
        mixed = mixed >>> 8;
    end
    
    // Output limiter with proper clipping
    always @(*) begin
        if (mixed[DATA_WIDTH+10]) begin  // Check sign bit
            // Negative number
            if (mixed > $signed(-32768))
                sample_out_temp = mixed[DATA_WIDTH-1:0];
            else
                sample_out_temp = 16'sh8000;  // -32768
        end else begin
            // Positive number
            if (mixed < 32767)
                sample_out_temp = mixed[DATA_WIDTH-1:0];
            else
                sample_out_temp = 16'sd32767;  // 32767
        end
    end
    
    assign sample_out = sample_out_temp;

endmodule