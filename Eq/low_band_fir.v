`timescale 1ns / 1ps
//==========================================================
// LOW BAND FIR FILTER (0-2kHz)
// Coefficients scaled by 65536 (2^16)
//==========================================================
module low_band_fir #(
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
    assign h[0]  = -16'sd1454;     // -0.02218 × 65536
    assign h[1]  = -16'sd838;      // -0.01280 × 65536
    assign h[2]  = -16'sd940;      // -0.01433 × 65536
    assign h[3]  = -16'sd926;      // -0.01412 × 65536
    assign h[4]  = -16'sd758;      // -0.01158 × 65536
    assign h[5]  = -16'sd414;      // -0.00630 × 65536
    assign h[6]  = 16'sd126;       //  0.00192 × 65536
    assign h[7]  = 16'sd854;       //  0.01302 × 65536
    assign h[8]  = 16'sd1746;      //  0.02664 × 65536
    assign h[9]  = 16'sd2756;      //  0.04206 × 65536
    assign h[10] = 16'sd3826;      //  0.05839 × 65536
    assign h[11] = 16'sd4882;      //  0.07453 × 65536
    assign h[12] = 16'sd5852;      //  0.08931 × 65536
    assign h[13] = 16'sd6656;      //  0.10157 × 65536
    assign h[14] = 16'sd7232;      //  0.11034 × 65536
    assign h[15] = 16'sd7532;      //  0.11493 × 65536
    assign h[16] = 16'sd7532;      //  0.11493 × 65536
    assign h[17] = 16'sd7232;      //  0.11034 × 65536
    assign h[18] = 16'sd6656;      //  0.10157 × 65536
    assign h[19] = 16'sd5852;      //  0.08931 × 65536
    assign h[20] = 16'sd4882;      //  0.07453 × 65536
    assign h[21] = 16'sd3826;      //  0.05839 × 65536
    assign h[22] = 16'sd2756;      //  0.04206 × 65536
    assign h[23] = 16'sd1746;      //  0.02664 × 65536
    assign h[24] = 16'sd854;       //  0.01302 × 65536
    assign h[25] = 16'sd126;       //  0.00192 × 65536
    assign h[26] = -16'sd414;      // -0.00630 × 65536
    assign h[27] = -16'sd758;      // -0.01158 × 65536
    assign h[28] = -16'sd926;      // -0.01412 × 65536
    assign h[29] = -16'sd940;      // -0.01433 × 65536
    assign h[30] = -16'sd838;      // -0.01280 × 65536
    assign h[31] = -16'sd1454;     // -0.02218 × 65536
    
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
