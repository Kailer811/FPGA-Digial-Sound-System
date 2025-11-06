`timescale 1ns / 1ps
module equaliser #(
    parameter integer DATA_WIDTH = 16
)(
    input  wire                        clk,
    input  wire                        rst_n,
    input  wire signed [DATA_WIDTH-1:0] sample_in,  // Signed 16-bit audio
    input  wire [3:0]                  gain_low,    // 4-bit gain (8 = unity)
    input  wire [3:0]                  gain_mid,    // 4-bit gain (8 = unity)
    input  wire [3:0]                  gain_high,   // 4-bit gain (8 = unity)
    output wire signed [DATA_WIDTH-1:0] sample_out  // Signed 16-bit audio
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
    
    //==========================================================
    // Apply gain to each band using simple integer multiplication
    // Gain values: 0-15, where 8 = unity (1.0x)
    // Result = (audio * gain) / 8 = (audio * gain) >> 3
    //==========================================================
    wire signed [19:0] low_gained;   // 16-bit * 4-bit = 20-bit max
    wire signed [19:0] mid_gained;
    wire signed [19:0] high_gained;
    
    // Pipeline the gain multiplication
    reg signed [19:0] low_gained_reg;
    reg signed [19:0] mid_gained_reg;
    reg signed [19:0] high_gained_reg;
    
    assign low_gained  = (low_out  * $signed({1'b0, gain_low}));
    assign mid_gained  = (mid_out  * $signed({1'b0, gain_mid}));
    assign high_gained = (high_out * $signed({1'b0, gain_high}));
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            low_gained_reg <= 20'sd0;
            mid_gained_reg <= 20'sd0;
            high_gained_reg <= 20'sd0;
        end else begin
            low_gained_reg <= low_gained >>> 3;
            mid_gained_reg <= mid_gained >>> 3;
            high_gained_reg <= high_gained >>> 3;
        end
    end
    
    // Sum all bands with proper bit width
    wire signed [21:0] mixed;
    assign mixed = low_gained_reg + mid_gained_reg + high_gained_reg;
    
    //==========================================================
    // Output limiter (saturate to 16-bit signed range)
    // This is critical to prevent overflow artifacts
    //==========================================================
    reg signed [DATA_WIDTH-1:0] sample_out_reg;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sample_out_reg <= 16'sd0;
        end else begin
            if (mixed > 22'sd32767) begin
                sample_out_reg <= 16'sd32767;
            end else if (mixed < -22'sd32768) begin
                sample_out_reg <= -16'sd32768;
            end else begin
                sample_out_reg <= mixed[15:0];
            end
        end
    end
    
    assign sample_out = sample_out_reg;
endmodule