`timescale 1ns / 1ps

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

    // Converted from TFilter output (low-pass 0-2kHz)
    wire signed [15:0] h[0:31];
    
    assign h[0]  = -16'sd727;      // -0.02218 × 32768
    assign h[1]  = -16'sd419;      // -0.01280 × 32768
    assign h[2]  = -16'sd470;      // -0.01433 × 32768
    assign h[3]  = -16'sd463;      // -0.01412 × 32768
    assign h[4]  = -16'sd379;      // -0.01158 × 32768
    assign h[5]  = -16'sd207;      // -0.00630 × 32768
    assign h[6]  = 16'sd63;        //  0.00192 × 32768
    assign h[7]  = 16'sd427;       //  0.01302 × 32768
    assign h[8]  = 16'sd873;       //  0.02664 × 32768
    assign h[9]  = 16'sd1378;      //  0.04206 × 32768
    assign h[10] = 16'sd1913;      //  0.05839 × 32768
    assign h[11] = 16'sd2441;      //  0.07453 × 32768
    assign h[12] = 16'sd2926;      //  0.08931 × 32768
    assign h[13] = 16'sd3328;      //  0.10157 × 32768
    assign h[14] = 16'sd3616;      //  0.11034 × 32768
    assign h[15] = 16'sd3766;      //  0.11493 × 32768
    assign h[16] = 16'sd3766;      //  0.11493 × 32768
    assign h[17] = 16'sd3616;      //  0.11034 × 32768
    assign h[18] = 16'sd3328;      //  0.10157 × 32768
    assign h[19] = 16'sd2926;      //  0.08931 × 32768
    assign h[20] = 16'sd2441;      //  0.07453 × 32768
    assign h[21] = 16'sd1913;      //  0.05839 × 32768
    assign h[22] = 16'sd1378;      //  0.04206 × 32768
    assign h[23] = 16'sd873;       //  0.02664 × 32768
    assign h[24] = 16'sd427;       //  0.01302 × 32768
    assign h[25] = 16'sd63;        //  0.00192 × 32768
    assign h[26] = -16'sd207;      // -0.00630 × 32768
    assign h[27] = -16'sd379;      // -0.01158 × 32768
    assign h[28] = -16'sd463;      // -0.01412 × 32768
    assign h[29] = -16'sd470;      // -0.01433 × 32768
    assign h[30] = -16'sd419;      // -0.01280 × 32768
    assign h[31] = -16'sd727;      // -0.02218 × 32768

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

    assign sample_out = acc >>> 16;  // Note: Use >>> 15 for these coefficients

endmodule