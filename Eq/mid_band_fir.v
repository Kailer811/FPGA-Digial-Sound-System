`timescale 1ns / 1ps
//==========================================================
// MID BAND FIR FILTER (2-8kHz)
// Coefficients scaled by 65536 (2^16)
//==========================================================
module mid_band_fir #(
    parameter integer TAPS = 32,
    parameter integer DATA_WIDTH = 16
)(
    input  wire                        clk,
    input  wire                        rst_n,
    input  wire signed [DATA_WIDTH-1:0] sample_in,
    output wire signed [DATA_WIDTH-1:0] sample_out
);
    reg signed [DATA_WIDTH-1:0] samples [0:TAPS-1];
    integer i;
    wire signed [15:0] h[0:31];
    
    // Coefficients multiplied by 65536 (2^16)
    assign h[0]  = 16'sd8;         //  0.00013 × 65536
    assign h[1]  = -16'sd432;      // -0.00660 × 65536
    assign h[2]  = 16'sd1494;      //  0.02281 × 65536
    assign h[3]  = 16'sd770;       //  0.01176 × 65536
    assign h[4]  = -16'sd1094;     // -0.01670 × 65536
    assign h[5]  = -16'sd3508;     // -0.05353 × 65536
    assign h[6]  = -16'sd4506;     // -0.06876 × 65536
    assign h[7]  = -16'sd3014;     // -0.04598 × 65536
    assign h[8]  = -16'sd514;      // -0.00785 × 65536
    assign h[9]  = -16'sd88;       // -0.00134 × 65536
    assign h[10] = -16'sd3204;     // -0.04887 × 65536
    assign h[11] = -16'sd7390;     // -0.11280 × 65536
    assign h[12] = -16'sd7646;     // -0.11668 × 65536
    assign h[13] = -16'sd950;      // -0.01450 × 65536
    assign h[14] = 16'sd10142;     //  0.15477 × 65536
    assign h[15] = 16'sd18670;     //  0.28492 × 65536
    assign h[16] = 16'sd18670;     //  0.28492 × 65536
    assign h[17] = 16'sd10142;     //  0.15477 × 65536
    assign h[18] = -16'sd950;      // -0.01450 × 65536
    assign h[19] = -16'sd7646;     // -0.11668 × 65536
    assign h[20] = -16'sd7390;     // -0.11280 × 65536
    assign h[21] = -16'sd3204;     // -0.04887 × 65536
    assign h[22] = -16'sd88;       // -0.00134 × 65536
    assign h[23] = -16'sd514;      // -0.00785 × 65536
    assign h[24] = -16'sd3014;     // -0.04598 × 65536
    assign h[25] = -16'sd4506;     // -0.06876 × 65536
    assign h[26] = -16'sd3508;     // -0.05353 × 65536
    assign h[27] = -16'sd1094;     // -0.01670 × 65536
    assign h[28] = 16'sd770;       //  0.01176 × 65536
    assign h[29] = 16'sd1494;      //  0.02281 × 65536
    assign h[30] = -16'sd432;      // -0.00660 × 65536
    assign h[31] = 16'sd8;         //  0.00013 × 65536
    
    reg signed [DATA_WIDTH+19:0] acc;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < TAPS; i = i + 1)
                samples[i] <= 16'sd0;
        end
        else begin
            samples[0] <= sample_in;
            for (i = 1; i < TAPS; i = i + 1)
                samples[i] <= samples[i-1];
        end
    end
    
    always @(*) begin
        acc = 0;
        for (i = 0; i < TAPS; i = i + 1) begin
            acc = acc + (samples[i] * h[i]);
        end
    end
    
    assign sample_out = acc >>> 16;
endmodule