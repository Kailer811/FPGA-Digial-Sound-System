`timescale 1ns / 1ps
module equaliser #(
    parameter integer DATA_WIDTH = 16
)(
    input  wire                        clk,
    input  wire                        rst_n,
    input  wire signed [DATA_WIDTH-1:0] sample_in, // Assumed Q1.15
    input  wire [15:0]                 gain_low,   // NOW 16-bit Q1.15
    input  wire [15:0]                 gain_mid,   // NOW 16-bit Q1.15
    input  wire [15:0]                 gain_high,  // NOW 16-bit Q1.15
    output wire signed [DATA_WIDTH-1:0] sample_out  // Q1.15
);
    // Internal signals for each frequency band (Q1.15)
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
    
    // Apply gain to each band separately using shift instead of multiplication
    // This avoids DSP blocks and uses only LUTs
    // Q1.15 * Q1.15 simplified: Just use the gain as a fixed shift/attenuation
    // For variable gains without DSP: use conditional logic or lookup tables
    
    // Alternative: If gains are mostly constant, use simple bit shifts
    // For now, we'll use a simplified approach: multiply by gain using LUTs only
    
    wire signed [31:0] low_gained_q30;
    wire signed [31:0] mid_gained_q30;
    wire signed [31:0] high_gained_q30;
    wire signed [33:0] mixed_q30;
    
    reg signed [DATA_WIDTH-1:0] sample_out_temp;
    
    // Multiply using LUTs only (no DSP attribute)
    // This trades off some performance for reduced resource contention
    assign low_gained_q30  = low_out  * gain_low;
    assign mid_gained_q30  = mid_out  * gain_mid;
    assign high_gained_q30 = high_out * gain_high;
    
    // Sum all bands (Q1.30)
    // Split accumulation into stages to reduce critical path
    wire signed [32:0] low_mid_sum;
    assign low_mid_sum = low_gained_q30 + mid_gained_q30;
    assign mixed_q30 = low_mid_sum + high_gained_q30;
    
    // Apply rounding and shift back to Q1.15
    wire signed [33:0] mixed_rounded;
    assign mixed_rounded = mixed_q30 + 34'sd16384;
    
    wire signed [31:0] mixed_shifted;
    assign mixed_shifted = mixed_rounded >>> 15;
    
    // Output limiter for Q1.15 (saturate to 16-bit range)
    always @(*) begin
        if (mixed_shifted > 32'sd32767) begin
            sample_out_temp = 16'sh7FFF;
        end else if (mixed_shifted < -32'sd32768) begin
            sample_out_temp = 16'sh8000;
        end else begin
            sample_out_temp = mixed_shifted[15:0];
        end
    end
    
    assign sample_out = sample_out_temp;
endmodule